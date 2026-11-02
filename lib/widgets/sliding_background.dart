import 'package:flutter/material.dart';

class SlidingBackground extends StatefulWidget {
  final Widget child;
  final PageController? pageController;
  const SlidingBackground({super.key, required this.child, this.pageController});

  @override
  State<SlidingBackground> createState() => _SlidingBackgroundState();
}

class _SlidingBackgroundState extends State<SlidingBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _oscillationController;
  late Animation<double> _oscillationAnimation;

  @override
  void initState() {
    super.initState();
    _oscillationController = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    )..repeat(reverse: true);

    _oscillationAnimation = Tween<double>(begin: -0.05, end: 0.05).animate(
      CurvedAnimation(parent: _oscillationController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _oscillationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base layer: The Mirror & Slide Engine
        AnimatedBuilder(
          animation: _oscillationAnimation,
          builder: (context, child) {
            return ListenableBuilder(
              listenable: widget.pageController ?? AnimationController(vsync: this),
              builder: (context, _) {
                final double screenWidth = MediaQuery.of(context).size.width;
                double pageOffset = 0.0;
                if (widget.pageController != null && widget.pageController!.hasClients) {
                  try {
                    pageOffset = widget.pageController!.page ?? widget.pageController!.initialPage.toDouble();
                  } catch (_) {
                    pageOffset = widget.pageController!.initialPage.toDouble();
                  }
                }
                
                // PARTNER'S STRATEGY: 
                // Instead of scaling the image and moving it (which creates gaps),
                // we treat the background as a long "film strip" that is exactly wide enough
                // to cover all tabs. We use a mirror-wrap effect.
                
                // We use a base shift to ensure the focal point of the image is nice on the Hub.
                // The shift is precisely calculated: 
                // Every 1 page swipe moves the background by 33% of the screen width.
                // Across 4 tabs (3 swipes), we move 100% of the width.
                final double totalBackgroundShift = pageOffset * (screenWidth * 0.33);
                final double oscillationShift = _oscillationAnimation.value * screenWidth;

                return Stack(
                  children: [
                    // Background Image 1
                    Positioned(
                      left: -totalBackgroundShift + oscillationShift,
                      top: 0,
                      bottom: 0,
                      width: screenWidth * 2, // Double width to ensure it overlaps
                      child: Image.network(
                        'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                    // Mirrored Background Image 2 (The "Safety Net")
                    // This kicks in to cover the right side as the first image slides left.
                    Positioned(
                      left: screenWidth * 2 - totalBackgroundShift + oscillationShift,
                      top: 0,
                      bottom: 0,
                      width: screenWidth * 2,
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.rotationY(3.14159), // Mirror it for seamless tiling
                        child: Image.network(
                          'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.centerLeft,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
        
        // Premium Frost Overlay
        // Darkened slightly more for the ME tab visibility
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF020617).withValues(alpha: 0.8),
                const Color(0xFF020617).withValues(alpha: 0.6),
                const Color(0xFF020617).withValues(alpha: 0.85),
              ],
            ),
          ),
        ),

        widget.child,
      ],
    );
  }
}
