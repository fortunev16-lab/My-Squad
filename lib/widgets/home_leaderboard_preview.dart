import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/pulse_analytics_service.dart';

class HomeLeaderboardPreview extends StatelessWidget {
  final VoidCallback? onSeeAll;
  const HomeLeaderboardPreview({super.key, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Top Performers",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (onSeeAll != null)
              TextButton(
                onPressed: onSeeAll,
                child: const Text(
                  "See All",
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        StreamBuilder<DatabaseEvent>(
          stream: PulseAnalyticsService().getLeaderboardStream(),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
              return const SizedBox(height: 100);
            }

            final map = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            final items = map.entries.where((e) => e.value['handle'] != null).toList()
              ..sort((a, b) {
                final aPts = a.value['points'] as int? ?? 0;
                final bPts = b.value['points'] as int? ?? 0;
                return bPts.compareTo(aPts);
              });
            
            final topThree = items.take(3).toList();

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (topThree.length > 1) _buildPodiumItem(topThree[1], 2, 70),
                if (topThree.isNotEmpty) _buildPodiumItem(topThree[0], 1, 90),
                if (topThree.length > 2) _buildPodiumItem(topThree[2], 3, 60),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPodiumItem(MapEntry entry, int rank, double height) {
    final user = entry.value as Map;
    return Column(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: Colors.white.withValues(alpha: 0.1),
          child: Text(
            (user['handle'] as String?)?[0].toUpperCase() ?? "?",
            style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 80,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.cyanAccent.withValues(alpha: rank == 1 ? 0.4 : 0.2),
                Colors.transparent,
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "#$rank",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18),
              ),
              Text(
                "${user['points']} pts",
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
