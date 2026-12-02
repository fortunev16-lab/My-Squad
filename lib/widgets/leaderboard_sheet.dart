import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/sync_provider.dart';
import '../services/pulse_analytics_service.dart';
import 'champion_spotlight_dialog.dart';
import 'premium_gradient_card.dart';

class LeaderboardSheet extends StatefulWidget {
  const LeaderboardSheet({super.key});

  @override
  State<LeaderboardSheet> createState() => _LeaderboardSheetState();
}

class _LeaderboardSheetState extends State<LeaderboardSheet> with AutomaticKeepAliveClientMixin {
  String? _myDeviceId;
  String _selectedFilter = 'GLOBAL';
  late Stream<DatabaseEvent> _leaderboardStream;

  static Map<dynamic, dynamic>? _cachedMap;
  static bool _hasLoadedOnce = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initId();
    _loadFromPrefs();
    _leaderboardStream = PulseAnalyticsService().getLeaderboardStream();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? rawJson = prefs.getString('cached_leaderboard_json_v1');
      if (rawJson != null && rawJson.isNotEmpty && !_hasLoadedOnce) {
        final decoded = json.decode(rawJson);
        if (decoded is Map && mounted) {
          setState(() {
            _cachedMap = Map<dynamic, dynamic>.from(decoded);
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToPrefs(Map<dynamic, dynamic> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = json.encode(map);
      await prefs.setString('cached_leaderboard_json_v1', encoded);
    } catch (_) {}
  }

  Future<void> _initId() async {
    final id = await PulseAnalyticsService().getDeviceId();
    if (mounted) setState(() => _myDeviceId = id);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        _buildSpotlightHeader(),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Text('🔥', style: TextStyle(fontSize: 24)),
                      SizedBox(width: 8),
                      Text(
                        'Top Squad Streaks',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Members ranked by daily active streaks & live presence. ',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13),
                        ),
                      ),
                      const Text('⚡', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 16),

                  StreamBuilder<DatabaseEvent>(
                    stream: _leaderboardStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasData && snapshot.data?.snapshot.value != null) {
                        try {
                          final raw = snapshot.data!.snapshot.value;
                          if (raw is Map) {
                            _cachedMap = Map<dynamic, dynamic>.from(raw);
                            _hasLoadedOnce = true;
                            _saveToPrefs(_cachedMap!);
                          }
                        } catch (_) {}
                      }

                      final Map<dynamic, dynamic>? effectiveMap =
                          (snapshot.hasData && snapshot.data?.snapshot.value != null && snapshot.data!.snapshot.value is Map)
                              ? Map<dynamic, dynamic>.from(snapshot.data!.snapshot.value as Map)
                              : _cachedMap;

                      if (effectiveMap == null) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(40),
                              child: CircularProgressIndicator(color: Color(0xFF06B6D4)),
                            ),
                          );
                        }
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(40),
                            child: Text('No members yet. Be the first to join!', style: TextStyle(color: Colors.white70)),
                          ),
                        );
                      }

                      final map = effectiveMap;
                      final allEntries = map.entries.where((e) {
                        if (e.value is! Map) return false;
                        final u = Map<dynamic, dynamic>.from(e.value as Map);
                        return PulseAnalyticsService.extractNickname(u).isNotEmpty;
                      }).toList();

                      final Map<String, int> countryCounts = {};
                      for (var e in allEntries) {
                        final country = (e.value['country'] as String? ?? 'XX').toUpperCase().trim();
                        if (country.isNotEmpty) {
                          countryCounts[country] = (countryCounts[country] ?? 0) + 1;
                        }
                      }

                      var filteredItems = allEntries;
                      if (_selectedFilter == 'US' || _selectedFilter == 'USA') {
                        filteredItems = allEntries.where((e) {
                          final c = (e.value['country'] as String? ?? 'XX').toUpperCase().trim();
                          return c == 'US' || c == 'USA';
                        }).toList();
                      } else if (_selectedFilter != 'GLOBAL') {
                        filteredItems = allEntries.where((e) {
                          final c = (e.value['country'] as String? ?? 'XX').toUpperCase().trim();
                          return c == _selectedFilter;
                        }).toList();
                      }

                      filteredItems.sort((a, b) {
                        final aMap = Map<dynamic, dynamic>.from(a.value as Map);
                        final bMap = Map<dynamic, dynamic>.from(b.value as Map);
                        
                        final aStreak = (aMap['streak'] as num?)?.toInt() ?? 0;
                        final bStreak = (bMap['streak'] as num?)?.toInt() ?? 0;
                        if (bStreak != aStreak) return bStreak.compareTo(aStreak);

                        final aActive = aMap['active'] == true ? 1 : 0;
                        final bActive = bMap['active'] == true ? 1 : 0;
                        if (bActive != aActive) return bActive.compareTo(aActive);

                        return PulseAnalyticsService.extractNickname(aMap).compareTo(PulseAnalyticsService.extractNickname(bMap));
                      });

                      final syncProvider = context.watch<SyncProvider>();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFilterChips(countryCounts, allEntries.length, syncProvider),
                          const SizedBox(height: 18),

                          if (filteredItems.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  children: [
                                    const Icon(Icons.public_off_rounded, color: Colors.white24, size: 48),
                                    const SizedBox(height: 16),
                                    Text('No members in $_selectedFilter yet.', style: const TextStyle(color: Colors.white38)),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            if (filteredItems.length >= 3) ...[
                              _buildPodium(filteredItems),
                              const SizedBox(height: 18),

                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filteredItems.length - 3,
                                itemBuilder: (context, i) {
                                  final index = i + 3;
                                  final entry = filteredItems[index];
                                  final userId = entry.key;
                                  final user = entry.value;
                                  final isMe = userId == _myDeviceId;
                                  final countryCode = (user['country'] as String? ?? 'XX').toUpperCase();
                                  final tagline = user['tagline'] as String? ?? '';
                                  final isActive = user['active'] == true;
                                  final streak = (user['streak'] as num?)?.toInt() ?? 0;

                                  return _buildRankRow(
                                    rank: index + 1,
                                    user: user,
                                    userId: userId,
                                    isMe: isMe,
                                    countryCode: countryCode,
                                    tagline: tagline,
                                    isActive: isActive,
                                    streak: streak,
                                    index: index,
                                  );
                                },
                              ),
                            ] else ...[
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: filteredItems.length,
                                itemBuilder: (context, i) {
                                  final entry = filteredItems[i];
                                  final userId = entry.key;
                                  final user = entry.value;
                                  final isMe = userId == _myDeviceId;
                                  final countryCode = (user['country'] as String? ?? 'XX').toUpperCase();
                                  final tagline = user['tagline'] as String? ?? '';
                                  final isActive = user['active'] == true;
                                  final streak = (user['streak'] as num?)?.toInt() ?? 0;

                                  return _buildRankRow(
                                    rank: i + 1,
                                    user: user,
                                    userId: userId,
                                    isMe: isMe,
                                    countryCode: countryCode,
                                    tagline: tagline,
                                    isActive: isActive,
                                    streak: streak,
                                    index: i,
                                  );
                                },
                              ),
                            ],
                          ],
                          const SizedBox(height: 110),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPodium(List<dynamic> items) {
    final first = items[0];
    final second = items[1];
    final third = items[2];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: _buildPodiumColumn(
            rank: 2,
            entry: second,
            pillarHeight: 100,
            ringColor: const Color(0xFF168AD0),
            pillarGrad: const [Color(0xFF1454A0), Color(0xFF102B59), Color(0xFF0B1930)],
            numColor: const Color(0xFFE2E8F0),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildPodiumColumn(
            rank: 1,
            entry: first,
            pillarHeight: 145,
            ringColor: const Color(0xFFE99A25),
            pillarGrad: const [Color(0xFFA85B13), Color(0xFF382A19), Color(0xFF1D140C)],
            numColor: const Color(0xFFFDE047),
            hasCrown: true,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildPodiumColumn(
            rank: 3,
            entry: third,
            pillarHeight: 85,
            ringColor: const Color(0xFF22BDB5),
            pillarGrad: const [Color(0xFF087D83), Color(0xFF103B49), Color(0xFF0B222B)],
            numColor: const Color(0xFFFB923C),
          ),
        ),
      ],
    );
  }

  Widget _buildPodiumColumn({
    required int rank,
    required dynamic entry,
    required double pillarHeight,
    required Color ringColor,
    required List<Color> pillarGrad,
    required Color numColor,
    bool hasCrown = false,
  }) {
    final userMap = Map<dynamic, dynamic>.from(entry.value as Map);
    final userId = entry.key;
    final isMe = userId == _myDeviceId;
    final handle = PulseAnalyticsService.extractNickname(userMap);
    final tagline = userMap['tagline'] as String? ?? '';
    final isActive = userMap['active'] == true;
    final streak = (userMap['streak'] as num?)?.toInt() ?? 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasCrown)
          const Padding(
            padding: EdgeInsets.only(bottom: 2),
            child: Text('👑', style: TextStyle(fontSize: 22)),
          )
        else
          const SizedBox(height: 18),

        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: rank == 1 ? 64 : 54,
              height: rank == 1 ? 64 : 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1E293B),
                border: Border.all(color: ringColor, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: ringColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  handle.isNotEmpty ? handle[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: rank == 1 ? 24 : 20,
                  ),
                ),
              ),
            ),
            if (isActive)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF0F172A), width: 2),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),

        Text(
          handle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),

        Text(
          '${streak}d 🔥',
          style: const TextStyle(
            color: Color(0xFFFF9F43),
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),

        if (tagline.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
            child: Text(
              '"$tagline"',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 10,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        if (isMe)
          Container(
            margin: const EdgeInsets.only(top: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF06B6D4).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text('YOU', style: TextStyle(color: Color(0xFF06B6D4), fontSize: 9, fontWeight: FontWeight.w900)),
          ),
        const SizedBox(height: 6),

        Container(
          height: pillarHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: pillarGrad,
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            border: Border.all(color: ringColor.withValues(alpha: 0.4), width: 1),
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(
                color: numColor,
                fontSize: rank == 1 ? 40 : 32,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRankRow({
    required int rank,
    required dynamic user,
    required String userId,
    required bool isMe,
    required String countryCode,
    required String tagline,
    required bool isActive,
    required int streak,
    required int index,
  }) {
    final userMap = Map<dynamic, dynamic>.from(user as Map);
    final handle = PulseAnalyticsService.extractNickname(userMap);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: PremiumGradientCard(
        category: isMe ? PremiumCardCategory.spotlightTeal : PremiumCardCategory.gaming,
        waveVariant: index,
        borderRadius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        borderOpacity: isMe ? 0.6 : 0.22,
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: isMe ? const Color(0xFF06B6D4) : const Color(0xFF94A3B8),
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 10),

            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isMe ? const Color(0xFF06B6D4) : _avatarColor(handle, rank),
                border: isMe ? Border.all(color: Colors.white, width: 1.5) : null,
              ),
              child: Center(
                child: Text(
                  handle.isNotEmpty ? handle[0].toUpperCase() : '?',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17),
                ),
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          handle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (isMe)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF06B6D4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'YOU',
                            style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            countryCode,
                            style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 9, fontWeight: FontWeight.w800),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      if (tagline.isNotEmpty)
                        Flexible(
                          child: Text(
                            '"$tagline"',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.65),
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        )
                      else
                        Text(
                          'No slogan set',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 11, fontStyle: FontStyle.italic),
                        ),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF22C55E),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'Online',
                          style: TextStyle(color: Color(0xFF22C55E), fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            if (streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9F43).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFF9F43).withValues(alpha: 0.4)),
                ),
                child: Text(
                  '${streak}d 🔥',
                  style: const TextStyle(color: Color(0xFFFF9F43), fontSize: 12, fontWeight: FontWeight.w900),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _avatarColor(String handle, int rank) {
    final colors = [
      const Color(0xFFEC4899),
      const Color(0xFF8B5CF6),
      const Color(0xFF3B82F6),
      const Color(0xFF10B981),
      const Color(0xFFF97316),
      const Color(0xFF06B6D4),
    ];
    if (handle.isEmpty) return colors[0];
    return colors[handle.codeUnitAt(0) % colors.length];
  }

  Widget _buildSpotlightHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: PremiumGradientCard(
        category: PremiumCardCategory.art,
        waveVariant: 0,
        borderRadius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('🚀', style: TextStyle(fontSize: 18)),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'DAILY SPOTLIGHT',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (_) => const ChampionSpotlightDialog(initialRank: 1),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF06B6D4),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('BOOK SPOTLIGHT 🚀', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Feature your project, music, or game at the top of the app and Explore tab for 24 hours!",
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChips(Map<String, int> countryCounts, int totalFetchedUsers, SyncProvider syncProvider) {
    final bool isGlobal = _selectedFilter == 'GLOBAL';
    final bool isUsa = _selectedFilter == 'US' || _selectedFilter == 'USA';
    
    final int globalDisplayCount = syncProvider.memberCount > 0 ? syncProvider.memberCount : totalFetchedUsers;
    final int usaFetchedCount = countryCounts.entries
        .where((e) => e.key == 'US' || e.key == 'USA')
        .fold<int>(0, (sum, e) => sum + e.value);
    final int usaDisplayCount = syncProvider.usaMemberCount > 0 ? syncProvider.usaMemberCount : usaFetchedCount;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = 'GLOBAL');
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isGlobal ? const Color(0xFF06B6D4) : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isGlobal ? const Color(0xFF06B6D4) : Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🌍', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(
                    'Global ($globalDisplayCount)',
                    style: TextStyle(
                      color: isGlobal ? Colors.black : Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = 'US');
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isUsa ? const Color(0xFF06B6D4) : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isUsa ? const Color(0xFF06B6D4) : Colors.white.withValues(alpha: 0.1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🇺🇸', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(
                    'USA ($usaDisplayCount)',
                    style: TextStyle(
                      color: isUsa ? Colors.black : Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
