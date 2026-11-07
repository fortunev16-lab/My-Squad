import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/pulse_analytics_service.dart';
import '../config/theme.dart';
import 'champion_spotlight_dialog.dart';

class LeaderboardSheet extends StatefulWidget {
  const LeaderboardSheet({super.key});

  @override
  State<LeaderboardSheet> createState() => _LeaderboardSheetState();
}

class _LeaderboardSheetState extends State<LeaderboardSheet> {
  final TextEditingController _discordController = TextEditingController();
  bool _isSubmitting = false;
  String? _myDeviceId;
  String _selectedFilter = 'GLOBAL';
  late Stream<DatabaseEvent> _leaderboardStream;
  late Stream<int> _timerStream;

  @override
  void initState() {
    super.initState();
    _initId();
    _leaderboardStream = PulseAnalyticsService().getLeaderboardStream();
    _timerStream = Stream.periodic(const Duration(seconds: 1), (i) => i);
  }

  Future<void> _initId() async {
    final id = await PulseAnalyticsService().getDeviceId();
    if (mounted) setState(() => _myDeviceId = id);
  }

  String _getCountryFlag(String code) {
    final clean = code.toUpperCase().trim();
    if (clean.length != 2 || clean == 'XX') return '🌍';
    final int firstLetter = clean.codeUnitAt(0) - 0x41 + 0x1F1E6;
    final int secondLetter = clean.codeUnitAt(1) - 0x41 + 0x1F1E6;
    return String.fromCharCode(firstLetter) + String.fromCharCode(secondLetter);
  }

  String _getCountryName(String code) {
    final clean = code.toUpperCase().trim();
    const map = {
      'US': 'United States',
      'CA': 'Canada',
      'AU': 'Australia',
      'KE': 'Kenya',
      'UG': 'Uganda',
      'TZ': 'Tanzania',
      'NG': 'Nigeria',
      'GH': 'Ghana',
      'GB': 'United Kingdom',
      'DE': 'Germany',
      'FR': 'France',
      'IN': 'India',
      'BR': 'Brazil',
      'ZA': 'South Africa',
      'XX': 'Other Regions',
    };
    return map[clean] ?? clean;
  }

  void _showCountrySelector(BuildContext context, Map<String, int> countryCounts, int totalUsers) {
    final sortedCountries = countryCounts.keys.toList()
      ..sort((a, b) => countryCounts[b]!.compareTo(countryCounts[a]!));

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.98),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (bottomSheetContext) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "FILTER BY COUNTRY",
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1),
            ),
            const SizedBox(height: 4),
            Text(
              "Showing countries with active squad members (${countryCounts.length} regions)",
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  // GLOBAL Option
                  ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    tileColor: _selectedFilter == 'GLOBAL' ? Colors.cyanAccent.withValues(alpha: 0.15) : Colors.transparent,
                    leading: const Text('🌍', style: TextStyle(fontSize: 22)),
                    title: const Text('GLOBAL (All Members)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    trailing: Text('$totalUsers members', style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                    onTap: () {
                      setState(() => _selectedFilter = 'GLOBAL');
                      Navigator.pop(bottomSheetContext);
                    },
                  ),
                  const Divider(color: Colors.white10),
                  ...sortedCountries.map((code) {
                    final isSelected = _selectedFilter == code;
                    final count = countryCounts[code]!;
                    final flag = _getCountryFlag(code);
                    final name = _getCountryName(code);

                    return ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      tileColor: isSelected ? Colors.cyanAccent.withValues(alpha: 0.15) : Colors.transparent,
                      leading: Text(flag, style: const TextStyle(fontSize: 22)),
                      title: Text('$name ($code)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      trailing: Text('$count ${count == 1 ? "member" : "members"}', style: TextStyle(color: isSelected ? Colors.cyanAccent : Colors.white54, fontWeight: FontWeight.bold, fontSize: 12)),
                      onTap: () {
                        setState(() => _selectedFilter = code);
                        Navigator.pop(bottomSheetContext);
                      },
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cycle = PulseAnalyticsService().getCycleInfo();
    final viewInsets = MediaQuery.of(context).viewInsets;
    
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
                const SizedBox(height: 12),
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(2))),
                _buildTimerHeader(cycle),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  child: Row(
                    children: [
                      const Icon(Icons.emoji_events_rounded, color: Colors.cyanAccent, size: 28),
                      const SizedBox(width: 12),
                      Text(
                        cycle['isClaimWindow'] ? 'Jackpot Winner Window' : 'Squad Leaderboard',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -0.5)
                      ),
                    ],
                  ),
                ),
                if (cycle['isClaimWindow']) 
                  _buildWinnerNotice()
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                    child: Text('Jackpot active. Every point counts! 🚀', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ),
                
                Expanded(
                  child: StreamBuilder<DatabaseEvent>(
                    stream: _leaderboardStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: Colors.white));
                      }
                      
                      if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                        return const Center(child: Text('No data yet. Be the first!', style: TextStyle(color: Colors.white70)));
                      }

                      final map = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                      final allEntries = map.entries.where((e) => e.value['handle'] != null).toList();

                      // Collect dynamic country statistics from live Firebase data
                      final Map<String, int> countryCounts = {};
                      for (var e in allEntries) {
                        final country = (e.value['country'] as String? ?? 'XX').toUpperCase().trim();
                        if (country.isNotEmpty) {
                          countryCounts[country] = (countryCounts[country] ?? 0) + 1;
                        }
                      }

                      // Apply Filter
                      var filteredItems = allEntries;
                      if (_selectedFilter != 'GLOBAL') {
                        filteredItems = allEntries.where((e) {
                          final c = (e.value['country'] as String? ?? 'XX').toUpperCase().trim();
                          return c == _selectedFilter;
                        }).toList();
                      }

                      // Sort by Points
                      filteredItems.sort((a, b) {
                         final aPts = a.value['points'] as int? ?? 0;
                         final bPts = b.value['points'] as int? ?? 0;
                         return bPts.compareTo(aPts);
                      });

                      return Column(
                        children: [
                          const SizedBox(height: 12),
                          // Dynamic Country Filter Button
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: GestureDetector(
                              onTap: () => _showCountrySelector(context, countryCounts, allEntries.length),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _selectedFilter == 'GLOBAL' ? '🌍' : _getCountryFlag(_selectedFilter),
                                          style: const TextStyle(fontSize: 18),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          _selectedFilter == 'GLOBAL'
                                              ? 'GLOBAL (All ${allEntries.length} Members)'
                                              : '${_getCountryName(_selectedFilter)} (${filteredItems.length} Members)',
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.cyanAccent,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Row(
                                        children: [
                                          Text('Filter', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11)),
                                          SizedBox(width: 4),
                                          Icon(Icons.keyboard_arrow_down_rounded, color: Colors.black, size: 16),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          Expanded(
                            child: filteredItems.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.public_off_rounded, color: Colors.white24, size: 48),
                                        const SizedBox(height: 16),
                                        Text('No members in $_selectedFilter yet.', style: const TextStyle(color: Colors.white38)),
                                      ],
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    itemCount: filteredItems.length,
                                    itemBuilder: (context, index) {
                                      final entry = filteredItems[index];
                                      final userId = entry.key;
                                      final user = entry.value;
                                      final isTop3 = index < 3;
                                      final tagline = user['tagline'] as String? ?? '';
                                      final streak = user['streak'] as int? ?? 0;
                                      final countryCode = (user['country'] as String? ?? 'XX').toUpperCase();
                                      final isWinnerClaiming = cycle['isClaimWindow'] && index == 0 && _myDeviceId == userId;

                                      return Column(
                                        children: [
                                          if (isWinnerClaiming) 
                                            _buildSpotlightClaimCard(),
                                          Container(
                                            margin: const EdgeInsets.only(bottom: 12),
                                            padding: const EdgeInsets.all(16),
                                            decoration: BoxDecoration(
                                              color: isTop3 ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(20),
                                              border: isTop3 ? Border.all(color: Colors.white.withValues(alpha: 0.3)) : null,
                                            ),
                                            child: Row(
                                              children: [
                                                Text('#${index + 1}', style: TextStyle(fontWeight: FontWeight.bold, color: isTop3 ? Colors.white : Colors.white60)),
                                                const SizedBox(width: 16),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Text(user['handle'] ?? 'Anonymous', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: Colors.white)),
                                                          const SizedBox(width: 8),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: Colors.white.withValues(alpha: 0.1),
                                                              borderRadius: BorderRadius.circular(4),
                                                            ),
                                                            child: Text(
                                                              '${_getCountryFlag(countryCode)} $countryCode', 
                                                              style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold)
                                                            ),
                                                          ),
                                                          if (streak >= 3) ...[
                                                            const SizedBox(width: 8),
                                                            const Icon(Icons.whatshot_rounded, color: Colors.orange, size: 16),
                                                            Text('$streak', style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                                                          ],
                                                        ],
                                                      ),
                                                      if (tagline.isNotEmpty)
                                                        Text(tagline, style: const TextStyle(color: Colors.white70, fontSize: 12, fontStyle: FontStyle.italic)),
                                                      if (user['active'] == true && !cycle['isClaimWindow'])
                                                        const Text('● Online', style: TextStyle(color: AppColors.statusActive, fontSize: 11, fontWeight: FontWeight.bold)),
                                                      if (cycle['isClaimWindow'] && index == 0)
                                                        const Text('👑 1st Place Champion (\$30)', style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.w900))
                                                      else if (cycle['isClaimWindow'] && index == 1)
                                                        const Text('🥈 2nd Place Winner (\$20)', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w900))
                                                      else if (cycle['isClaimWindow'] && index == 2)
                                                        const Text('🥉 3rd Place Winner (\$10)', style: TextStyle(color: Colors.deepOrangeAccent, fontSize: 10, fontWeight: FontWeight.w900)),
                                                    ],
                                                  ),
                                                ),
                                                Text('${user['points'] ?? 0} pts', style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  }

  Widget _buildWinnerNotice() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.amber.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
      child: const Row(
        children: [
          Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Daily Cycle Complete! #1 Champion, claim your Global Spotlight & Wallpaper below!', 
              style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpotlightClaimCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFB45309), Color(0xFF78350F)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: Colors.amber.withValues(alpha: 0.3), blurRadius: 15)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('👑 YOU ARE TODAY\'S CHAMPION!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 8),
          const Text('Congratulations! You placed #1 on the Squad Leaderboard. Tap below to upload tomorrow\'s app wallpaper and showcase your project/song globally!', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const ChampionSpotlightDialog(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('CLAIM SPOTLIGHT & SET WALLPAPER 🚀', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  void _submitClaim(int rank, String prize) async {
    final discord = _discordController.text.trim();
    if (discord.isEmpty) return;

    setState(() => _isSubmitting = true);
    await PulseAnalyticsService().submitDiscord(discord, rank: rank, prize: prize);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Claim submitted for $prize (#$rank)! Wait for admin outreach.')));
      setState(() => _isSubmitting = false);
      _discordController.clear();
    }
  }

  Widget _buildTimerHeader(Map<String, dynamic> cycle) {
    return StreamBuilder<int>(
      stream: _timerStream,
      builder: (context, snapshot) {
        final now = DateTime.now();
        final target = cycle['isEarningActive'] ? cycle['earningEnd'] : cycle['cycleEnd'];
        final diff = target.difference(now);
        
        if (diff.isNegative) return const SizedBox();

        final days = diff.inDays;
        final hours = diff.inHours % 24;
        final mins = diff.inMinutes % 60;
        final secs = diff.inSeconds % 60;

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
          decoration: BoxDecoration(
            gradient: cycle['isEarningActive'] 
                ? const LinearGradient(colors: [Colors.deepOrange, Colors.red])
                : const LinearGradient(colors: [Colors.blueGrey, Colors.black]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Text(
                cycle['isEarningActive'] ? "DAILY RESET IN (8:00 AM EST):" : "NEW CYCLE STARTS IN:",
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900)
              ),
              const SizedBox(height: 4),
              Text("$days Days : $hours hrs : $mins min : $secs s", 
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)),
            ],
          ),
        );
      },
    );
  }
}
