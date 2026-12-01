import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Preset color themes for floating glass mosaic textures.
enum GlassMosaicTheme {
  cyanTeal,
  purplePink,
  deepBlue,
  goldAmber,
  multiTone,
}

/// A lightweight, reusable overlay rendering translucent, softly illuminated,
/// floating glass mosaic squares embedded into cards and panels.
class GlassMosaicOverlay extends StatelessWidget {
  /// Seed/variant index to vary square positioning organically per card (0..7+).
  final int variant;

  /// Theme tint matching the parent component's palette.
  final GlassMosaicTheme theme;

  /// Primary accent color to tint mosaic squares directly if provided.
  final Color? primaryTint;

  /// Opacity multiplier (0.0 .. 1.0) to fine-tune visibility.
  final double opacityMultiplier;

  /// Density factor controlling how many squares appear (default 1.0, e.g. 5-7 squares).
  final double density;

  const GlassMosaicOverlay({
    super.key,
    this.variant = 0,
    this.theme = GlassMosaicTheme.cyanTeal,
    this.primaryTint,
    this.opacityMultiplier = 1.0,
    this.density = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: GlassMosaicPainter(
          variant: variant,
          theme: theme,
          primaryTint: primaryTint,
          opacityMultiplier: opacityMultiplier,
          density: density,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Custom painter that renders translucent rounded glass squares with layered opacities,
/// subtle glass borders, and soft particle glows.
class GlassMosaicPainter extends CustomPainter {
  final int variant;
  final GlassMosaicTheme theme;
  final Color? primaryTint;
  final double opacityMultiplier;
  final double density;

  GlassMosaicPainter({
    required this.variant,
    required this.theme,
    this.primaryTint,
    required this.opacityMultiplier,
    required this.density,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final double width = size.width;
    final double height = size.height;

    // Retrieve color palette based on theme or primaryTint
    final List<Color> colors = _getPaletteColors();

    // Deterministic pseudo-random positions based on variant
    final List<_MosaicSquareData> squares = _generateSquares(width, height, colors);

    for (final square in squares) {
      _drawSingleSquare(canvas, square);
    }
  }

  List<Color> _getPaletteColors() {
    if (primaryTint != null) {
      return [
        primaryTint!,
        primaryTint!.withValues(alpha: 0.7),
        const Color(0xFF38BDF8),
        const Color(0xFFC026D3),
      ];
    }

    switch (theme) {
      case GlassMosaicTheme.cyanTeal:
        return const [
          Color(0xFF06B6D4), // Cyan
          Color(0xFF22D3EE), // Ice Cyan
          Color(0xFF14B8A6), // Teal
          Color(0xFF38BDF8), // Light Blue
        ];
      case GlassMosaicTheme.purplePink:
        return const [
          Color(0xFF8B5CF6), // Violet
          Color(0xFFC026D3), // Magenta
          Color(0xFFEC4899), // Pink
          Color(0xFF6366F1), // Indigo
        ];
      case GlassMosaicTheme.deepBlue:
        return const [
          Color(0xFF3B82F6), // Blue
          Color(0xFF06B6D4), // Cyan
          Color(0xFF6366F1), // Indigo
          Color(0xFF1E40AF), // Cobalt
        ];
      case GlassMosaicTheme.goldAmber:
        return const [
          Color(0xFFF59E0B), // Amber
          Color(0xFFFFD166), // Warm yellow
          Color(0xFFF97316), // Orange
          Color(0xFF22D3EE), // Cyan accent
        ];
      case GlassMosaicTheme.multiTone:
        return const [
          Color(0xFF06B6D4), // Cyan
          Color(0xFF8B5CF6), // Purple
          Color(0xFFEC4899), // Pink
          Color(0xFF38BDF8), // Blue
        ];
    }
  }

  List<_MosaicSquareData> _generateSquares(double width, double height, List<Color> colors) {
    final List<_MosaicSquareData> list = [];
    final int v = variant % 8;

    // Define floating square anchors normalized (0.0 to 1.0)
    final List<List<double>> layouts = [
      // Layout 0
      [
        0.82, 0.15, 26, 6, 0.12, 0, 0,
        0.12, 0.75, 18, 5, 0.06, 1, 15,
        0.65, 0.78, 22, 5, 0.09, 2, -10,
        0.42, 0.22, 14, 4, 0.05, 3, 20,
        0.88, 0.62, 16, 4, 0.07, 0, 5,
        0.25, 0.40, 20, 5, 0.08, 1, -5,
      ],
      // Layout 1
      [
        0.10, 0.20, 24, 6, 0.11, 1, -12,
        0.78, 0.28, 18, 4, 0.06, 0, 18,
        0.85, 0.80, 28, 7, 0.13, 2, 8,
        0.35, 0.72, 16, 4, 0.05, 3, -15,
        0.58, 0.18, 20, 5, 0.09, 0, 10,
        0.18, 0.65, 14, 4, 0.07, 1, 25,
      ],
      // Layout 2
      [
        0.75, 0.12, 22, 5, 0.10, 2, 14,
        0.20, 0.25, 16, 4, 0.06, 3, -8,
        0.88, 0.70, 30, 7, 0.12, 0, -18,
        0.15, 0.82, 20, 5, 0.08, 1, 12,
        0.50, 0.80, 14, 4, 0.05, 2, 5,
        0.38, 0.15, 18, 4, 0.07, 0, -20,
      ],
      // Layout 3
      [
        0.86, 0.22, 28, 6, 0.12, 0, -10,
        0.14, 0.18, 20, 5, 0.08, 1, 15,
        0.72, 0.75, 16, 4, 0.06, 2, 22,
        0.30, 0.70, 24, 6, 0.10, 3, -12,
        0.52, 0.32, 14, 4, 0.05, 0, 8,
      ],
      // Layout 4
      [
        0.80, 0.18, 20, 5, 0.09, 3, 10,
        0.18, 0.72, 26, 6, 0.11, 2, -15,
        0.62, 0.82, 18, 4, 0.07, 1, 12,
        0.32, 0.22, 15, 4, 0.06, 0, -8,
        0.90, 0.68, 22, 5, 0.10, 1, 20,
      ],
      // Layout 5
      [
        0.15, 0.15, 22, 5, 0.09, 1, 8,
        0.84, 0.25, 16, 4, 0.06, 0, -14,
        0.70, 0.72, 28, 7, 0.12, 3, 18,
        0.38, 0.82, 18, 4, 0.07, 2, -10,
        0.22, 0.58, 14, 4, 0.05, 1, 22,
      ],
      // Layout 6
      [
        0.88, 0.16, 24, 6, 0.11, 0, 15,
        0.24, 0.30, 18, 4, 0.07, 1, -12,
        0.76, 0.78, 20, 5, 0.09, 2, 8,
        0.12, 0.80, 16, 4, 0.05, 3, -20,
        0.48, 0.18, 15, 4, 0.06, 0, 5,
      ],
      // Layout 7
      [
        0.82, 0.20, 26, 6, 0.12, 1, -18,
        0.16, 0.24, 20, 5, 0.08, 0, 14,
        0.68, 0.80, 16, 4, 0.06, 3, 10,
        0.28, 0.75, 24, 6, 0.10, 2, -8,
        0.54, 0.28, 14, 4, 0.05, 1, 25,
      ],
    ];

    final raw = layouts[v];
    final count = (raw.length / 7).floor();

    for (int i = 0; i < count; i++) {
      final double normX = raw[i * 7 + 0];
      final double normY = raw[i * 7 + 1];
      final double baseSize = raw[i * 7 + 2];
      final double baseRadius = raw[i * 7 + 3];
      final double baseAlpha = raw[i * 7 + 4];
      final int colorIdx = (raw[i * 7 + 5]).toInt() % colors.length;
      final double rotationDeg = raw[i * 7 + 6];

      // Scale square size slightly for very small cards, but cap max size
      final double sizeScale = math.min(width, height) < 120 ? 0.75 : 1.0;
      final double squareSize = math.max(10.0, baseSize * sizeScale);
      final double cornerRadius = math.max(3.0, baseRadius * sizeScale);

      final double posX = normX * width;
      final double posY = normY * height;

      final double alpha = (baseAlpha * opacityMultiplier).clamp(0.02, 0.18);

      list.add(_MosaicSquareData(
        x: posX,
        y: posY,
        size: squareSize,
        radius: cornerRadius,
        opacity: alpha,
        color: colors[colorIdx],
        rotationRad: rotationDeg * math.pi / 180,
      ));
    }

    return list;
  }

  void _drawSingleSquare(Canvas canvas, _MosaicSquareData data) {
    canvas.save();
    canvas.translate(data.x, data.y);
    if (data.rotationRad != 0) {
      canvas.rotate(data.rotationRad);
    }

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: data.size,
      height: data.size,
    );

    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(data.radius));

    // 1. Soft Translucent Fill (Frosted Glass Effect)
    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          data.color.withValues(alpha: data.opacity * 1.2),
          data.color.withValues(alpha: data.opacity * 0.4),
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, fillPaint);

    // 2. Ultra-Thin Luminous Glass Border
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: math.min(0.28, data.opacity * 2.2)),
          data.color.withValues(alpha: math.min(0.20, data.opacity * 1.5)),
          Colors.transparent,
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, borderPaint);

    // 3. Optional subtle top-left specular reflection highlight
    final highlightPath = Path()
      ..moveTo(rect.left + data.radius, rect.top)
      ..lineTo(rect.right - data.radius, rect.top);

    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: math.min(0.35, data.opacity * 2.5));

    canvas.drawPath(highlightPath, highlightPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GlassMosaicPainter oldDelegate) {
    return oldDelegate.variant != variant ||
        oldDelegate.theme != theme ||
        oldDelegate.primaryTint != primaryTint ||
        oldDelegate.opacityMultiplier != opacityMultiplier ||
        oldDelegate.density != density;
  }
}

class _MosaicSquareData {
  final double x;
  final double y;
  final double size;
  final double radius;
  final double opacity;
  final Color color;
  final double rotationRad;

  _MosaicSquareData({
    required this.x,
    required this.y,
    required this.size,
    required this.radius,
    required this.opacity,
    required this.color,
    required this.rotationRad,
  });
}
