import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/pulse_analytics_service.dart';
import 'premium_gradient_card.dart';

class ReferralEntryDialog extends StatefulWidget {
  const ReferralEntryDialog({super.key});

  @override
  State<ReferralEntryDialog> createState() => _ReferralEntryDialogState();
}

class _ReferralEntryDialogState extends State<ReferralEntryDialog> {
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape || media.size.height < 500;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 32 : 24,
        vertical: isLandscape ? 12 : 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
            child: PremiumGradientCard(
              category: PremiumCardCategory.spotlightTeal,
              borderRadius: 32,
              padding: EdgeInsets.all(isLandscape ? 20 : 32),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.group_add_rounded,
                      color: Colors.cyanAccent,
                      size: isLandscape ? 36 : 48,
                    ),
                    SizedBox(height: isLandscape ? 10 : 20),
                    Text(
                      "ENTER SQUAD CODE", 
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isLandscape ? 18 : 22, 
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: isLandscape ? 6 : 12),
                    Text(
                      "Got a code from your bro? Enter it below to link up with the movement.", 
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: isLandscape ? 12 : 14, height: 1.4),
                    ),
                    SizedBox(height: isLandscape ? 16 : 32),
                    TextField(
                      controller: _codeController,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold, 
                        fontSize: isLandscape ? 16 : 20, 
                        letterSpacing: 4,
                      ),
                      decoration: InputDecoration(
                        hintText: "CODE123",
                        hintStyle: const TextStyle(color: Colors.white24),
                        errorText: _error,
                        errorStyle: const TextStyle(color: Colors.redAccent),
                        filled: true,
                        fillColor: Colors.black26,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                    SizedBox(height: isLandscape ? 16 : 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyanAccent,
                        foregroundColor: Colors.black,
                        minimumSize: Size(double.infinity, isLandscape ? 44 : 56),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _isLoading 
                        ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)) 
                        : Text("LINK SQUAD ⚡", style: TextStyle(fontWeight: FontWeight.bold, fontSize: isLandscape ? 14 : 16)),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        "I don't have a code", 
                        style: TextStyle(color: Colors.white38, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submit() async {
    setState(() { _isLoading = true; _error = null; });
    final success = await PulseAnalyticsService().applyReferralCode(_codeController.text);
    
    if (success) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('referral_processed', true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("⚡ Squad Code Linked! Welcome to the squad."),
            backgroundColor: Color(0xFF083344),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
      }
    } else {
      setState(() { _isLoading = false; _error = "Invalid code. Check with your bro!"; });
    }
  }
}
