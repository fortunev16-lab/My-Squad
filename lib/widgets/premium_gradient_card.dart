import 'package:flutter/material.dart';
import 'glass_mosaic_texture.dart';

/// Categories for My Squad Global premium fluid gradient card system.
enum PremiumCardCategory {
  music,
  shop,
  app,
  weeklyStreak,
  gaming,
  communityInvite,
  art,
  spotlightTeal,
}

/// Palette definition for a card category.
class CardGradientPalette {
  final Color baseDark;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color borderColor;
  final Color glowColor;

  const CardGradientPalette({
    required this.baseDark,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.borderColor,
    required this.glowColor,
  });

  /// Music cards: Deep indigo (#171C50), Rich violet (#5127A5), Subtle electric purple (#783BCE)
  static const CardGradientPalette music = CardGradientPalette(
    baseDark: Color(0xFF0F122B),
    primary: Color(0xFF171C50),
    secondary: Color(0xFF5127A5),
    accent: Color(0xFF783BCE),
    borderColor: Color(0xFF783BCE),
    glowColor: Color(0xFF5127A5),
  );

  /// Shop cards: Dark bronze (#382A19), Burnt orange (#A85B13), Muted amber (#E99A25)
  static const CardGradientPalette shop = CardGradientPalette(
    baseDark: Color(0xFF1D140C),
    primary: Color(0xFF382A19),
    secondary: Color(0xFFA85B13),
    accent: Color(0xFFE99A25),
    borderColor: Color(0xFFE99A25),
    glowColor: Color(0xFFA85B13),
  );

  /// App promotion cards: Midnight blue (#102B59), Deep cobalt (#1454A0), Soft electric blue (#168AD0)
  static const CardGradientPalette app = CardGradientPalette(
    baseDark: Color(0xFF0B1930),
    primary: Color(0xFF102B59),
    secondary: Color(0xFF1454A0),
    accent: Color(0xFF168AD0),
    borderColor: Color(0xFF168AD0),
    glowColor: Color(0xFF1454A0),
  );

  /// Weekly activity and streak cards: Deep teal (#103B49), Muted turquoise (#087D83), Soft aqua (#22BDB5)
  static const CardGradientPalette weeklyStreak = CardGradientPalette(
    baseDark: Color(0xFF0B222B),
    primary: Color(0xFF103B49),
    secondary: Color(0xFF087D83),
    accent: Color(0xFF22BDB5),
    borderColor: Color(0xFF22BDB5),
    glowColor: Color(0xFF087D83),
  );

  /// Gaming cards: Deep navy (#17244D), Rich cobalt (#2949A0), Muted cyan (#278DAE)
  static const CardGradientPalette gaming = CardGradientPalette(
    baseDark: Color(0xFF0C142A),
    primary: Color(0xFF17244D),
    secondary: Color(0xFF2949A0),
    accent: Color(0xFF278DAE),
    borderColor: Color(0xFF278DAE),
    glowColor: Color(0xFF2949A0),
  );

  /// Community and invitation cards: Deep violet (#30205D), Indigo (#49339A), Muted blue (#236C9C)
  static const CardGradientPalette communityInvite = CardGradientPalette(
    baseDark: Color(0xFF181030),
    primary: Color(0xFF30205D),
    secondary: Color(0xFF49339A),
    accent: Color(0xFF236C9C),
    borderColor: Color(0xFF49339A),
    glowColor: Color(0xFF30205D),
  );

  /// Art / Creator cards: Deep plum (#2B0F22), Rich crimson (#6B1139), Subtle electric pink (#BE185D)
  static const CardGradientPalette art = CardGradientPalette(
    baseDark: Color(0xFF1B0B16),
    primary: Color(0xFF2B0F22),
    secondary: Color(0xFF6B1139),
    accent: Color(0xFFBE185D),
    borderColor: Color(0xFFBE185D),
    glowColor: Color(0xFF6B1139),
  );

  /// Spotlight / New Release Teal: Flowing Cyan & Turquoise
  static const CardGradientPalette spotlightTeal = CardGradientPalette(
    baseDark: Color(0xFF072428),
    primary: Color(0xFF0D474E),
    secondary: Color(0xFF0E7490),
    accent: Color(0xFF22D3EE),
    borderColor: Color(0xFF22D3EE),
    glowColor: Color(0xFF0D9488),
  );

  static CardGradientPalette of(PremiumCardCategory category) {
    switch (category) {
      case PremiumCardCategory.music:
        return music;
      case PremiumCardCategory.shop:
        return shop;
      case PremiumCardCategory.app:
        return app;
      case PremiumCardCategory.weeklyStreak:
        return weeklyStreak;
      case PremiumCardCategory.gaming:
        return gaming;
      case PremiumCardCategory.communityInvite:
        return communityInvite;
      case PremiumCardCategory.art:
        return art;
      case PremiumCardCategory.spotlightTeal:
        return spotlightTeal;
    }
  }
}

/// A premium card wrapper rendering fluid, organic curved waves,
/// multi-layered radial lighting, and category-specific color transitions.
class PremiumGradientCard extends StatelessWidget {
  final Widget child;
  final PremiumCardCategory category;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final int waveVariant; // 0, 1, 2, 3 to vary wave shapes naturally
  final VoidCallback? onTap;
  final double borderOpacity;
  final double shadowOpacity;
  final bool enableGlow;
  final bool enableGlassMosaic;

  const PremiumGradientCard({
    super.key,
    required this.child,
    this.category = PremiumCardCategory.music,
    this.borderRadius = 20,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.waveVariant = 0,
    this.onTap,
    this.borderOpacity = 0.22,
    this.shadowOpacity = 0.20,
    this.enableGlow = true,
    this.enableGlassMosaic = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = CardGradientPalette.of(category);
    final radius = BorderRadius.circular(borderRadius);

    Widget content = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enableGlow
            ? [
                BoxShadow(
                  color: palette.glowColor.withValues(alpha: shadowOpacity),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Layer 1: Multi-stop Base Linear Gradient
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: _getBaseBegin(waveVariant),
                    end: _getBaseEnd(waveVariant),
                    colors: [
                      palette.primary.withValues(alpha: 0.95),
                      palette.baseDark.withValues(alpha: 0.98),
                      palette.baseDark,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 2: Multi-spot Ambient Radial Lighting
            Positioned.fill(
              child: CustomPaint(
                painter: _AmbientRadialPainter(
                  primaryColor: palette.secondary,
                  accentColor: palette.accent,
                  variant: waveVariant,
                ),
              ),
            ),

            // Layer 3: Fluid Organic Wave Curves & Luminous Crests
            Positioned.fill(
              child: CustomPaint(
                painter: _FluidWavePainter(
                  palette: palette,
                  variant: waveVariant,
                ),
              ),
            ),

            // Layer 3.5: Translucent Floating Glass Mosaic Texture Overlay
            if (enableGlassMosaic)
              Positioned.fill(
                child: GlassMosaicOverlay(
                  variant: waveVariant,
                  theme: _getMosaicTheme(category),
                  primaryTint: palette.accent,
                ),
              ),

            // Layer 4: Text Contrast Scrim / Soft Readability Protection
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.32),
                    ],
                    stops: const [0.0, 0.6, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 5: Card Content
            Padding(
              padding: padding ?? const EdgeInsets.all(16),
              child: child,
            ),

            // Layer 6: Subtle Category-Tinted Glass Border
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: palette.borderColor.withValues(alpha: borderOpacity),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      );
    }

    return content;
  }

  GlassMosaicTheme _getMosaicTheme(PremiumCardCategory cat) {
    switch (cat) {
      case PremiumCardCategory.music:
      case PremiumCardCategory.art:
      case PremiumCardCategory.communityInvite:
        return GlassMosaicTheme.purplePink;
      case PremiumCardCategory.shop:
        return GlassMosaicTheme.goldAmber;
      case PremiumCardCategory.app:
      case PremiumCardCategory.gaming:
        return GlassMosaicTheme.deepBlue;
      case PremiumCardCategory.weeklyStreak:
      case PremiumCardCategory.spotlightTeal:
        return GlassMosaicTheme.cyanTeal;
    }
  }

  Alignment _getBaseBegin(int variant) {
    switch (variant % 4) {
      case 1:
        return Alignment.topRight;
      case 2:
        return Alignment.bottomLeft;
      case 3:
        return Alignment.centerLeft;
      default:
        return Alignment.topLeft;
    }
  }

  Alignment _getBaseEnd(int variant) {
    switch (variant % 4) {
      case 1:
        return Alignment.bottomLeft;
      case 2:
        return Alignment.topRight;
      case 3:
        return Alignment.centerRight;
      default:
        return Alignment.bottomRight;
    }
  }
}

/// Paints ambient radial glows behind the waves to create liquid depth.
class _AmbientRadialPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;
  final int variant;

  _AmbientRadialPainter({
    required this.primaryColor,
    required this.accentColor,
    required this.variant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // First radial glow (top/corner focal point)
    final Offset center1;
    final double radius1;
    switch (variant % 3) {
      case 1:
        center1 = Offset(size.width * 0.85, size.height * 0.15);
        radius1 = size.width * 0.70;
        break;
      case 2:
        center1 = Offset(size.width * 0.20, size.height * 0.10);
        radius1 = size.width * 0.65;
        break;
      default:
        center1 = Offset(size.width * 0.90, size.height * 0.25);
        radius1 = size.width * 0.80;
    }

    final paint1 = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (center1.dx / size.width) * 2 - 1,
          (center1.dy / size.height) * 2 - 1,
        ),
        radius: radius1 / size.width,
        colors: [
          primaryColor.withValues(alpha: 0.32),
          primaryColor.withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, paint1);

    // Second soft ambient glow near opposite side
    final center2 = Offset(size.width * 0.10, size.height * 0.85);
    final paint2 = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (center2.dx / size.width) * 2 - 1,
          (center2.dy / size.height) * 2 - 1,
        ),
        radius: 0.6,
        colors: [
          accentColor.withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(rect);

    canvas.drawRect(rect, paint2);
  }

  @override
  bool shouldRepaint(covariant _AmbientRadialPainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.variant != variant;
  }
}

/// Paints organic fluid wave shapes and luminous curved crests.
class _FluidWavePainter extends CustomPainter {
  final CardGradientPalette palette;
  final int variant;

  _FluidWavePainter({
    required this.palette,
    required this.variant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final v = variant % 4;

    // Wave 1: Broad fluid organic background wave
    final path1 = Path();
    final Paint wavePaint1 = Paint()..style = PaintingStyle.fill;
    final Paint strokePaint1 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    if (v == 0) {
      // Diagonal fluid wave from top-right sweeping through center-bottom
      path1.moveTo(w * 0.30, 0);
      path1.cubicTo(
        w * 0.65, h * 0.35,
        w * 0.45, h * 0.75,
        w * 1.05, h * 0.90,
      );
      path1.lineTo(w, h);
      path1.lineTo(w, 0);
      path1.close();

      wavePaint1.shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          palette.secondary.withValues(alpha: 0.28),
          palette.primary.withValues(alpha: 0.12),
          Colors.transparent,
        ],
        stops: const [0.0, 0.60, 1.0],
      ).createShader(Offset.zero & size);

      strokePaint1.shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomRight,
        colors: [
          palette.accent.withValues(alpha: 0.40),
          palette.accent.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    } else if (v == 1) {
      // S-curve sweeping from bottom-left up to top-right
      path1.moveTo(0, h * 0.85);
      path1.cubicTo(
        w * 0.35, h * 0.95,
        w * 0.50, h * 0.40,
        w, h * 0.35,
      );
      path1.lineTo(w, 0);
      path1.lineTo(0, 0);
      path1.close();

      wavePaint1.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.secondary.withValues(alpha: 0.25),
          palette.accent.withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

      strokePaint1.shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          palette.accent.withValues(alpha: 0.45),
          palette.accent.withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    } else if (v == 2) {
      // Gentle convex billow from bottom
      path1.moveTo(0, h * 0.55);
      path1.cubicTo(
        w * 0.30, h * 0.30,
        w * 0.70, h * 0.70,
        w, h * 0.45,
      );
      path1.lineTo(w, h);
      path1.lineTo(0, h);
      path1.close();

      wavePaint1.shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.secondary.withValues(alpha: 0.24),
          palette.primary.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

      strokePaint1.shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          palette.accent.withValues(alpha: 0.40),
          palette.accent.withValues(alpha: 0.05),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

    } else {
      // Smooth diagonal arc cutting across bottom-right
      path1.moveTo(w * 0.15, h);
      path1.cubicTo(
        w * 0.40, h * 0.50,
        w * 0.75, h * 0.60,
        w, h * 0.20,
      );
      path1.lineTo(w, h);
      path1.close();

      wavePaint1.shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          palette.secondary.withValues(alpha: 0.30),
          palette.accent.withValues(alpha: 0.12),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

      strokePaint1.shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          palette.accent.withValues(alpha: 0.45),
          palette.accent.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    }

    canvas.drawPath(path1, wavePaint1);
    canvas.drawPath(path1, strokePaint1);

    // Wave 2: Secondary subtle translucent wave ribbon for liquid layered depth
    final path2 = Path();
    final Paint wavePaint2 = Paint()..style = PaintingStyle.fill;
    final Paint strokePaint2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    if (v == 0 || v == 2) {
      path2.moveTo(0, h * 0.35);
      path2.cubicTo(
        w * 0.40, h * 0.15,
        w * 0.65, h * 0.55,
        w, h * 0.30,
      );
      path2.lineTo(w, 0);
      path2.lineTo(0, 0);
      path2.close();

      wavePaint2.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.accent.withValues(alpha: 0.12),
          palette.secondary.withValues(alpha: 0.04),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

      strokePaint2.shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          palette.accent.withValues(alpha: 0.28),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    } else {
      path2.moveTo(w * 0.40, h);
      path2.cubicTo(
        w * 0.60, h * 0.65,
        w * 0.85, h * 0.80,
        w, h * 0.60,
      );
      path2.lineTo(w, h);
      path2.close();

      wavePaint2.shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          palette.accent.withValues(alpha: 0.14),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);

      strokePaint2.shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          palette.accent.withValues(alpha: 0.30),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    }

    canvas.drawPath(path2, wavePaint2);
    canvas.drawPath(path2, strokePaint2);
  }

  @override
  bool shouldRepaint(covariant _FluidWavePainter oldDelegate) {
    return oldDelegate.palette != palette || oldDelegate.variant != variant;
  }
}
