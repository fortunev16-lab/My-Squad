import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'premium_gradient_card.dart';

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
    "Be a total MVP: Invite 5 buddies to build our squad network together! 📈",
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
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape || media.size.height < 500;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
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
              category: PremiumCardCategory.communityInvite,
              borderRadius: 32,
              padding: EdgeInsets.symmetric(
                horizontal: isLandscape ? 24 : 32,
                vertical: isLandscape ? 18 : 36,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(isLandscape ? 10 : 16),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.cyanAccent,
                        size: isLandscape ? 28 : 40,
                      ),
                    ),
                    SizedBox(height: isLandscape ? 12 : 24),
                    SizedBox(
                      height: isLandscape ? 60 : 100,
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
                          style: TextStyle(
                            fontSize: isLandscape ? 15 : 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: isLandscape ? 16 : 32),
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
                                    final String message = "Yo! 👊 I'm part of the My Squad community. Join me, use my code: ${widget.referralCode} and let's build together! 🚀\n\nDownload here: https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
                                    Share.share(message);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.cyanAccent,
                                    minimumSize: Size(double.infinity, isLandscape ? 44 : 56),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    elevation: 0,
                                  ),
                                  child: Text(
                                    "Share with the Squad",
                                    style: TextStyle(fontSize: isLandscape ? 14 : 16, fontWeight: FontWeight.bold, color: Colors.black),
                                  ),
                                ),
                                SizedBox(height: isLandscape ? 8 : 14),
                                TextButton(
                                  onPressed: widget.onProceed,
                                  child: Text(
                                    "Let's Get It! ➔",
                                    style: TextStyle(fontSize: isLandscape ? 13 : 15, fontWeight: FontWeight.w600, color: Colors.white70),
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
        ),
      ),
    );
  }
}
