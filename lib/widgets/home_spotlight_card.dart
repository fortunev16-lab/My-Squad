import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/pulse_analytics_service.dart';
import 'champion_spotlight_dialog.dart';
import 'glass_mosaic_texture.dart';

enum _ProjectLinkType { music, app, social, web }

_ProjectLinkType _parseLinkType(String? raw) {
  switch ((raw ?? '').toLowerCase()) {
    case 'music':
    case 'spotify':
      return _ProjectLinkType.music;
    case 'app':
    case 'play':
    case 'playstore':
      return _ProjectLinkType.app;
    case 'social':
    case 'instagram':
    case 'ig':
      return _ProjectLinkType.social;
    default:
      return _ProjectLinkType.web;
  }
}

class _RankPalette {
  final Color gradientStart;
  final Color gradientEnd;
  final Color borderColor;
  final Color rankTextColor;
  final Color glowColor;
  final GlassMosaicTheme mosaicTheme;

  const _RankPalette({
    required this.gradientStart,
    required this.gradientEnd,
    required this.borderColor,
    required this.rankTextColor,
    required this.glowColor,
    required this.mosaicTheme,
  });
}

const _RankPalette _palette1 = _RankPalette(
  gradientStart: Color(0xFF4A3A0C),
  gradientEnd: Color(0xFF14181C),
  borderColor: Color(0xFFD97706),
  rankTextColor: Color(0xFFFBBF24),
  glowColor: Color(0xFFF59E0B),
  mosaicTheme: GlassMosaicTheme.goldAmber,
);

const _RankPalette _palette2 = _RankPalette(
  gradientStart: Color(0xFF2B3947),
  gradientEnd: Color(0xFF101A28),
  borderColor: Color(0xFF94A3B8),
  rankTextColor: Color(0xFFCBD5E1),
  glowColor: Color(0xFF64748B),
  mosaicTheme: GlassMosaicTheme.deepBlue,
);

const _RankPalette _palette3 = _RankPalette(
  gradientStart: Color(0xFF4A2A1A),
  gradientEnd: Color(0xFF161A24),
  borderColor: Color(0xFFF97316),
  rankTextColor: Color(0xFFFB923C),
  glowColor: Color(0xFFEA580C),
  mosaicTheme: GlassMosaicTheme.goldAmber,
);

_RankPalette _paletteFor(int rank) {
  if (rank == 1) return _palette1;
  if (rank == 2) return _palette2;
  return _palette3;
}

class HomeSpotlightCard extends StatefulWidget {
  const HomeSpotlightCard({super.key});

  @override
  State<HomeSpotlightCard> createState() => _HomeSpotlightCardState();
}

class _HomeSpotlightCardState extends State<HomeSpotlightCard> with AutomaticKeepAliveClientMixin {
  late Stream<DatabaseEvent> _spotlightStream;
  late final PageController _pageController;
  int _currentPage = 0;

  static Map<int, Map<String, dynamic>>? _cachedSpotlights;
  static bool _hasLoadedOnce = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.86);
    _spotlightStream = PulseAnalyticsService().getTop3SpotlightsStream();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _getCountryFlag(String code) {
    final clean = code.toUpperCase().trim();
    if (clean.length != 2 || clean == 'XX') return '🌍';
    final int firstLetter = clean.codeUnitAt(0) - 0x41 + 0x1F1E6;
    final int secondLetter = clean.codeUnitAt(1) - 0x41 + 0x1F1E6;
    return String.fromCharCode(firstLetter) + String.fromCharCode(secondLetter);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<DatabaseEvent>(
      stream: _spotlightStream,
      builder: (context, snapshot) {
        final Map<int, Map<String, dynamic>> rankSpotlights = {};
        final int now = DateTime.now().millisecondsSinceEpoch;

        if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
          try {
            final raw = snapshot.data!.snapshot.value;
            if (raw is Map) {
              final rootMap = Map<String, dynamic>.from(raw);

              for (int r = 1; r <= 3; r++) {
                final key = 'rank_$r';
                if (rootMap.containsKey(key) && rootMap[key] is Map) {
                  final item = Map<String, dynamic>.from(rootMap[key] as Map);
                  if (PulseAnalyticsService.isSpotlightActive(item, nowMs: now)) {
                    rankSpotlights[r] = item;
                  }
                }
              }
            }
          } catch (_) {}

          _cachedSpotlights = Map.from(rankSpotlights);
          _hasLoadedOnce = true;
        }

        final bool isWaitingWithoutCache = !snapshot.hasData && !_hasLoadedOnce;
        final Map<int, Map<String, dynamic>> effectiveSpotlights =
            snapshot.hasData ? rankSpotlights : (_cachedSpotlights ?? {});

        return Column(
          children: [
            SizedBox(
              height: 320,
              child: PageView.builder(
                controller: _pageController,
                itemCount: 3,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final int rank = index + 1;

                  if (isWaitingWithoutCache) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: _buildLoadingSkeletonCard(rank),
                    );
                  }

                  final data = effectiveSpotlights[rank];

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: data != null
                        ? ChampionSpotlightCard(
                            rank: rank,
                            data: data,
                            countryFlagBuilder: _getCountryFlag,
                          )
                        : _buildEmptyBookingCard(rank),
                  );
                },
              ),
            ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (index) {
                final isActive = _currentPage == index;
                final palette = _paletteFor(index + 1);
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOut,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isActive ? 24 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isActive ? palette.rankTextColor : Colors.white.withValues(alpha: 0.30),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLoadingSkeletonCard(int rank) {
    final palette = _paletteFor(rank);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.gradientStart, palette.gradientEnd],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: palette.borderColor.withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.glowColor.withValues(alpha: 0.1),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassMosaicOverlay(
                variant: rank,
                theme: palette.mosaicTheme,
                primaryTint: palette.rankTextColor,
                opacityMultiplier: 0.6,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(palette.rankTextColor),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "SYNCING SPOTLIGHT #$rank...",
                    style: TextStyle(
                      color: palette.rankTextColor.withValues(alpha: 0.8),
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Connecting to My Squad Network...",
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyBookingCard(int rank) {
    final palette = _paletteFor(rank);
    final String priceLabel = rank == 1 ? '\$5 USD' : '\$2.5 USD';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.gradientStart, palette.gradientEnd],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: palette.borderColor.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.glowColor.withValues(alpha: 0.15),
            blurRadius: 16,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassMosaicOverlay(
                variant: rank,
                theme: palette.mosaicTheme,
                primaryTint: palette.rankTextColor,
                opacityMultiplier: 0.8,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.rankTextColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add_a_photo_rounded, color: palette.rankTextColor, size: 32),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "SPOTLIGHT #$rank OPEN",
                    style: TextStyle(
                      color: palette.rankTextColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Feature your song, game, or project globally for 24h!",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) => ChampionSpotlightDialog(initialRank: rank),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.rankTextColor,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(double.infinity, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      "BOOK SPOTLIGHT #$rank ($priceLabel) 🚀",
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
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

class ChampionSpotlightCard extends StatelessWidget {
  final int rank;
  final Map<String, dynamic>? data;
  final String Function(String) countryFlagBuilder;

  const ChampionSpotlightCard({
    super.key,
    required this.rank,
    required this.data,
    required this.countryFlagBuilder,
  });

  String get _badgeTitle {
    if (rank == 1) return 'SPOTLIGHT #1 CHAMPION 👑';
    if (rank == 2) return 'SPOTLIGHT #2 FEATURE';
    return 'SPOTLIGHT #3 FEATURE';
  }

  IconData get _rankIcon {
    if (rank == 1) return Icons.workspace_premium_rounded;
    if (rank == 2) return Icons.military_tech_rounded;
    return Icons.stars_rounded;
  }

  double get _imageRotation {
    if (rank == 2) return 0.05;
    return -0.07;
  }

  Future<void> _launch(String url) async {
    try {
      final uri = Uri.tryParse(url);
      if (uri == null) return;
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _buildProjectImage(String? imageUrl, Color tint) {
    Widget inner;
    if (imageUrl != null && imageUrl.startsWith('data:image')) {
      try {
        final bytes = base64Decode(imageUrl.split(',').last);
        inner = Image.memory(bytes, fit: BoxFit.cover, width: 96, height: 96);
      } catch (_) {
        inner = _imagePlaceholder(tint);
      }
    } else if (imageUrl != null && imageUrl.startsWith('http')) {
      inner = Image.network(
        imageUrl,
        fit: BoxFit.cover,
        width: 96,
        height: 96,
        errorBuilder: (_, __, ___) => _imagePlaceholder(tint),
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return _imagePlaceholder(tint);
        },
      );
    } else {
      inner = _imagePlaceholder(tint);
    }

    return Transform.rotate(
      angle: _imageRotation,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.20),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: inner,
        ),
      ),
    );
  }

  Widget _imagePlaceholder(Color tint) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Icon(Icons.image_rounded, color: tint.withValues(alpha: 0.5), size: 32),
      ),
    );
  }

  Widget _buildCTAButton(_ProjectLinkType type, String? linkUrl, Color rankColor) {
    final bool enabled = linkUrl != null && linkUrl.isNotEmpty;
    final String safeUrl = linkUrl ?? '';

    Widget buttonContent;
    switch (type) {
      case _ProjectLinkType.music:
        buttonContent = _ctaRow(label: 'Listen on Spotify', icon: Icons.music_note_rounded);
        break;
      case _ProjectLinkType.app:
        buttonContent = _ctaRow(label: 'Try on Google Play', icon: Icons.play_arrow_rounded);
        break;
      case _ProjectLinkType.social:
        buttonContent = _ctaRow(label: 'Follow on Social', icon: Icons.camera_alt_rounded);
        break;
      case _ProjectLinkType.web:
        buttonContent = _ctaRow(label: 'Open Project', icon: Icons.language_rounded);
        break;
    }

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: const Color(0xFF06B6D4),
        borderRadius: BorderRadius.circular(48),
        child: InkWell(
          borderRadius: BorderRadius.circular(48),
          onTap: enabled ? () => _launch(safeUrl) : null,
          child: SizedBox(
            width: double.infinity,
            height: 44,
            child: Center(
              child: DefaultTextStyle(
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.4,
                ),
                child: buttonContent,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ctaRow({required String label, required IconData icon}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: Colors.black),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.open_in_new_rounded, size: 12, color: Colors.black.withValues(alpha: 0.7)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(rank);

    final String extractedName = PulseAnalyticsService.extractNickname(data);
    final String winnerHandle = extractedName.isNotEmpty ? extractedName : (data?['winnerHandle'] as String? ?? 'Squad Member');
    final String country = (data?['country'] as String? ?? 'XX').toUpperCase();
    final String shoutout = data?['shoutout'] as String? ?? '';

    final String? projectImageUrl = data?['projectImageUrl'] as String? ?? data?['imageUrl'] as String?;
    final String? projectLinkUrl = data?['projectLinkUrl'] as String? ?? data?['externalLink'] as String?;
    final String? projectLinkTypeRaw = data?['projectLinkType'] as String?;
    final String? projectTitle = data?['projectTitle'] as String?;
    final String? projectCategory = data?['projectCategory'] as String?;

    final _ProjectLinkType linkType = _parseLinkType(projectLinkTypeRaw);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.gradientStart, palette.gradientEnd],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: palette.borderColor.withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.glowColor.withValues(alpha: 0.22),
            blurRadius: 18,
            spreadRadius: -2,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassMosaicOverlay(
                variant: rank,
                theme: palette.mosaicTheme,
                primaryTint: palette.rankTextColor,
                opacityMultiplier: 0.9,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_rankIcon, color: palette.rankTextColor, size: 16),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                _badgeTitle,
                                style: TextStyle(
                                  color: palette.rankTextColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${countryFlagBuilder(country)} $country',
                          style: TextStyle(
                            color: palette.rankTextColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProjectImage(projectImageUrl, palette.rankTextColor),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (projectCategory != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: palette.rankTextColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  projectCategory,
                                  style: TextStyle(
                                    color: palette.rankTextColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              projectTitle ?? '@$winnerHandle',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '@$winnerHandle',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.60),
                                fontSize: 11,
                              ),
                            ),
                            if (shoutout.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                shoutout,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.50),
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),
                  _buildCTAButton(linkType, projectLinkUrl, palette.rankTextColor),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
