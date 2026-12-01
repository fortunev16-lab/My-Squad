import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../services/pulse_analytics_service.dart';
import '../providers/sync_provider.dart';
import 'premium_gradient_card.dart';

class CelebrationDialog extends StatefulWidget {
  final Function(String) onNameSaved;
  const CelebrationDialog({super.key, required this.onNameSaved});

  @override
  State<CelebrationDialog> createState() => _CelebrationDialogState();
}

class _CelebrationDialogState extends State<CelebrationDialog> with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _taglineController = TextEditingController();
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: PremiumGradientCard(
              category: PremiumCardCategory.spotlightTeal,
              borderRadius: 32,
              padding: const EdgeInsets.all(32),
              child: SingleChildScrollView(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: _buildCurrentStep(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case 0:
        return _buildCongratsStep();
      case 1:
        return _buildProfileStep();
      case 2:
        return _buildScarcityStep();
      default:
        return const SizedBox();
    }
  }

  Widget _buildCongratsStep() {
    return Column(
      key: const ValueKey(0),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.celebration_rounded, color: Colors.cyanAccent, size: 54),
        ),
        const SizedBox(height: 24),
        const Text(
          "WAVE SECURED! 🌊",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
        ),
        const SizedBox(height: 12),
        const Text(
          "You're officially live and connected to the squad. That's big energy. ⚡",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.5, color: Colors.white70),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => setState(() => _step = 1),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyanAccent,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: const Text("LFG! ➔", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        ),
      ],
    );
  }

  Widget _buildProfileStep() {
    return Column(
      key: const ValueKey(1),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          "CLAIM YOUR IDENTITY",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5),
        ),
        const SizedBox(height: 8),
        const Text("Let the squad know who's leading.", style: TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 24),
        _buildTextField(_nameController, "Pick a Nickname...", error: _nameError),
        const SizedBox(height: 16),
        _buildTextField(_taglineController, "Tagline: supp my bros...", icon: Icons.chat_bubble_outline_rounded),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isVerifying ? null : _verifyAndSave,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.cyanAccent,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          child: _isVerifying
              ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
              : const Text("SAVE PROFILE 🚀", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {String? error, IconData? icon}) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
        errorText: error,
        errorStyle: const TextStyle(color: Colors.redAccent),
        prefixIcon: icon != null ? Icon(icon, size: 20, color: Colors.cyanAccent) : null,
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.25),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
    );
  }

  bool _isVerifying = false;
  String? _nameError;

  void _verifyAndSave() async {
    final name = _nameController.text.trim();
    final tagline = _taglineController.text.trim();

    if (name.isEmpty) {
      setState(() => _nameError = "Handle required!");
      return;
    }

    setState(() => _isVerifying = true);
    final taken = await PulseAnalyticsService().isHandleTaken(name);

    if (taken) {
      setState(() { _isVerifying = false; _nameError = "Handle taken! Try another."; });
    } else {
      if (mounted) {
        context.read<SyncProvider>().updateProfile(
          handle: name,
          tagline: tagline,
          isFirstTime: true,
        );
      }
      setState(() => _step = 2);
    }
  }

  Widget _buildScarcityStep() {
    return Consumer<SyncProvider>(
      builder: (context, provider, child) {
        final code = provider.referralCode.isNotEmpty ? provider.referralCode : "...";
        return Column(
          key: const ValueKey(2),
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome_rounded, color: Colors.amber, size: 54),
            const SizedBox(height: 16),
            const Text("BUILD YOUR SQUAD! 🚀", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white)),
            const SizedBox(height: 12),
            const Text(
              "Share your personal squad code with friends to grow our community network and feature your work in Spotlight!",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
              ),
              child: Text(
                code,
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 4),
              ),
            ),
            const SizedBox(height: 12),
            const Text("Tell your bros to use this code when they join!", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white60)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                const link = "https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
                Share.share("Yo! 🚀 Join the My Squad community and use my code [$code] to connect with us: $link");
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.share_rounded, color: Colors.black, size: 20),
              label: const Text("SHARE SQUAD CODE", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.cyanAccent,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ],
        );
      },
    );
  }
}
