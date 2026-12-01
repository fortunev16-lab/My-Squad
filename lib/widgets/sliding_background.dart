import 'dart:math' as math;
import 'package:flutter/material.dart';

class SlidingBackground extends StatefulWidget {
  final Widget child;
  final PageController? pageController;

  const SlidingBackground({
    super.key,
    required this.child,
    this.pageController,
  });

  @override
  State<SlidingBackground> createState() => _SlidingBackgroundState();
}

class _SlidingBackgroundState extends State<SlidingBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  double _pageOffset = 0.0;

  static const String _bgImageUrl =
      'https://res.cloudinary.com/dmqceqtbw/image/upload/v1794493400/back_phsuqp.png';

  @override
  void initState() {
    super.initState();
    // Continuous soft ambient pan loop (20 seconds per cycle, reversing smoothly)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat(reverse: true);

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutSine,
    );

    widget.pageController?.addListener(_onPageScroll);
  }

  void _onPageScroll() {
    if (widget.pageController != null && widget.pageController!.hasClients) {
      final page = widget.pageController!.page ?? 0.0;
      if (mounted && (page - _pageOffset).abs() > 0.005) {
        setState(() {
          _pageOffset = page;
        });
      }
    }
  }

  @override
  void didUpdateWidget(SlidingBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageController != widget.pageController) {
      oldWidget.pageController?.removeListener(_onPageScroll);
      widget.pageController?.addListener(_onPageScroll);
    }
  }

  @override
  void dispose() {
    widget.pageController?.removeListener(_onPageScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final screenWidth = MediaQuery.of(context).size.width;
        final screenHeight = MediaQuery.of(context).size.height;

        // Image extra width for smooth panning without cropping edges
        final extraWidth = screenWidth * 0.45;
        final totalWidth = screenWidth + extraWidth;

        // 1. Continuous idle ambient pan left & right (smooth sine movement)
        final ambientPan = (math.sin(_animation.value * math.pi * 2) * 0.5 + 0.5) * (extraWidth * 0.35);

        // 2. Synchronized page swipe movement (swipe between tabs shifts background)
        final swipeShift = (_pageOffset * (extraWidth * 0.20));

        // Calculate total horizontal offset and clamp safely
        double totalXShift = -(ambientPan + swipeShift);
        if (totalXShift < -extraWidth) totalXShift = -extraWidth;
        if (totalXShift > 0) totalXShift = 0;

        return Stack(
          children: [
            // Base background container color while image loads
            Container(color: const Color(0xFF070C1B)),

            // Panning Background Image
            Positioned(
              left: totalXShift,
              top: 0,
              bottom: 0,
              width: totalWidth,
              child: Image.network(
                _bgImageUrl,
                fit: BoxFit.cover,
                height: screenHeight,
                alignment: Alignment.centerLeft,
                errorBuilder: (context, error, stackTrace) => Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF070C1B), Color(0xFF0F1A36), Color(0xFF0A0F22)],
                    ),
                  ),
                ),
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return AnimatedOpacity(
                    opacity: 0.4,
                    duration: const Duration(milliseconds: 300),
                    child: child,
                  );
                },
              ),
            ),

            // Dark Vignette & Atmospheric Overlay for high UI readability
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF070C1B).withValues(alpha: 0.60),
                      const Color(0xFF0B142B).withValues(alpha: 0.40),
                      const Color(0xFF070C1B).withValues(alpha: 0.70),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),

            // Subtle Neon Glow Overlay for Atmospheric Depth
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.3 * math.sin(_animation.value * math.pi), -0.2),
                      radius: 1.2,
                      colors: [
                        const Color(0xFF06B6D4).withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Main Screen Content
            if (child != null) child,
          ],
        );
      },
    );
  }
}
