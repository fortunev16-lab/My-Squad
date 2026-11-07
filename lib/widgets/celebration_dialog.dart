import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../services/pulse_analytics_service.dart';
import '../providers/sync_provider.dart';

class CelebrationDialog extends StatefulWidget {
  final Function(String) onNameSaved;
  const CelebrationDialog({super.key, required this.onNameSaved});

  @override
  State<CelebrationDialog> createState() => _CelebrationDialogState();
}

class _CelebrationDialogState extends State<CelebrationDialog> with SingleTickerProviderStateMixin {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _taglineController = TextEditingController();
  int _step = 0; // 0: Congrats, 1: Nickname/Tagline, 2: Scarcity/Share

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent accidental dismissal during the viral flow
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 40,
                offset: const Offset(0, 10),
              )
            ],
          ),
        child: SingleChildScrollView(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: _buildCurrentStep(),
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
        const Icon(Icons.celebration, color: AppColors.trustBlue, size: 64),
        const SizedBox(height: 24),
        const Text(
          "WAVE SECURED! 🌊",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 12),
        const Text(
          "You're officially live. You're now earning Pulse Points and helping the squad. That's big energy. ⚡",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.4),
        ),
        const SizedBox(height: 32),
        ElevatedButton(
          onPressed: () => setState(() => _step = 1),
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
          child: const Text("LFG! ➔"),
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
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text("Let the squad know who's leading.", style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 24),
        _buildTextField(_nameController, "Pick a Nickname...", error: _nameError),
        const SizedBox(height: 16),
        _buildTextField(_taglineController, "Tagline: supp my bros...", icon: Icons.chat_bubble_outline_rounded),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _isVerifying ? null : _verifyAndSave,
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
          child: _isVerifying ? const CircularProgressIndicator(color: Colors.white) : const Text("Save & Dominate"),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String hint, {String? error, IconData? icon}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        errorText: error,
        prefixIcon: icon != null ? Icon(icon, size: 20) : null,
        filled: true,
        fillColor: Colors.grey[100],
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
            const Icon(Icons.timer_outlined, color: Colors.orange, size: 64),
            const SizedBox(height: 16),
            const Text("TIMER IS TICKING! ⏳", style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            const Text("The Daily Reset happens every 24 hours. Climb to #1 on the leaderboard to set tomorrow's app wallpaper and spotlight your project!", textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(color: AppColors.trustBlue, borderRadius: BorderRadius.circular(16)),
              child: Text(code, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: 4)),
            ),
            const SizedBox(height: 12),
            const Text("Tell your bros to use this code when they join!", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () async {
                const link = "https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
                Share.share("Yo! 🚀 Join the My Squad community and use my code [$code] so we both climb the Daily Leaderboard: $link");
                if (context.mounted) Navigator.pop(context);
              },
              icon: const Icon(Icons.share_rounded),
              label: const Text("SHARE CODE & WIN SPOTLIGHT"),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.trustBlue, minimumSize: const Size(double.infinity, 60)),
            ),
          ],
        );
      }
    );
  }
}
