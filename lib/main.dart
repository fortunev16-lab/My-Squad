import 'dart:ui';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'providers/sync_provider.dart';
import 'services/payload_service.dart';
import 'services/notification_service.dart';
import 'services/pulse_analytics_service.dart';
import 'widgets/sliding_background.dart';
import 'widgets/mysquad_splash.dart';
import 'widgets/leaderboard_sheet.dart';
import 'widgets/welcome_dialog.dart';
import 'widgets/referral_entry_dialog.dart';
import 'widgets/pulse_hub_slider.dart';
import 'widgets/premium_gradient_card.dart';
import 'widgets/creator_pitch_marquee.dart';
import 'widgets/home_spotlight_card.dart';
import 'widgets/squad_points_card.dart';
import 'widgets/ad_discovery_card.dart';
import 'widgets/glass_mosaic_texture.dart';
import 'utils/url_utils.dart';

import 'package:flutter/services.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  
  try {
    await Firebase.initializeApp();
    try {
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    } catch (_) {}
  } catch (e) {
     debugPrint("SYSLOG: Application Context: Service node initialization deferred: $e");
  }
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => SyncProvider(),
      child: const MySquadApp(),
    ),
  );

  NotificationService().init().catchError((e) => debugPrint("SYSLOG: Application Context: Notification node initialization exception: $e"));
}

class MySquadApp extends StatelessWidget {
  const MySquadApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Squad',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const Initializer(),
    );
  }
}

class Initializer extends StatefulWidget {
  const Initializer({super.key});

  @override
  State<Initializer> createState() => _InitializerState();
}

class _InitializerState extends State<Initializer> {
  bool _isInitialized = false;

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return MySquadSplash(
        onComplete: () => setState(() => _isInitialized = true),
      );
    }
    return const MainContainer();
  }
}

class MainContainer extends StatefulWidget {
  const MainContainer({super.key});
  @override
  State<MainContainer> createState() => MainContainerState();
}

class MainContainerState extends State<MainContainer> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkFirstLaunch();
      PulseAnalyticsService().updateOnlineStatus(true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      PulseAnalyticsService().updateOnlineStatus(true);
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      PulseAnalyticsService().updateOnlineStatus(false);
    }
  }

  void _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final bool welcomeDone = prefs.getBool('welcome_shown_v1') ?? false;

    if (!welcomeDone && mounted) {
      final String code = Provider.of<SyncProvider>(context, listen: false).referralCode;
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PulseWelcomeDialog(
          referralCode: code,
          onProceed: () async {
            Navigator.pop(dialogContext);
            final p = await SharedPreferences.getInstance();
            await p.setBool('welcome_shown_v1', true);
          },
        ),
      );
    } else {
      if (!mounted) return;
      final provider = Provider.of<SyncProvider>(context, listen: false);
      if (provider.isActive) {
        checkAndShowReferralDialog(context);
      }
    }
  }

  void changePage(int index) {
    setState(() {
      _currentIndex = index;
      _pageController.animateToPage(
        index, 
        duration: const Duration(milliseconds: 300), 
        curve: Curves.easeInOut
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !Provider.of<SyncProvider>(context).isInitializing,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          PayloadService().minimizeApp();
        }
      },
      child: SlidingBackground(
        pageController: _pageController,
        child: Scaffold(
          extendBody: true,
          backgroundColor: Colors.transparent,
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            children: const [
              DashboardPage(),
              DiscoveryPage(),
              LeaderboardPage(),
              ProfilePage(),
            ],
          ),
          bottomNavigationBar: _buildPremiumNavBar(),
        ),
      ),
    );
  }

  Widget _buildPremiumNavBar() {
    final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    return SafeArea(
      top: false,
      child: Container(
        height: isLandscape ? 58 : 84,
        margin: EdgeInsets.symmetric(
          horizontal: isLandscape ? 56 : 28,
          vertical: isLandscape ? 4 : 16,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFF334155).withValues(alpha: 0.8), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(child: _buildNavItem(0, Icons.grid_view_rounded, "HUB")),
                Expanded(child: _buildNavItem(1, Icons.explore_rounded, "EXPLORE")),
                Expanded(child: _buildNavItem(2, Icons.stars_rounded, "SQUAD")),
                Expanded(child: _buildNavItem(3, Icons.person_rounded, "ME")),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isActive = _currentIndex == index;
    final bool isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final double iconContainerSize = isLandscape ? 34 : 44;
    final double iconSize = isLandscape ? 18 : 22;

    return GestureDetector(
      onTap: () => changePage(index),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isActive)
                Container(
                  width: iconContainerSize,
                  height: iconContainerSize,
                  decoration: BoxDecoration(
                    color: const Color(0xFF06B6D4),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF06B6D4).withValues(alpha: 0.55),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    color: Colors.black,
                    size: iconSize,
                  ),
                )
              else
                SizedBox(
                  width: iconContainerSize,
                  height: iconContainerSize,
                  child: Center(
                    child: Icon(
                      icon,
                      color: const Color(0xFF94A3B8),
                      size: iconSize,
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? const Color(0xFF06B6D4) : const Color(0xFF64748B),
                  fontSize: isLandscape ? 9 : 10,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key});

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return const SafeArea(
      child: LeaderboardSheet(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = context.watch<SyncProvider>();

    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPromoMarquee(),
              const SizedBox(height: 16),
              _buildHeader(provider),
              const SizedBox(height: 16),
              const HomeSpotlightCard(),
              const SizedBox(height: 8),
              const SquadPointsCard(),
              const SizedBox(height: 16),
              _buildCommunitySlider(provider, context),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.local_fire_department_rounded,
                      iconBgColor: const Color(0xFFFF6B81).withValues(alpha: 0.15),
                      iconColor: const Color(0xFFFF6B81),
                      value: "${provider.streak} Days",
                      label: "STREAK",
                      category: PremiumCardCategory.weeklyStreak,
                      waveVariant: 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      icon: Icons.people_rounded,
                      iconBgColor: const Color(0xFF06B6D4).withValues(alpha: 0.15),
                      iconColor: const Color(0xFF38BDF8),
                      value: "${provider.memberCount}",
                      label: "MEMBERS",
                      category: PremiumCardCategory.gaming,
                      waveVariant: 1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildWeekTracker(provider),
              const SizedBox(height: 16),
              _buildInviteCard(provider, context),
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPromoMarquee() {
    return const PremiumGradientCard(
      category: PremiumCardCategory.communityInvite,
      waveVariant: 0,
      borderRadius: 16,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.campaign_rounded, color: Color(0xFF5CE1C6), size: 18),
          SizedBox(width: 8),
          Expanded(
            child: CreatorPitchMarquee(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(SyncProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              "Welcome back ",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Text("👋", style: TextStyle(fontSize: 14)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          provider.handle,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required String value,
    required String label,
    PremiumCardCategory category = PremiumCardCategory.weeklyStreak,
    int waveVariant = 0,
  }) {
    return PremiumGradientCard(
      category: category,
      waveVariant: waveVariant,
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Center(child: Icon(icon, color: iconColor, size: 18)),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekTracker(SyncProvider provider) {
    return FutureBuilder<List<String>>(
      future: provider.getActiveDates(),
      builder: (context, snapshot) {
        final activeDates = snapshot.data ?? [];
        final now = DateTime.now();
        final currentWeekday = now.weekday;
        final mondayDate = now.subtract(Duration(days: currentWeekday - 1));

        final List<Map<String, dynamic>> days = [];
        final labels = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

        for (int i = 0; i < 7; i++) {
          final dayDate = mondayDate.add(Duration(days: i));
          final String dateStr = dayDate.toIso8601String().substring(0, 10);
          final bool isToday = (i + 1) == currentWeekday;

          bool done = activeDates.contains(dateStr);
          if (isToday && provider.isActive) {
            done = true;
          }

          days.add({
            "d": labels[i],
            "active": isToday,
            "done": done,
          });
        }

        return PremiumGradientCard(
          category: PremiumCardCategory.weeklyStreak,
          waveVariant: 1,
          borderRadius: 24,
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "This week",
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  Row(
                    children: [
                      Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF9F43), size: 16),
                      SizedBox(width: 4),
                      Text(
                        "Keep it going!",
                        style: TextStyle(
                          color: Color(0xFFFFD166),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: days.map((day) {
                  final bool done = day['done'] == true;
                  final bool active = day['active'] == true;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFF16203D)
                              : (done ? const Color(0xFF5CE1C6) : Colors.white.withValues(alpha: 0.06)),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active
                                ? const Color(0xFF5CE1C6)
                                : (done ? const Color(0xFF5CE1C6) : Colors.white.withValues(alpha: 0.08)),
                            width: active ? 2.0 : 1.0,
                          ),
                        ),
                        child: Center(
                          child: active
                              ? const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF6B81), size: 18)
                              : (done
                                  ? const Icon(Icons.check_rounded, color: Color(0xFF0F172A), size: 18)
                                  : const SizedBox.shrink()),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        day["d"] as String,
                        style: TextStyle(
                          color: active
                              ? const Color(0xFF5CE1C6)
                              : (done ? Colors.white.withValues(alpha: 0.7) : Colors.white.withValues(alpha: 0.4)),
                          fontSize: 11,
                          fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInviteCard(SyncProvider provider, BuildContext context) {
    return PremiumGradientCard(
      category: PremiumCardCategory.communityInvite,
      waveVariant: 2,
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      onTap: () => shareSquadApp(provider),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD166),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(
              child: Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Invite a friend to Squad",
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  "Grow your community network together.",
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(Icons.arrow_forward_rounded, color: Color(0xFF4C1D95), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunitySlider(SyncProvider provider, BuildContext context) {
    return PulseHubSlider(
      isActive: provider.isActive,
      isInitializing: provider.isInitializing,
      onToggle: (enable) async {
        if (enable) {
          if (!provider.legalConsentGiven) {
            showSquadLegalSheet(context, provider);
          } else if (provider.handle.startsWith('Friend_')) {
            showSquadProfileSetup(context, provider);
          } else {
            final success = await provider.toggle(true);
            if (success && context.mounted) {
              showWaveConnectedDialog(context, onDismiss: () {
                checkAndShowReferralDialog(context);
              });
            }
          }
        } else {
          await provider.toggle(false);
          if (context.mounted) {
            showWaveDisconnectedDialog(context);
          }
        }
      },
    );
  }
}

class DiscoveryPage extends StatefulWidget {
  const DiscoveryPage({super.key});

  @override
  State<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends State<DiscoveryPage> with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';

  static List<Map<String, dynamic>>? _cachedItems;
  static bool _hasLoadedOnce = false;

  @override
  bool get wantKeepAlive => true;

  final List<Map<String, dynamic>> _defaultPromotions = [
    {
      'id': 'p1',
      'title': 'New Track: PULSE 🎵',
      'desc': 'Fresh track out now! Give it a spin and tell us what you think 🎶',
      'image': 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
      'link': 'https://spotify.com',
      'category': 'music',
      'active': true,
    },
    {
      'id': 'p2',
      'title': 'Squad Arena Game 🎮',
      'desc': 'Join the multiplayer gaming squad tournament today!',
      'image': 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
      'link': 'https://my-squad.app',
      'category': 'game',
      'active': true,
    },
    {
      'id': 'p3',
      'title': 'Launch My App 🚀',
      'desc': 'Our new app just dropped. Be one of the first 100 to try it!',
      'image': 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
      'link': 'https://my-squad.app',
      'category': 'app',
      'active': true,
    },
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? rawJson = prefs.getString('cached_promotions_json_v1');
      if (rawJson != null && rawJson.isNotEmpty && !_hasLoadedOnce) {
        final decoded = json.decode(rawJson);
        if (decoded is List && mounted) {
          setState(() {
            _cachedItems = decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _saveToPrefs(List<Map<String, dynamic>> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = json.encode(items);
      await prefs.setString('cached_promotions_json_v1', encoded);
    } catch (_) {}
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _parsePromotions(dynamic raw) {
    List<Map<String, dynamic>> items = [];
    if (raw == null) return items;

    if (raw is Map) {
      raw.forEach((key, val) {
        if (val is Map) {
          final valMap = Map<String, dynamic>.from(val);
          final isCategoryFolder = valMap.values.any((v) => v is Map && (v.containsKey('title') || v.containsKey('link') || v.containsKey('desc')));
          if (isCategoryFolder) {
            valMap.forEach((subKey, subVal) {
              if (subVal is Map) {
                final subMap = Map<String, dynamic>.from(subVal);
                subMap['id'] ??= subKey;
                subMap['category'] ??= key;
                items.add(subMap);
              }
            });
          } else {
            valMap['id'] ??= key;
            items.add(valMap);
          }
        }
      });
    } else if (raw is List) {
      for (var item in raw) {
        if (item is Map) {
          items.add(Map<String, dynamic>.from(item));
        }
      }
    }

    items.sort((a, b) {
      final num orderA = a['order'] is num ? a['order'] : num.tryParse(a['order']?.toString() ?? '') ?? 999;
      final num orderB = b['order'] is num ? b['order'] : num.tryParse(b['order']?.toString() ?? '') ?? 999;
      return orderA.compareTo(orderB);
    });

    return items;
  }

  List<Map<String, dynamic>> _getDynamicCategories(List<Map<String, dynamic>> items) {
    final Map<String, IconData> knownIcons = {
      'all': Icons.auto_awesome_rounded,
      'music': Icons.music_note_rounded,
      'games': Icons.sports_esports_rounded,
      'game': Icons.sports_esports_rounded,
      'apps': Icons.smartphone_rounded,
      'app': Icons.smartphone_rounded,
      'projects': Icons.storefront_rounded,
      'project': Icons.storefront_rounded,
    };

    final Set<String> seen = {'ALL', 'MUSIC', 'GAMES', 'APPS', 'PROJECTS'};
    final List<Map<String, dynamic>> categoryList = [
      {'label': 'All', 'icon': Icons.auto_awesome_rounded},
      {'label': 'Music', 'icon': Icons.music_note_rounded},
      {'label': 'Games', 'icon': Icons.sports_esports_rounded},
      {'label': 'Apps', 'icon': Icons.smartphone_rounded},
      {'label': 'Projects', 'icon': Icons.storefront_rounded},
    ];

    for (var item in items) {
      final rawCat = item['category']?.toString().trim();
      if (rawCat != null && rawCat.isNotEmpty) {
        final upper = rawCat.toUpperCase();
        if (!seen.contains(upper)) {
          seen.add(upper);
          final icon = knownIcons[rawCat.toLowerCase()] ?? Icons.category_rounded;
          categoryList.add({'label': rawCat[0].toUpperCase() + rawCat.substring(1), 'icon': icon});
        }
      }
    }

    return categoryList;
  }

  bool _matchesCategory(String itemCategory, String selected) {
    if (selected == 'All') return true;
    final cat = itemCategory.toLowerCase().trim();
    final sel = selected.toLowerCase().trim();
    if (sel == 'music') return cat == 'music';
    if (sel == 'games') return cat == 'game' || cat == 'games' || cat == 'gaming';
    if (sel == 'apps') return cat == 'app' || cat == 'apps';
    if (sel == 'projects') return cat == 'project' || cat == 'projects' || cat == 'shop' || cat == 'shops';
    return cat == sel;
  }

  bool _matchesSearch(Map<String, dynamic> item, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    final title = (item['title'] as String? ?? '').toLowerCase();
    final desc = (item['desc'] as String? ?? item['subtitle'] as String? ?? '').toLowerCase();
    final cat = (item['category'] as String? ?? '').toLowerCase();
    return title.contains(q) || desc.contains(q) || cat.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return StreamBuilder<DatabaseEvent>(
      stream: FirebaseDatabase.instance.ref().child('promotions').onValue,
      builder: (context, snapshot) {
        List<Map<String, dynamic>> items = [];

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          items = _parsePromotions(snapshot.data!.snapshot.value);
          if (items.isNotEmpty) {
            _cachedItems = List.from(items);
            _hasLoadedOnce = true;
            _saveToPrefs(_cachedItems!);
          }
        }

        if (items.isEmpty && _cachedItems != null && _cachedItems!.isNotEmpty) {
          items = List.from(_cachedItems!);
        }

        if (items.isEmpty) {
          items = List.from(_defaultPromotions);
        }

        final categories = _getDynamicCategories(items);

        final filtered = items.where((item) {
          final active = item['active'] ?? true;
          if (active == false) return false;
          final cat = item['category'] as String? ?? 'all';
          if (!_matchesCategory(cat, _selectedCategory)) return false;
          if (!_matchesSearch(item, _searchController.text.trim())) return false;
          return true;
        }).toList();

        return SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildSearchBar(),
                  const SizedBox(height: 16),
                  _buildCategoryChips(categories),
                  const SizedBox(height: 20),
                  
                  // Top 3 Paid Spotlight Call In Section
                  _buildTop3SpotlightsSection(),
                  const SizedBox(height: 24),

                  _buildDynamicPromotionsList(filtered),
                  const SizedBox(height: 24),
                  _buildPromoteCard(),
                  const SizedBox(height: 110),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTop3SpotlightsSection() {
    return StreamBuilder<DatabaseEvent>(
      stream: PulseAnalyticsService().getTop3SpotlightsStream(),
      builder: (context, snapshot) {
        final Map<int, Map<String, dynamic>> activeSpotlights = {};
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
                    activeSpotlights[r] = item;
                  }
                }
              }
            }
          } catch (_) {}
        }

        if (activeSpotlights.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('🔥', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'TOP SPOTLIGHT FEATURES (24H)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Color(0xFFFBBF24), fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBBF24).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text('PAID FEATURE', style: TextStyle(color: Color(0xFFFBBF24), fontSize: 10, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...[1, 2, 3].map((rank) {
              final spot = activeSpotlights[rank];
              if (spot == null) return const SizedBox.shrink();

              final title = spot['projectTitle'] as String? ?? 'Spotlight Feature #$rank';
              final desc = spot['shoutout'] as String? ?? 'Featured project on My Squad';
              final imageUrl = spot['imageUrl'] as String? ?? spot['projectImageUrl'] as String? ?? '';
              final linkUrl = spot['externalLink'] as String? ?? spot['projectLinkUrl'] as String? ?? '';

              return AdDiscoveryCard(
                title: "#$rank $title",
                description: desc,
                imageUrl: imageUrl.isNotEmpty ? imageUrl : 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
                actionLink: linkUrl,
                promoId: "spotlight_$rank",
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DISCOVERY HUB',
          style: TextStyle(
            color: Color(0xFF06B6D4),
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: const TextSpan(
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.white, height: 1.1),
            children: [
              TextSpan(text: 'Find your next '),
              TextSpan(
                text: 'favorite',
                style: TextStyle(color: Color(0xFF4ADE80)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E293B).withValues(alpha: 0.95),
            const Color(0xFF0F172A).withValues(alpha: 0.90),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            const Positioned.fill(
              child: GlassMosaicOverlay(
                variant: 1,
                theme: GlassMosaicTheme.cyanTeal,
                opacityMultiplier: 0.7,
                density: 0.6,
              ),
            ),
            TextField(
              controller: _searchController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search songs, games, apps, projects...',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.35), fontSize: 14),
                prefixIcon: Icon(Icons.search_rounded, color: Colors.white.withValues(alpha: 0.4), size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryChips(List<Map<String, dynamic>> categories) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((cat) {
          final isSelected = _selectedCategory.toLowerCase() == (cat['label'] as String).toLowerCase();
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat['label'] as String),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(colors: [Color(0xFF06B6D4), Color(0xFF0891B2)])
                    : LinearGradient(colors: [
                        const Color(0xFF1E293B).withValues(alpha: 0.9),
                        const Color(0xFF0F172A).withValues(alpha: 0.85),
                      ]),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isSelected ? const Color(0xFF06B6D4) : Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(cat['icon'] as IconData, size: 15, color: isSelected ? Colors.black : Colors.white.withValues(alpha: 0.7)),
                  const SizedBox(width: 6),
                  Text(
                    cat['label'] as String,
                    style: TextStyle(
                      color: isSelected ? Colors.black : Colors.white.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDynamicPromotionsList(List<Map<String, dynamic>> filtered) {
    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 36),
          child: Column(
            children: [
              const Icon(Icons.search_off_rounded, color: Colors.white24, size: 48),
              const SizedBox(height: 12),
              Text(
                'No promotions found in "$_selectedCategory"',
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Text('✨', style: TextStyle(fontSize: 18)),
                SizedBox(width: 8),
                Text(
                  'Community Showcase',
                  style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            Text(
              '${filtered.length} Active',
              style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 13, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...filtered.map((promo) {
          return AdDiscoveryCard(
            title: promo['title'] as String? ?? 'Featured Spot',
            description: promo['desc'] as String? ?? promo['subtitle'] as String? ?? '',
            imageUrl: promo['image'] as String? ?? promo['imageUrl'] as String? ?? 'https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png',
            actionLink: promo['link'] as String? ?? '',
            promoId: promo['id'] as String? ?? promo['title'] as String? ?? '',
          );
        }),
      ],
    );
  }

  Widget _buildPromoteCard() {
    return PremiumGradientCard(
      category: PremiumCardCategory.communityInvite,
      waveVariant: 1,
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFF22D3EE),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF0F172A), size: 24),
          ),
          const SizedBox(height: 16),
          const Text(
            'Promote Your Squad?',
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            'Reach thousands of active members. We only accept promotion-related queries.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => launchSquadURL("mailto:my.squad.global@gmail.com?subject=Squad Promotion Query&body=Hey! I'm interested in promoting my product/service to the My Squad community..."),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF22D3EE),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF22D3EE).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Text(
                  'CONTACT FOR PROMOTIONS',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final provider = context.watch<SyncProvider>();
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Profile',
                    style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                  ),
                  GestureDetector(
                    onTap: () => showSquadProfileSetup(context, provider),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _buildMembershipCard(provider),
              const SizedBox(height: 16),

              _buildStatsRow(provider),
              const SizedBox(height: 28),

              const Text(
                'SETTINGS',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 14),

              _buildSettingTile(
                icon: Icons.shield_rounded,
                iconBg: const Color(0xFF7C3AED),
                title: 'Privacy Hub',
                subtitle: 'Zero-knowledge encryption',
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 20),
                category: PremiumCardCategory.communityInvite,
                waveVariant: 0,
                onTap: () => launchSquadURL("https://mysquad-privacy.netlify.app"),
              ),

              _buildSettingTile(
                icon: Icons.help_outline_rounded,
                iconBg: const Color(0xFF1E40AF),
                title: 'Help & feedback',
                subtitle: "We'd love to hear from you",
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF64748B), size: 20),
                category: PremiumCardCategory.app,
                waveVariant: 2,
                onTap: () => launchSquadURL("mailto:my.squad.global@gmail.com?subject=Help & Feedback"),
              ),

              const SizedBox(height: 28),
              Center(
                child: Text(
                  'My Squad · v1.0 · Made with 💙 for the community',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.25), fontSize: 12),
                ),
              ),
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMembershipCard(SyncProvider provider) {
    return PremiumGradientCard(
      category: PremiumCardCategory.art,
      waveVariant: 0,
      borderRadius: 26,
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 205,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              right: -75,
              top: -25,
              child: IgnorePointer(
                child: Container(
                  width: 255,
                  height: 255,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.2, -0.2),
                      radius: 0.85,
                      colors: [
                        Color(0xFFF472B6),
                        Color(0xFFC026D3),
                        Color(0xFF7C3AED),
                        Color(0xFF3B0764),
                      ],
                      stops: [0.0, 0.35, 0.70, 1.0],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC026D3).withValues(alpha: 0.45),
                        blurRadius: 36,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SQUAD ELITE',
                            style: TextStyle(
                              color: Color(0xFF67E8F9),
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'MEMBERSHIP CARD',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ],
                      ),
                      const Icon(Icons.sensors_rounded, color: Color(0xFF67E8F9), size: 28),
                    ],
                  ),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.handle.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2E1065).withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFF7C3AED).withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              provider.referralCode.isNotEmpty ? provider.referralCode : '12_016',
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontFamily: 'Courier',
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'SINCE 2026',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsRow(SyncProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _buildStatPill(
            '${provider.streak}d 🔥',
            'STREAK',
            category: PremiumCardCategory.weeklyStreak,
            waveVariant: 0,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatPill(
            '${provider.memberCount}',
            'MEMBERS',
            category: PremiumCardCategory.spotlightTeal,
            waveVariant: 1,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildStatPill(
            '${provider.usaMemberCount}',
            'USA 🇺🇸',
            category: PremiumCardCategory.shop,
            waveVariant: 2,
          ),
        ),
      ],
    );
  }

  Widget _buildStatPill(
    String value,
    String label, {
    PremiumCardCategory category = PremiumCardCategory.spotlightTeal,
    int waveVariant = 0,
  }) {
    return PremiumGradientCard(
      category: category,
      waveVariant: waveVariant,
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
        ],
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required Widget trailing,
    PremiumCardCategory category = PremiumCardCategory.communityInvite,
    int waveVariant = 0,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: PremiumGradientCard(
        category: category,
        waveVariant: waveVariant,
        borderRadius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing,
          ],
        ),
      ),
    );
  }
}

void showWaveConnectedDialog(BuildContext context, {VoidCallback? onDismiss}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: PremiumGradientCard(
            category: PremiumCardCategory.spotlightTeal,
            borderRadius: 32,
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.waves_rounded, color: Colors.cyanAccent, size: 40),
                ),
                const SizedBox(height: 20),
                const Text(
                  "YOU'RE ON THE WAVE 🌊",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "You're officially live and connected to the My Squad network! You are now maintaining your daily streak with the community.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: Colors.cyanAccent, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "You have full control: turn off the wave anytime simply by sliding the toggle switch off.",
                          style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    if (onDismiss != null) onDismiss();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("GOT IT, LET'S GO 🚀", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showWaveDisconnectedDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: PremiumGradientCard(
            category: PremiumCardCategory.weeklyStreak,
            borderRadius: 32,
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.power_settings_new_rounded, color: Colors.orangeAccent, size: 40),
                ),
                const SizedBox(height: 20),
                const Text(
                  "YOU'VE LEFT THE WAVE ⚡",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  "You have disconnected from the My Squad community network. Your background wave is now paused.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white12,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text("UNDERSTOOD", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> checkAndShowReferralDialog(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final bool referralDone = prefs.getBool('referral_processed') ?? false;
  if (!referralDone && context.mounted) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const ReferralEntryDialog(),
    );
  }
}

void launchSquadURL(String rawUrl) async {
  final formatted = formatWebsiteUrl(rawUrl);
  if (formatted.isEmpty) return;
  final uri = Uri.tryParse(formatted);
  if (uri == null) return;
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (e) {
    debugPrint("SYSLOG: Application Context: Could not launch URL $formatted: $e");
  }
}

void shareSquadApp(SyncProvider provider) async {
  final String message = "Yo! 👊 I'm part of the My Squad community. Join me, use my code: ${provider.referralCode} and let's build together! 🚀\n\nDownload here: https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
  await Share.share(message);
}

void showSquadProfileSetup(BuildContext context, SyncProvider provider) {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController sloganController = TextEditingController();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: PremiumGradientCard(
          category: PremiumCardCategory.spotlightTeal,
          borderRadius: 28,
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Squad Identity", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                const Text(
                  "Set your nickname and slogan for the Squad Directory. Note: Nicknames must be unique!",
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Nickname (e.g. CyberNinja)",
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.25),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sloganController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Slogan (e.g. Scaling the Wave)",
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.black.withValues(alpha: 0.25),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (nameController.text.isNotEmpty) {
                      final String name = nameController.text.trim();
                      
                      final bool taken = await PulseAnalyticsService().isHandleTaken(name);
                      if (taken) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Nickname already taken! Be original, Squad!")),
                          );
                        }
                        return;
                      }

                      final String tagline = sloganController.text;
                      
                      if (!dialogContext.mounted) return;
                      
                      Navigator.of(dialogContext).pop();
                      
                      await provider.updateProfile(
                        handle: name,
                        tagline: tagline,
                        isFirstTime: true,
                      );
                      
                      final success = await provider.toggle(true);
                      if (success && dialogContext.mounted) {
                        showWaveConnectedDialog(dialogContext, onDismiss: () {
                          checkAndShowReferralDialog(dialogContext);
                        });
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyanAccent,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text("JOIN SQUAD", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showSquadLegalSheet(BuildContext context, SyncProvider provider) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (bottomSheetContext) => Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: PremiumGradientCard(
          category: PremiumCardCategory.communityInvite,
          borderRadius: 32,
          padding: const EdgeInsets.fromLTRB(28, 20, 28, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Icon(Icons.auto_awesome_rounded, color: Colors.cyanAccent, size: 40),
              const SizedBox(height: 16),
              const Text(
                "WELCOME TO MY SQUAD", 
                style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                "Community & Technical Terms",
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildLegalSection(
                        Icons.groups_rounded, 
                        "Build Your Community", 
                        "My Squad is built for creators to connect, maintain daily streaks, and feature their creative projects."
                      ),
                      _buildLegalSection(
                        Icons.local_fire_department_rounded, 
                        "Maintain Streaks & Feature Work", 
                        "Keep your daily streak active to show your presence in the community and feature your work in the Daily Spotlight."
                      ),
                      _buildLegalSection(
                        Icons.wifi_tethering_rounded, 
                        "Pawns Bandwidth Sharing", 
                        "To keep My Squad free and power our community infrastructure, connecting allows your device to securely share unused internet bandwidth via Pawns SDK."
                      ),
                      _buildLegalSection(
                        Icons.verified_user_rounded, 
                        "18+ Age & Eligibility Requirement", 
                        "By proceeding, you confirm that you are at least 18 years of age (or have explicit legal parental consent) and are authorized to share bandwidth on your network."
                      ),
                      _buildLegalSection(
                        Icons.security_rounded, 
                        "100% Encrypted & Private", 
                        "All network routing is end-to-end encrypted. Your personal files, photos, contacts, and browsing history are strictly isolated and never accessed."
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),
              TextButton(
                onPressed: () => launchSquadURL("https://mysquad-privacy.netlify.app"),
                child: const Text(
                  "VIEW FULL PRIVACY POLICY", 
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  await provider.acceptLegalTerms();
                  if (context.mounted) {
                    Navigator.pop(bottomSheetContext);
                    if (provider.handle.startsWith('Friend_')) {
                      showSquadProfileSetup(context, provider);
                    } else {
                      final success = await provider.toggle(true);
                      if (success && bottomSheetContext.mounted) {
                        showWaveConnectedDialog(bottomSheetContext, onDismiss: () {
                          checkAndShowReferralDialog(bottomSheetContext);
                        });
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  elevation: 0,
                ),
                child: const Text("I AGREE & CONNECT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Widget _buildLegalSection(IconData icon, String title, String body) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.cyanAccent.withValues(alpha: 0.7), size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title, 
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              const SizedBox(height: 3),
              Text(
                body, 
                style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
