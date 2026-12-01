import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sync_provider.dart';
import '../main.dart' show shareSquadApp;
import 'glass_mosaic_texture.dart';

class SquadPointsCard extends StatelessWidget {
  const SquadPointsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SyncProvider>();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF5EEAD4),
            Color(0xFF2DD4BF),
            Color(0xFF0F9D8F),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F9D8F).withValues(alpha: 0.38),
            blurRadius: 24,
            spreadRadius: -2,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            const Positioned.fill(
              child: GlassMosaicOverlay(
                variant: 0,
                theme: GlassMosaicTheme.cyanTeal,
                opacityMultiplier: 0.90,
              ),
            ),
            const Positioned(
              right: 16,
              bottom: 0,
              child: SquadMascotsWidget(),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SQUAD COMMUNITY PULSE',
                        style: TextStyle(
                          color: const Color(0xFF06302E).withValues(alpha: 0.80),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2.2,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => shareSquadApp(provider),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.30),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.40),
                              width: 1.2,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.share_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            '${provider.streak}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 80,
                              fontWeight: FontWeight.w900,
                              height: 0.9,
                              shadows: [
                                Shadow(
                                  color: Color(0xFF06302E),
                                  blurRadius: 12,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          "DAYS 🔥",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.40),
                              width: 0.9,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                provider.isActive ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                                color: Colors.white,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                provider.isActive ? "Connected" : "Offline",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.only(right: 116),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF06302E).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.groups_rounded,
                            color: Color(0xFF5CE1C6),
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              "${provider.memberCount} Squad Members Online",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SquadMascotsWidget extends StatelessWidget {
  const SquadMascotsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 56,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: _buildMascot(
              size: 40,
              color: const Color(0xFFFF6B81),
              eyeHeight: 10,
              eyeWidth: 3.5,
              eyeSpacing: 5,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: _buildMascot(
              size: 40,
              color: const Color(0xFFFFD166),
              eyeHeight: 10,
              eyeWidth: 3.5,
              eyeSpacing: 5,
            ),
          ),
          Positioned(
            left: 22,
            bottom: 0,
            child: _buildMascot(
              size: 56,
              color: const Color(0xFFD8F3EE),
              eyeHeight: 14,
              eyeWidth: 4.5,
              eyeSpacing: 7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMascot({
    required double size,
    required Color color,
    required double eyeHeight,
    required double eyeWidth,
    required double eyeSpacing,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildCapsuleEye(width: eyeWidth, height: eyeHeight),
            SizedBox(width: eyeSpacing),
            _buildCapsuleEye(width: eyeWidth, height: eyeHeight),
          ],
        ),
      ),
    );
  }

  Widget _buildCapsuleEye({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(width / 2),
      ),
    );
  }
}
