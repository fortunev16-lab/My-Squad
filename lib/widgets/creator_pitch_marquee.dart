import 'dart:async';
import 'package:flutter/material.dart';

class CreatorPitchMarquee extends StatefulWidget {
  const CreatorPitchMarquee({super.key});

  @override
  State<CreatorPitchMarquee> createState() => _CreatorPitchMarqueeState();
}

class _CreatorPitchMarqueeState extends State<CreatorPitchMarquee> {
  late ScrollController _scrollController;
  Timer? _timer;

  final List<String> _pitches = [
    "Drop a banger? 🎸 Promote your song here!",
    "Want more followers? 📸 Link your Insta/TikTok!",
    "Built a cool app? 🚀 Show it to the squad!",
    "Growing the wave = Growing YOUR audience. 🌊",
    "Partner with the Engine. Get seen by thousands. 🦾",
  ];

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    
    // Start auto-scroll after first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScrolling();
    });
  }

  void _startScrolling() {
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (_scrollController.hasClients) {
        double maxScroll = _scrollController.position.maxScrollExtent;
        double currentScroll = _scrollController.offset;
        
        // Loop back to start if reached the end
        if (currentScroll >= maxScroll) {
          _scrollController.jumpTo(0);
        } else {
          _scrollController.jumpTo(currentScroll + 1);
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.cyanAccent.withValues(alpha: 0.05),
        border: Border.symmetric(
          horizontal: BorderSide(color: Colors.cyanAccent.withValues(alpha: 0.1)),
        ),
      ),
      child: IgnorePointer( // Prevent user from manually scrolling
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          itemBuilder: (context, index) {
            // Use modulo to create infinite scrolling effect
            final pitch = _pitches[index % _pitches.length];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Center(
                child: Text(
                  pitch,
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
