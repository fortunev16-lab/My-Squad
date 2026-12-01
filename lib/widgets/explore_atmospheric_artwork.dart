import 'package:flutter/material.dart';

/// Targeted background artwork integration for the Explore (Discovery Hub) tab.
///
/// Integrates `assets/images/color.png` strictly into the intended Spotlight &
/// Promo section area while preserving the cropped composition, maintaining aspect ratio,
/// and ensuring soft, natural gradient transitions into the midnight navy background.
class ExploreAtmosphericArtwork extends StatelessWidget {
  /// Height of the targeted background artwork area.
  final double height;

  /// Opacity of the artwork to ensure high contrast for foreground interactive cards.
  final double opacity;

  const ExploreAtmosphericArtwork({
    super.key,
    this.height = 780,
    this.opacity = 0.32,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Layer 1: Clipped, aspect-ratio preserved artwork image asset
            Opacity(
              opacity: opacity,
              child: Image.asset(
                'assets/images/color.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (context, error, stackTrace) {
                  // Graceful fallback if asset loading is interrupted
                  return const SizedBox.shrink();
                },
              ),
            ),

            // Layer 2: Top transition gradient to blend seamlessly into Discovery Hub
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 140,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF070C1B), // Midnight background
                      const Color(0xFF070C1B).withValues(alpha: 0.85),
                      const Color(0xFF070C1B).withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 3: Bottom transition gradient to blend seamlessly into footer
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 160,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF070C1B).withValues(alpha: 0.0),
                      const Color(0xFF070C1B).withValues(alpha: 0.85),
                      const Color(0xFF070C1B),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 4: Side vignettes for natural edges
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF070C1B).withValues(alpha: 0.45),
                      Colors.transparent,
                      Colors.transparent,
                      const Color(0xFF070C1B).withValues(alpha: 0.45),
                    ],
                    stops: const [0.0, 0.08, 0.92, 1.0],
                  ),
                ),
              ),
            ),

            // Layer 5: Ambient radial teal glow echoing My Squad Global brand
            Positioned(
              top: 40,
              right: -30,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      const Color(0xFF06B6D4).withValues(alpha: 0.12),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
