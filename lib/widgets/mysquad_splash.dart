import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

class MySquadSplash extends StatefulWidget {
  final VoidCallback onComplete;
  const MySquadSplash({super.key, required this.onComplete});

  @override
  State<MySquadSplash> createState() => _MySquadSplashState();
}

class _MySquadSplashState extends State<MySquadSplash> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  String _loadingText = "Joining the Squad...";

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 120),
    )..repeat();

    _startTextSequence();
  }

  void _startTextSequence() async {
    final texts = [
      "Joining the Squad...",
      "Syncing with Friends...",
      "Preparing the Community...",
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
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F2C),
      body: Stack(
        children: [
          // 1. Full-screen Vertical Gradient Background
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF0F2557), // Top
                    Color(0xFF231A63), // Middle
                    Color(0xFF0A0F2C), // Bottom
                  ],
                  stops: [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),

          // 2. Three Blurred Glow Circles (Teal top-left, Fuchsia right-middle, Indigo bottom-left)
          Positioned(
            top: size.height * 0.05,
            left: -size.width * 0.15,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: size.width * 0.65,
                height: size.width * 0.65,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF2DD4BF).withValues(alpha: 0.20),
                ),
              ),
            ),
          ),
          Positioned(
            top: size.height * 0.35,
            right: -size.width * 0.20,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: size.width * 0.70,
                height: size.width * 0.70,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD946EF).withValues(alpha: 0.20),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: size.height * 0.10,
            left: -size.width * 0.15,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                width: size.width * 0.60,
                height: size.width * 0.60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF6366F1).withValues(alpha: 0.30),
                ),
              ),
            ),
          ),

          // 3. Main Continuous Animation Loop Engine
          AnimatedBuilder(
            animation: _animController,
            builder: (context, _) {
              final double t = _animController.value * 120.0; // Elapsed seconds

              // 9s floating tile loop animation (12px float, 10-deg rotation)
              final double floatCycle = (t % 9.0) / 9.0 * 2 * math.pi;
              final double tileDy = math.sin(floatCycle) * 12.0;
              final double tileAngle = math.sin(floatCycle) * (10.0 * math.pi / 180.0);

              return Stack(
                children: [
                  // 8 Twinkling Stars
                  CustomPaint(
                    size: Size.infinite,
                    painter: TwinkleStarsPainter(elapsedSeconds: t),
                  ),

                  // 4 Floating Translucent Tiles
                  _buildFloatingTile(
                    left: size.width * 0.08,
                    top: size.height * 0.38 + tileDy,
                    size: 40,
                    angle: tileAngle,
                  ),
                  _buildFloatingTile(
                    left: size.width * 0.10,
                    top: size.height * 0.62 - tileDy,
                    size: 30,
                    angle: -tileAngle,
                  ),
                  _buildFloatingTile(
                    right: size.width * 0.08,
                    top: size.height * 0.32 - tileDy,
                    size: 44,
                    angle: tileAngle * 0.8,
                  ),
                  _buildFloatingTile(
                    right: size.width * 0.06,
                    top: size.height * 0.60 + tileDy,
                    size: 48,
                    angle: -tileAngle * 0.9,
                  ),
                ],
              );
            },
          ),

          // 4. Crescent Moon (Top Centre, 112x112, 48dp from top)
          Positioned(
            top: 48,
            left: (size.width - 112) / 2,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Soft Amber Glow behind moon
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFCD980).withValues(alpha: 0.25),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),
                // Crescent Moon Custom Paint
                const CustomPaint(
                  size: Size(112, 112),
                  painter: CrescentMoonPainter(),
                ),
              ],
            ),
          ),

          // 5. Main Stage (Floating Stat Chips + Mascots + Title + Loader)
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, _) {
                  final double t = _animController.value * 120.0;

                  // Mascot bobbing durations & phases
                  final double dyTealo = math.sin(t * 2 * math.pi / 4.0) * 10.0;
                  final double dyBerry = math.sin((t + 0.8) * 2 * math.pi / 3.4) * 10.0;
                  final double dySunny = math.sin((t + 1.6) * 2 * math.pi / 3.8) * 10.0;

                  // Eye blink progress (~every 5s, 200ms duration)
                  double blinkProgress = 0.0;
                  final double blinkTime = t % 5.0;
                  if (blinkTime < 0.2) {
                    blinkProgress = math.sin(blinkTime / 0.2 * math.pi);
                  }

                  // Floating chip bobbing
                  final double dyStreak = math.sin((t + 0.3) * 2 * math.pi / 3.6) * 6.0;
                  final double dyRank = math.sin((t + 1.2) * 2 * math.pi / 4.2) * 6.0;
                  final double dyPoints = math.sin((t + 2.1) * 2 * math.pi / 3.2) * 6.0;

                  // Loader animated progress (8% -> 64% loop)
                  final double loaderProgress = 0.08 + 0.56 * ((t % 3.0) / 3.0);

                  return Column(
                    children: [
                      SizedBox(height: math.max(160.0, size.height * 0.20)),

                      // Stat Chips & Mascots Responsive Stage
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                // Floating Stat Chip: Top-Left (Streak)
                                Positioned(
                                  top: 10 + dyStreak,
                                  left: 16,
                                  child: _buildGlassChip(
                                    emoji: "🔥",
                                    emojiAccent: const Color(0xFFFF6B00),
                                    title: "1 day streak",
                                    subtitle: "active",
                                  ),
                                ),

                                // Floating Stat Chip: Top-Right (#1 Spot)
                                Positioned(
                                  top: 74 + dyRank,
                                  right: 16,
                                  child: _buildGlassChip(
                                    emoji: "👑",
                                    emojiAccent: const Color(0xFFFFD700),
                                    title: "#1 Spot",
                                    subtitle: "community",
                                  ),
                                ),

                                // Mascot Trio Stage (Scaled Responsively)
                                Positioned(
                                  top: 36,
                                  bottom: 50,
                                  child: FittedBox(
                                    fit: BoxFit.contain,
                                    child: SizedBox(
                                      width: 360,
                                      height: 250,
                                      child: Stack(
                                        clipBehavior: Clip.none,
                                        alignment: Alignment.center,
                                        children: [
                                          // Soft Teal Ellipse Glow under all 3 mascots
                                          Positioned(
                                            bottom: 0,
                                            child: Container(
                                              width: 310,
                                              height: 40,
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(100),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: const Color(0xFF2DD4BF).withValues(alpha: 0.20),
                                                    blurRadius: 36,
                                                    spreadRadius: 10,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),

                                          // Left Mascot: Berry (~116 wide, round)
                                          Positioned(
                                            left: 10,
                                            top: 100 + dyBerry,
                                            child: MascotBerryWidget(
                                              width: 116,
                                              height: 116,
                                              blinkProgress: blinkProgress,
                                            ),
                                          ),

                                          // Right Mascot: Sunny (~104 wide, round)
                                          Positioned(
                                            right: 14,
                                            top: 115 + dySunny,
                                            child: MascotSunnyWidget(
                                              width: 104,
                                              height: 104,
                                              blinkProgress: blinkProgress,
                                            ),
                                          ),

                                          // Center Leader Mascot: Tealo (~190 wide, 230 tall egg)
                                          Positioned(
                                            left: 85,
                                            top: 0 + dyTealo,
                                            child: MascotTealoWidget(
                                              width: 190,
                                              height: 230,
                                              blinkProgress: blinkProgress,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                // Floating Stat Chip: Bottom Center (+2 pts)
                                Positioned(
                                  bottom: 0 + dyPoints,
                                  child: _buildGlassChip(
                                    emoji: "✨",
                                    emojiAccent: const Color(0xFF5EEAD4),
                                    title: "+2 pts",
                                    subtitle: "squad bonus",
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 6. Title Section ("MY SQUAD" + Tagline)
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Color(0xFFA5F3FC),
                          ],
                        ).createShader(bounds),
                        child: Text(
                          "MY SQUAD",
                          style: TextStyle(
                            fontSize: 44,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 5.0,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: const Color(0xFF5EEAD4).withValues(alpha: 0.55),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _loadingText,
                        style: TextStyle(
                          color: const Color(0xFFA5F3FC).withValues(alpha: 0.80),
                          fontSize: 14,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 32),

                      // 7. Bottom Loader Bar & Subtext Label
                      Padding(
                        padding: const EdgeInsets.fromLTRB(40, 0, 40, 48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 8-tall pill track with gradient fill & teal glow
                            Container(
                              height: 8,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: loaderProgress.clamp(0.08, 1.0),
                                child: Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF22D3EE),
                                        Color(0xFF5EEAD4),
                                        Color(0xFFFCD34D),
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF5EEAD4).withValues(alpha: 0.60),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              "GATHERING THE SQUAD…",
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.40),
                                fontSize: 11,
                                letterSpacing: 2.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Floating translucent rounded square tile builder
  Widget _buildFloatingTile({
    double? left,
    double? top,
    double? right,
    double? bottom,
    required double size,
    required double angle,
  }) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.28),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
              width: 1.0,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.18),
                Colors.white.withValues(alpha: 0.02),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Glassmorphic Floating Stat Chip Builder
  Widget _buildGlassChip({
    required String emoji,
    required Color emojiAccent,
    required String title,
    required String subtitle,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 1.0),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.14),
                Colors.white.withValues(alpha: 0.04),
              ],
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: emojiAccent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.50),
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// CustomPainter for 8 Twinkling Stars
class TwinkleStarsPainter extends CustomPainter {
  final double elapsedSeconds;
  TwinkleStarsPainter({required this.elapsedSeconds});

  @override
  void paint(Canvas canvas, Size size) {
    final starOffsets = [
      Offset(size.width * 0.12, size.height * 0.15),
      Offset(size.width * 0.85, size.height * 0.10),
      Offset(size.width * 0.28, size.height * 0.28),
      Offset(size.width * 0.72, size.height * 0.32),
      Offset(size.width * 0.08, size.height * 0.52),
      Offset(size.width * 0.92, size.height * 0.58),
      Offset(size.width * 0.20, size.height * 0.78),
      Offset(size.width * 0.82, size.height * 0.82),
    ];

    for (int i = 0; i < starOffsets.length; i++) {
      final double cycle = ((elapsedSeconds + i * 0.375) % 3.0) / 3.0;
      final double opacity = (0.2 + 0.8 * (0.5 + 0.5 * math.sin(cycle * 2 * math.pi))).clamp(0.2, 1.0);

      final paint = Paint()
        ..color = Colors.white.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(starOffsets[i], 1.5, paint);
    }
  }

  @override
  bool shouldRepaint(TwinkleStarsPainter oldDelegate) => true;
}

/// CustomPainter for Crescent Moon (Top Centre, 112x112)
class CrescentMoonPainter extends CustomPainter {
  const CrescentMoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);

    // 1. Crescent Path via PathOperation.difference
    final Path fullCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));

    final Path cutoutCircle = Path()
      ..addOval(Rect.fromCircle(
        center: Offset(center.dx - radius * 0.40, center.dy - radius * 0.12),
        radius: radius * 0.95,
      ));

    final Path crescentPath = Path.combine(
      PathOperation.difference,
      fullCircle,
      cutoutCircle,
    );

    // 2. Radial Gradient Fill (#FFFBE0 -> #FCD980)
    final Paint fillPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.2, -0.2),
        radius: 0.85,
        colors: [
          Color(0xFFFFFBE0),
          Color(0xFFFCD980),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(crescentPath, fillPaint);

    // 3. Three faint crater dots (#E8C35F at 50%) clipped inside crescent
    canvas.save();
    canvas.clipPath(crescentPath);

    final Paint craterPaint = Paint()
      ..color = const Color(0xFFE8C35F).withValues(alpha: 0.50)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(size.width * 0.54, size.height * 0.38), 6.5, craterPaint);
    canvas.drawCircle(Offset(size.width * 0.64, size.height * 0.60), 8.0, craterPaint);
    canvas.drawCircle(Offset(size.width * 0.48, size.height * 0.74), 5.0, craterPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Widget for Center Leader Mascot "Tealo" (~190x230, Chubby Egg/Blob)
class MascotTealoWidget extends StatelessWidget {
  final double width;
  final double height;
  final double blinkProgress;

  const MascotTealoWidget({
    super.key,
    required this.width,
    required this.height,
    required this.blinkProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: MascotTealoPainter(blinkProgress: blinkProgress),
      ),
    );
  }
}

class MascotTealoPainter extends CustomPainter {
  final double blinkProgress;
  MascotTealoPainter({required this.blinkProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Black 30% Elliptical Ground Shadow
    final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.30);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.96),
        width: w * 0.76,
        height: 18,
      ),
      shadowPaint,
    );

    // 2. Stubby Teal #14B8A6 Arms (attached to left & right lower sides)
    final armPaint = Paint()
      ..color = const Color(0xFF14B8A6)
      ..style = PaintingStyle.fill;

    // Left arm nub
    canvas.save();
    canvas.translate(w * 0.11, h * 0.55);
    canvas.rotate(-0.35);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 34, height: 22),
        const Radius.circular(11),
      ),
      armPaint,
    );
    canvas.restore();

    // Right arm nub
    canvas.save();
    canvas.translate(w * 0.89, h * 0.55);
    canvas.rotate(0.35);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 34, height: 22),
        const Radius.circular(11),
      ),
      armPaint,
    );
    canvas.restore();

    // 3. Chubby Egg Body Radial Gradient (#9FF5E6 -> #2DD4BF -> #0B8F86)
    // Body starts at top Y=0.18, height=0.74, width=0.82
    final bodyRect = Rect.fromLTWH(w * 0.09, h * 0.18, w * 0.82, h * 0.74);

    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.35, -0.40),
        radius: 0.85,
        colors: [
          Color(0xFF9FF5E6),
          Color(0xFF2DD4BF),
          Color(0xFF0B8F86),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(bodyRect);

    final RRect bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      Radius.circular(w * 0.38),
    );
    canvas.drawRRect(bodyRRect, bodyPaint);

    // 4. Glossy White Highlight Arc at 45% Opacity (top-left of head)
    final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    canvas.save();
    canvas.translate(w * 0.28, h * 0.29);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.32, height: h * 0.12),
      highlightPaint,
    );
    canvas.restore();

    // 5. Pink Beanie Cap (Sits ON TOP of head) + Cyan Rim + Yellow Pom-Pom
    // Beanie dome extends from Y=0.07 to Y=0.24 across head top
    final Path beanieDome = Path()
      ..moveTo(w * 0.22, h * 0.23)
      ..quadraticBezierTo(w * 0.50, h * 0.05, w * 0.78, h * 0.23)
      ..quadraticBezierTo(w * 0.50, h * 0.27, w * 0.22, h * 0.23)
      ..close();

    final beanieRect = Rect.fromLTWH(w * 0.20, h * 0.05, w * 0.60, h * 0.22);
    final beaniePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFF7A9C), Color(0xFFE0305F)],
      ).createShader(beanieRect);

    canvas.drawPath(beanieDome, beaniePaint);

    // Beanie Cyan/Teal Curved Rim Band (#5EEAD4)
    final rimPaint = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    final Path rimPath = Path()
      ..moveTo(w * 0.22, h * 0.23)
      ..quadraticBezierTo(w * 0.50, h * 0.27, w * 0.78, h * 0.23);
    canvas.drawPath(rimPath, rimPaint);

    // Yellow Pom-Pom ball sitting on top apex of beanie
    final pomPaint = Paint()..color = const Color(0xFFFFD23F);
    canvas.drawCircle(Offset(w * 0.50, h * 0.06), 13.0, pomPaint);
    final pomShine = Paint()..color = Colors.white.withValues(alpha: 0.60);
    canvas.drawCircle(Offset(w * 0.46, h * 0.04), 4.0, pomShine);

    // 6. Large Warm Eyes (Radius 20, Navy #1A1440 Pupil, 2 White Highlights)
    final double eyeCenterY = h * 0.45;
    final double leftEyeX = w * 0.37;
    final double rightEyeX = w * 0.63;

    _drawMascotEye(
      canvas,
      center: Offset(leftEyeX, eyeCenterY),
      eyeRadius: 20.0,
      pupilRadius: 11.5,
      blinkProgress: blinkProgress,
    );

    _drawMascotEye(
      canvas,
      center: Offset(rightEyeX, eyeCenterY),
      eyeRadius: 20.0,
      pupilRadius: 11.5,
      blinkProgress: blinkProgress,
    );

    // 7. Blush Cheeks (#FF9DB5 at 60%, horizontal pill RRect)
    final blushPaint = Paint()..color = const Color(0xFFFF9DB5).withValues(alpha: 0.60);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.23, h * 0.53), width: 30, height: 13),
        const Radius.circular(6.5),
      ),
      blushPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(w * 0.77, h * 0.53), width: 30, height: 13),
        const Radius.circular(6.5),
      ),
      blushPaint,
    );

    // 8. Smile (#0B3B3A, Stroke 4.5, Tiny Pink Tongue)
    final Path mouthPath = Path()
      ..moveTo(w * 0.42, h * 0.52)
      ..quadraticBezierTo(w * 0.50, h * 0.61, w * 0.58, h * 0.52);

    // Tiny pink tongue inside mouth
    canvas.save();
    canvas.clipPath(mouthPath);
    final tonguePaint = Paint()..color = const Color(0xFFFF7A9C);
    canvas.drawCircle(Offset(w * 0.50, h * 0.56), 7.5, tonguePaint);
    canvas.restore();

    final mouthPaint = Paint()
      ..color = const Color(0xFF0B3B3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(mouthPath, mouthPaint);

    // 9. Two Small White 4-Point Sparkle Stars
    _drawSparkleStar(canvas, center: Offset(w * 0.10, h * 0.14), outerRadius: 9, innerRadius: 2.5);
    _drawSparkleStar(canvas, center: Offset(w * 0.90, h * 0.10), outerRadius: 11, innerRadius: 3.0);
  }

  @override
  bool shouldRepaint(MascotTealoPainter oldDelegate) => oldDelegate.blinkProgress != blinkProgress;
}

/// Widget for Left Mascot "Berry" (~116 wide, round)
class MascotBerryWidget extends StatelessWidget {
  final double width;
  final double height;
  final double blinkProgress;

  const MascotBerryWidget({
    super.key,
    required this.width,
    required this.height,
    required this.blinkProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: MascotBerryPainter(blinkProgress: blinkProgress),
      ),
    );
  }
}

class MascotBerryPainter extends CustomPainter {
  final double blinkProgress;
  MascotBerryPainter({required this.blinkProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Black 30% Elliptical Ground Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.94), width: w * 0.80, height: 14),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    // 2. Teal #5EEAD4 Loop Handle on top & Side Nubs
    final handlePaint = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final Path handlePath = Path()
      ..moveTo(w * 0.42, h * 0.18)
      ..cubicTo(w * 0.42, h * 0.02, w * 0.58, h * 0.02, w * 0.58, h * 0.18);
    canvas.drawPath(handlePath, handlePaint);

    // Side nubs
    final nubPaint = Paint()..color = const Color(0xFFFF5A82);
    canvas.drawCircle(Offset(w * 0.08, h * 0.55), 8.0, nubPaint);
    canvas.drawCircle(Offset(w * 0.92, h * 0.55), 8.0, nubPaint);

    // 3. Body Gradient (#FF9DB5 -> #FF5A82 -> #D9345F)
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.54),
      width: w * 0.84,
      height: w * 0.84,
    );

    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.30, -0.35),
        radius: 0.85,
        colors: [
          Color(0xFFFF9DB5),
          Color(0xFFFF5A82),
          Color(0xFFD9345F),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(bodyRect);

    canvas.drawOval(bodyRect, bodyPaint);

    // 4. Glossy White Highlight Ellipse at 45% opacity
    final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    canvas.save();
    canvas.translate(w * 0.34, h * 0.32);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.28, height: h * 0.12),
      highlightPaint,
    );
    canvas.restore();

    // 5. Eyes
    final double eyeY = h * 0.50;
    _drawMascotEye(
      canvas,
      center: Offset(w * 0.35, eyeY),
      eyeRadius: 13.0,
      pupilRadius: 7.5,
      blinkProgress: blinkProgress,
    );
    _drawMascotEye(
      canvas,
      center: Offset(w * 0.65, eyeY),
      eyeRadius: 13.0,
      pupilRadius: 7.5,
      blinkProgress: blinkProgress,
    );

    // 6. Pink Blush & Dark Smile
    final blushPaint = Paint()..color = const Color(0xFFFF9DB5).withValues(alpha: 0.55);
    canvas.drawCircle(Offset(w * 0.22, h * 0.58), 6.5, blushPaint);
    canvas.drawCircle(Offset(w * 0.78, h * 0.58), 6.5, blushPaint);

    final mouthPaint = Paint()
      ..color = const Color(0xFF1A1440)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final Path mouthPath = Path()
      ..moveTo(w * 0.42, h * 0.58)
      ..quadraticBezierTo(w * 0.50, h * 0.66, w * 0.58, h * 0.58);
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(MascotBerryPainter oldDelegate) => oldDelegate.blinkProgress != blinkProgress;
}

/// Widget for Right Mascot "Sunny" (~104 wide, round)
class MascotSunnyWidget extends StatelessWidget {
  final double width;
  final double height;
  final double blinkProgress;

  const MascotSunnyWidget({
    super.key,
    required this.width,
    required this.height,
    required this.blinkProgress,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: MascotSunnyPainter(blinkProgress: blinkProgress),
      ),
    );
  }
}

class MascotSunnyPainter extends CustomPainter {
  final double blinkProgress;
  MascotSunnyPainter({required this.blinkProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // 1. Black 30% Elliptical Ground Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.94), width: w * 0.78, height: 13),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    // 2. Antenna with Pink #FF5A82 ball on top
    final stemPaint = Paint()
      ..color = const Color(0xFF1A1440)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.50, h * 0.20), Offset(w * 0.50, h * 0.08), stemPaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.06), 6.5, Paint()..color = const Color(0xFFFF5A82));

    // 3. Body Gradient (#FFF0A0 -> #FFC933 -> #F29A0C)
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.54),
      width: w * 0.82,
      height: w * 0.82,
    );

    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.30, -0.35),
        radius: 0.85,
        colors: [
          Color(0xFFFFF0A0),
          Color(0xFFFFC933),
          Color(0xFFF29A0C),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(bodyRect);

    canvas.drawOval(bodyRect, bodyPaint);

    // 4. Glossy White Highlight Ellipse at 45% opacity
    final highlightPaint = Paint()..color = Colors.white.withValues(alpha: 0.45);
    canvas.save();
    canvas.translate(w * 0.34, h * 0.32);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.26, height: h * 0.11),
      highlightPaint,
    );
    canvas.restore();

    // 5. Eyes
    final double eyeY = h * 0.50;
    _drawMascotEye(
      canvas,
      center: Offset(w * 0.35, eyeY),
      eyeRadius: 12.0,
      pupilRadius: 7.0,
      blinkProgress: blinkProgress,
    );
    _drawMascotEye(
      canvas,
      center: Offset(w * 0.65, eyeY),
      eyeRadius: 12.0,
      pupilRadius: 7.0,
      blinkProgress: blinkProgress,
    );

    // 6. Orange Blush & Brown #5A3200 Smile
    final blushPaint = Paint()..color = const Color(0xFFF97316).withValues(alpha: 0.50);
    canvas.drawCircle(Offset(w * 0.22, h * 0.58), 6.0, blushPaint);
    canvas.drawCircle(Offset(w * 0.78, h * 0.58), 6.0, blushPaint);

    final mouthPaint = Paint()
      ..color = const Color(0xFF5A3200)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final Path mouthPath = Path()
      ..moveTo(w * 0.42, h * 0.58)
      ..quadraticBezierTo(w * 0.50, h * 0.66, w * 0.58, h * 0.58);
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(MascotSunnyPainter oldDelegate) => oldDelegate.blinkProgress != blinkProgress;
}

/// Helper function to draw Mascot Eyes (White background, Navy #1A1440 pupil, 2 White highlights)
void _drawMascotEye(
  Canvas canvas, {
  required Offset center,
  required double eyeRadius,
  required double pupilRadius,
  required double blinkProgress,
}) {
  final double eyeScaleY = (1.0 - (blinkProgress * 0.9)).clamp(0.10, 1.0);

  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(1.0, eyeScaleY);

  if (eyeScaleY > 0.25) {
    // White eye background
    canvas.drawCircle(Offset.zero, eyeRadius, Paint()..color = Colors.white);

    // Navy #1A1440 pupil offset slightly down-right
    final Offset pupilOffset = Offset(pupilRadius * 0.15, pupilRadius * 0.15);
    final pupilPaint = Paint()..color = const Color(0xFF1A1440);
    canvas.drawCircle(pupilOffset, pupilRadius, pupilPaint);

    // Two White Highlights per pupil
    final highlight1 = Offset(pupilOffset.dx - pupilRadius * 0.35, pupilOffset.dy - pupilRadius * 0.35);
    final highlight2 = Offset(pupilOffset.dx + pupilRadius * 0.35, pupilOffset.dy + pupilRadius * 0.35);

    canvas.drawCircle(highlight1, pupilRadius * 0.32, Paint()..color = Colors.white);
    canvas.drawCircle(highlight2, pupilRadius * 0.18, Paint()..color = Colors.white);
  } else {
    // Closed happy eye stroke
    final linePaint = Paint()
      ..color = const Color(0xFF1A1440)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final Path eyeArc = Path()
      ..moveTo(-eyeRadius * 0.7, 0)
      ..quadraticBezierTo(0, eyeRadius * 0.6, eyeRadius * 0.7, 0);
    canvas.drawPath(eyeArc, linePaint);
  }

  canvas.restore();
}

/// Helper function to draw 4-Pointed Sparkle Stars
void _drawSparkleStar(
  Canvas canvas, {
  required Offset center,
  required double outerRadius,
  required double innerRadius,
}) {
  final path = Path();
  for (int i = 0; i < 8; i++) {
    final double r = (i % 2 == 0) ? outerRadius : innerRadius;
    final double angle = i * math.pi / 4;
    final double x = center.dx + r * math.cos(angle);
    final double y = center.dy + r * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();

  final paint = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill;
  canvas.drawPath(path, paint);
}
