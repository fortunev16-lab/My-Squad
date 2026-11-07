import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/pulse_analytics_service.dart';
import '../main.dart';

class HomeSpotlightCard extends StatefulWidget {
  const HomeSpotlightCard({super.key});

  @override
  State<HomeSpotlightCard> createState() => _HomeSpotlightCardState();
}

class _HomeSpotlightCardState extends State<HomeSpotlightCard> {
  late Stream<DatabaseEvent> _spotlightStream;

  @override
  void initState() {
    super.initState();
    _spotlightStream = PulseAnalyticsService().getFeaturedWallpaperStream();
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
    return StreamBuilder<DatabaseEvent>(
      stream: _spotlightStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
          return const SizedBox.shrink();
        }

        try {
          final data = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          if (data['blocked'] == true) return const SizedBox.shrink();

          final String winnerHandle = data['winnerHandle'] as String? ?? 'Squad Member';
          final String country = (data['country'] as String? ?? 'XX').toUpperCase();
          final String shoutout = data['shoutout'] as String? ?? 'Daily Champion Spotlight';
          final String link = data['externalLink'] as String? ?? '';

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.amber.shade900.withValues(alpha: 0.35),
                  Colors.black.withValues(alpha: 0.4),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.35), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.15),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      "DAILY CHAMPION SPOTLIGHT",
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_getCountryFlag(country)} $country',
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  "@$winnerHandle",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  shoutout,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                if (link.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => launchSquadURL(link),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.open_in_new_rounded, color: Colors.cyanAccent, size: 14),
                          SizedBox(width: 6),
                          Text(
                            "VISIT FEATURED SPOTLIGHT 🚀",
                            style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        } catch (_) {
          return const SizedBox.shrink();
        }
      },
    );
  }
}
