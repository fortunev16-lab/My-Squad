import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/pulse_analytics_service.dart';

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
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.group_add_rounded, color: Colors.cyanAccent, size: 48),
                const SizedBox(height: 20),
                const Text(
                  "ENTER SQUAD CODE", 
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22, 
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "Got a code from your bro? Enter it below to link up with the movement.", 
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 32),
                TextField(
                  controller: _codeController,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold, 
                    fontSize: 20, 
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
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 56),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading 
                    ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2)) 
                    : const Text("LINK SQUAD ⚡", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                const SizedBox(height: 8),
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
    );
  }

  void _submit() async {
    setState(() { _isLoading = true; _error = null; });
    final success = await PulseAnalyticsService().applyReferralCode(_codeController.text);
    
    if (success) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('referral_processed', true);
      if (mounted) Navigator.pop(context);
    } else {
      setState(() { _isLoading = false; _error = "Invalid code. Check with your bro!"; });
    }
  }
}
