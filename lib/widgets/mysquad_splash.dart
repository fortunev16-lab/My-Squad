import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;

class MySquadSplash extends StatefulWidget {
  final VoidCallback onComplete;
  const MySquadSplash({super.key, required this.onComplete});

  @override
  State<MySquadSplash> createState() => _MySquadSplashState();
}

class _MySquadSplashState extends State<MySquadSplash> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _beamController;
  late Animation<double> _logoScale;
  late Animation<double> _beamPosition;
  String _loadingText = "Joining our community...";

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );

    _beamController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    _logoScale = CurvedAnimation(parent: _logoController, curve: Curves.elasticOut);
    _beamPosition = Tween<double>(begin: -1.0, end: 2.0).animate(_beamController);

    _logoController.forward();
    _startTextSequence();
  }

  void _startTextSequence() async {
    final texts = [
      "Joining the Squad...",
      "Syncing with Friends...",
      "Preparing the Lovely Community...",
      "Welcome to the Squad."
    ];

    for (var text in texts) {
      if (!mounted) return;
      setState(() => _loadingText = text);
      await Future.delayed(const Duration(milliseconds: 1200));
    }
    
    widget.onComplete();
  }

  @override
  void dispose() {
    _logoController.dispose();
    _beamController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          // Wave Background Animation
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _beamController,
              builder: (context, child) {
                return CustomPaint(
                  painter: WavePainter(
                    animationValue: _beamController.value,
                    color: Colors.cyanAccent.withValues(alpha: 0.05),
                  ),
                );
              },
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _logoScale,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Colors.cyanAccent, Color(0xFF0891B2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.5),
                          blurRadius: 30,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Text(
                        "S",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 48),
                Text(
                  _loadingText,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 200,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: const LinearProgressIndicator(
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.cyanAccent),
                      minHeight: 2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Scanning Beam
          AnimatedBuilder(
            animation: _beamPosition,
            builder: (context, child) {
              return Positioned(
                top: MediaQuery.of(context).size.height * _beamPosition.value,
                left: 0,
                right: 0,
                child: Container(
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.cyanAccent.withValues(alpha: 0.1),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  final double animationValue;
  final Color color;

  WavePainter({required this.animationValue, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final path = Path();
    final yCenter = size.height * 0.8;
    
    for (var i = 0; i < 3; i++) {
      path.reset();
      path.moveTo(0, yCenter + (i * 20));
      
      for (double x = 0; x <= size.width; x++) {
        final y = yCenter + 
            (i * 20) + 
            math.sin((x / size.width * 2 * math.pi) + (animationValue * 2 * math.pi) + (i * 0.5)) * 30;
        path.lineTo(x, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) => true;
}
