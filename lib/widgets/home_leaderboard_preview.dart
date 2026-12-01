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
              "Squad Members",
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
              return const SizedBox(height: 80);
            }

            final map = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            final items = map.entries.where((e) {
              if (e.value is! Map) return false;
              final u = Map<dynamic, dynamic>.from(e.value as Map);
              return PulseAnalyticsService.extractNickname(u).isNotEmpty;
            }).toList()
              ..sort((a, b) {
                final aMap = Map<dynamic, dynamic>.from(a.value as Map);
                final bMap = Map<dynamic, dynamic>.from(b.value as Map);
                final aActive = aMap['active'] == true ? 1 : 0;
                final bActive = bMap['active'] == true ? 1 : 0;
                if (bActive != aActive) return bActive.compareTo(aActive);
                return PulseAnalyticsService.extractNickname(aMap).compareTo(PulseAnalyticsService.extractNickname(bMap));
              });
            
            final topThree = items.take(3).toList();

            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: topThree.map((item) => _buildMemberAvatar(item)).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMemberAvatar(MapEntry entry) {
    final user = Map<dynamic, dynamic>.from(entry.value as Map);
    final handle = PulseAnalyticsService.extractNickname(user);
    final isActive = user['active'] == true;

    return Column(
      children: [
        Stack(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: const Color(0xFF06B6D4),
              child: Text(
                handle.isNotEmpty ? handle[0].toUpperCase() : "?",
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
            if (isActive)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          handle,
          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
