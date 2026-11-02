import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class PulseWelcomeDialog extends StatefulWidget {
  final VoidCallback onProceed;
  final String referralCode;
  const PulseWelcomeDialog({super.key, required this.onProceed, required this.referralCode});

  @override
  State<PulseWelcomeDialog> createState() => _PulseWelcomeDialogState();
}

class _PulseWelcomeDialogState extends State<PulseWelcomeDialog> {
  int _step = 0;
  final List<String> _messages = [
    "Yo, ssup Bro! 👊",
    "Major thanks for jumping in to support the squad. You're a real one!",
    "The Wave is real! 🚀 People are joining every second.",
    "Be a total MVP: Invite 5 buddies and watch your Pulse Points skyrocket! 📈",
    "Stay active. Stay connected. Let's build this movement together. 🎁",
  ];

  @override
  void initState() {
    super.initState();
    _startSequence();
  }

  void _startSequence() async {
    for (int i = 0; i < _messages.length; i++) {
      if (!mounted) return;
      setState(() => _step = i + 1);
      await Future.delayed(const Duration(milliseconds: 2200));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.cyanAccent, size: 40),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 100,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 600),
                    transitionBuilder: (Widget child, Animation<double> animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.2),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      _step == 0 ? "Hang tight..." : _messages[_step - 1],
                      key: ValueKey(_step),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: _step < _messages.length
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: const LinearProgressIndicator(
                            minHeight: 6,
                            backgroundColor: Colors.white10,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                          ),
                        )
                      : Column(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                final String message = "Yo! 👊 I'm earning rewards just by being part of the My Squad community. Join me, use my code: ${widget.referralCode} and let's win the \$60 Jackpot Pool (🥇 \$30, 🥈 \$20, 🥉 \$10) together! 🚀\n\nDownload here: https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
                                Share.share(message);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.cyanAccent,
                                minimumSize: const Size(double.infinity, 60),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                elevation: 0,
                              ),
                              child: const Text(
                                "Share with the Squad",
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black),
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: widget.onProceed,
                              child: const Text(
                                "Let's Get It! ➔",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white70),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
