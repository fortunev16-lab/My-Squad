import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/pulse_analytics_service.dart';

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
  late Stream<DatabaseEvent> _wallpaperStream;
  static const String _defaultWallpaper = 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png';

  @override
  void initState() {
    super.initState();
    _wallpaperStream = PulseAnalyticsService().getFeaturedWallpaperStream();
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
    return StreamBuilder<DatabaseEvent>(
      stream: _wallpaperStream,
      builder: (context, snapshot) {
        String activeWallpaperUrl = _defaultWallpaper;
        if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
          try {
            final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
            final String? remoteUrl = data['imageUrl'] as String?;
            final bool isBlocked = data['blocked'] == true;
            if (!isBlocked && remoteUrl != null && remoteUrl.trim().isNotEmpty) {
              activeWallpaperUrl = remoteUrl.trim();
            }
          } catch (_) {}
        }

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

                    final double totalBackgroundShift = pageOffset * (screenWidth * 0.33);
                    final double oscillationShift = _oscillationAnimation.value * screenWidth;

                    return Stack(
                      children: [
                        // Background Image 1
                        Positioned(
                          left: -totalBackgroundShift + oscillationShift,
                          top: 0,
                          bottom: 0,
                          width: screenWidth * 2,
                          child: Image.network(
                            activeWallpaperUrl,
                            fit: BoxFit.cover,
                            alignment: Alignment.centerLeft,
                            errorBuilder: (context, error, stackTrace) => Image.network(
                              _defaultWallpaper,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerLeft,
                            ),
                          ),
                        ),
                        // Mirrored Background Image 2 (Safety Net)
                        Positioned(
                          left: screenWidth * 2 - totalBackgroundShift + oscillationShift,
                          top: 0,
                          bottom: 0,
                          width: screenWidth * 2,
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(3.14159),
                            child: Image.network(
                              activeWallpaperUrl,
                              fit: BoxFit.cover,
                              alignment: Alignment.centerLeft,
                              errorBuilder: (context, error, stackTrace) => Image.network(
                                _defaultWallpaper,
                                fit: BoxFit.cover,
                                alignment: Alignment.centerLeft,
                              ),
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
      },
    );
  }
}
