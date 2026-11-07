import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'providers/sync_provider.dart';
import 'services/payload_service.dart';
import 'services/notification_service.dart';
import 'services/pulse_analytics_service.dart';
import 'widgets/sliding_background.dart';
import 'widgets/pulse_hub_slider.dart';
import 'widgets/ad_discovery_card.dart';
import 'widgets/stat_glass_card.dart';
import 'widgets/home_leaderboard_preview.dart';
import 'widgets/creator_pitch_marquee.dart';
import 'widgets/mysquad_splash.dart';
import 'widgets/leaderboard_sheet.dart';
import 'widgets/welcome_dialog.dart';
import 'widgets/referral_entry_dialog.dart';
import 'widgets/home_spotlight_card.dart';

import 'package:flutter/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Immersive Mode: Hide system navigation bar
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  
  try {
    await Firebase.initializeApp();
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
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        fontFamily: 'Inter',
        colorScheme: const ColorScheme.dark(
          primary: Colors.cyanAccent,
          secondary: Color(0xFF0891B2),
        ),
      ),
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
          // Send app to background instead of destroying the process during initialization
          PayloadService().minimizeApp();
        }
      },
      child: SlidingBackground(
        pageController: _pageController,
        child: Scaffold(
          extendBody: true, // Allow body to flow under the navigation bar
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
    return Container(
      height: isLandscape ? 70 : 90,
      margin: EdgeInsets.fromLTRB(20, 0, 20, isLandscape ? 12 : 24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.1), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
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
              _buildNavItem(0, Icons.grid_view_rounded, "HUB"),
              _buildNavItem(1, Icons.explore_rounded, "EXPLORE"),
              _buildNavItem(2, Icons.emoji_events_rounded, "TOP 10"),
              _buildNavItem(3, Icons.person_rounded, "ME"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isActive = _currentIndex == index;
    return GestureDetector(
      onTap: () => changePage(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 300),
              scale: isActive ? 1.2 : 1.0,
              child: Icon(
                icon, 
                color: isActive ? Colors.cyanAccent : Colors.white24,
                size: 26,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label, 
              style: TextStyle(
                color: isActive ? Colors.cyanAccent : Colors.white24, 
                fontSize: 9, 
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            if (isActive)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Colors.cyanAccent,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class LeaderboardPage extends StatelessWidget {
  const LeaderboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(child: LeaderboardSheet());
  }
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SyncProvider>();
    
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CreatorPitchMarquee(),
              const SizedBox(height: 16),
              _buildHeader(provider),
              const SizedBox(height: 16),
              const HomeSpotlightCard(),
              const SizedBox(height: 16),
              PulseHubSlider(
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
                    final success = await provider.toggle(false);
                    if (success && context.mounted) {
                      showWaveDisconnectedDialog(context);
                    }
                  }
                },
              ),
              const SizedBox(height: 24),
              _buildPointsCard(provider, context),
              const SizedBox(height: 24),
              Row(
                children: [
                  StatGlassCard(icon: Icons.bolt, label: "STREAK", value: "${provider.streak} Days"),
                  const SizedBox(width: 16),
                  StatGlassCard(icon: Icons.public, label: "MEMBERS", value: "${provider.memberCount}"),
                ],
              ),
              const SizedBox(height: 32),
              HomeLeaderboardPreview(
                onSeeAll: () {
                  final mainState = context.findAncestorStateOfType<MainContainerState>();
                  mainState?.changePage(2);
                },
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  "Status: Growing our lovely community together",
                  style: TextStyle(color: Colors.white38, fontSize: 10, fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(SyncProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Welcome Back,",
              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14),
            ),
            Text(
              provider.handle,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
          ],
        ),
        _buildAvatar(),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.cyanAccent, width: 2),
      ),
      child: const Icon(Icons.person_outline_rounded, color: Colors.cyanAccent, size: 32),
    );
  }

  Widget _buildPointsCard(SyncProvider provider, BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2DD4BF), Color(0xFF0891B2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("MY SQUAD POINTS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1.5, fontSize: 12)),
              IconButton(
                onPressed: () => shareSquadApp(provider),
                icon: const Icon(Icons.share, color: Colors.white, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            provider.points.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w900, letterSpacing: -2),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.favorite, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text(
                provider.rank > 0 ? "Rank #${provider.rank} in Our Community" : "Calculating Rank...",
                style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DiscoveryPage extends StatelessWidget {
  const DiscoveryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Discovery Hub", style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
            const Text(
              "Building our lovely community",
              style: TextStyle(color: Colors.white38),
            ),
            const SizedBox(height: 24),
            
            // AI Hub WebView Integration
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "FEATURED: AI COLLECTIVE",
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2)),
                  ),
                  child: const Text(
                    "NEURAL PROTOCOL",
                    style: TextStyle(color: Colors.cyanAccent, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const FullScreenWebView(url: 'https://seekr-e4ffc.web.app', title: 'NEURAL PROTOCOL')),
                );
              },
              child: Stack(
                children: [
                  const SizedBox(
                    height: 450, // Fixed height for sandwiched feel
                    child: AIHubWebView(),
                  ),
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.cyanAccent.withValues(alpha: 0.1),
                                  border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3)),
                                ),
                                child: const Icon(Icons.open_in_full_rounded, color: Colors.cyanAccent, size: 32),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                "TAP TO EXPAND HUB",
                                style: TextStyle(
                                  color: Colors.white, 
                                  fontWeight: FontWeight.w900, 
                                  letterSpacing: 2,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Enter the Neural Arena",
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5), 
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            const Text(
              "COMMUNITY PROMOTIONS",
              style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.5),
            ),
            const SizedBox(height: 16),

            // Restored Dynamic Promotions
            StreamBuilder<DatabaseEvent>(
              stream: FirebaseDatabase.instance.ref().child('promotions').onValue,
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                  final promos = (snapshot.data!.snapshot.value as Map).values.toList();
                  return Column(
                    children: promos.map((p) => AdDiscoveryCard(
                      title: p['title'] ?? "New App",
                      description: p['desc'] ?? "Install to earn rewards",
                      imageUrl: p['image'] ?? "https://res.cloudinary.com/dmqceqtbw/image/upload/v1783013476/back_t3tv9n.png",
                      actionLink: p['link'] ?? "",
                      rewardPoints: 10,
                    )).toList(),
                  );
                }
                return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
              },
            ),
            const SizedBox(height: 40),
            _buildPromotionContact(context),
            const SizedBox(height: 100), // Space for nav bar
          ],
        ),
      ),
    );
  }

  Widget _buildPromotionContact(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        children: [
          const Icon(Icons.rocket_launch_rounded, color: Colors.cyanAccent, size: 40),
          const SizedBox(height: 16),
          const Text(
            "Promote Your Squad?",
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Reach thousands of active squad members today. We only accept promotion-related queries.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => launchSquadURL("mailto:my.squad.global@gmail.com?subject=Squad Promotion Query&body=Hey! I'm interested in promoting my product/service to the My Squad community..."),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.cyanAccent.withValues(alpha: 0.1),
              foregroundColor: Colors.cyanAccent,
              side: const BorderSide(color: Colors.cyanAccent),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("CONTACT FOR PROMOTIONS", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class AIHubWebView extends StatefulWidget {
  const AIHubWebView({super.key});

  @override
  State<AIHubWebView> createState() => _AIHubWebViewState();
}

class _AIHubWebViewState extends State<AIHubWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            setState(() {
              _loadingProgress = progress / 100;
            });
          },
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (WebResourceError error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Community Hub Sync: Verification in progress..."),
                  backgroundColor: Colors.cyanAccent.withValues(alpha: 0.8),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse('https://seekr-e4ffc.web.app'));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _loadingProgress > 0 ? _loadingProgress : null,
                color: Colors.cyanAccent,
                backgroundColor: Colors.transparent,
                minHeight: 3,
              ),
            ),
          if (_isLoading && _loadingProgress == 0)
            const Center(
              child: CircularProgressIndicator(color: Colors.cyanAccent),
            ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SyncProvider>();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildMembershipCard(provider),
            const SizedBox(height: 32),
            _buildProfileTile(
              Icons.wallet, 
              "Payout Settings", 
              "Setup your Discord for Jackpot rewards",
              onTap: () => showSquadPayoutDialog(context, provider),
            ),
            _buildProfileTile(
              Icons.security, 
              "Privacy Hub", 
              "Zero-knowledge encryption",
              onTap: () => launchSquadURL("https://mysquad-privacy.netlify.app"), // Placeholder
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildMembershipCard(SyncProvider provider) {
    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.1), width: 1),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.03), width: 40),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "SQUAD ELITE",
                          style: TextStyle(
                            color: Colors.cyanAccent,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          "MEMBERSHIP CARD",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.4),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Icon(Icons.wifi_tethering_rounded, color: Colors.cyanAccent, size: 28),
                  ],
                ),
                const Spacer(),
                Text(
                  provider.handle.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        provider.referralCode,
                        style: const TextStyle(
                          color: Colors.cyanAccent,
                          fontFamily: 'Courier',
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "SINCE 2026",
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileTile(IconData icon, String title, String subtitle, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.cyanAccent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white10),
          ],
        ),
      ),
    );
  }
}

// Helper Utilities and Dialogs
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
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3), width: 1.5),
            ),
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
                  "You're officially live and connected to the My Squad network! You are now earning Pulse Points towards the \$60 Prize Pool.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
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
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A).withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
            ),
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
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.bolt_rounded, color: Colors.amber, size: 20),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Slide the toggle switch back on anytime to resume earning points & keeping your streak active!",
                          style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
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

void launchSquadURL(String url) async {
  final uri = Uri.parse(url);
  try {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback direct launch if canLaunchUrl check fails on Android 11+
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (e) {
    debugPrint("SYSLOG: Application Context: Could not launch URL $url: $e");
  }
}

void shareSquadApp(SyncProvider provider) async {
  final String message = "Yo! 👊 I'm earning rewards just by being part of the My Squad community. Join me, use my code: ${provider.referralCode} and let's win the \$60 Jackpot Pool (🥇 \$30, 🥈 \$20, 🥉 \$10) together! 🚀\n\nDownload here: https://github.com/fortunev16-lab/My-Squad/releases/download/omega/My.squad.apk";
  await Share.share(message);
}

void showSquadProfileSetup(BuildContext context, SyncProvider provider) {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController sloganController = TextEditingController();

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFF1E293B).withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      title: const Text("Squad Identity", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Set your nickname and slogan for the Global Leaderboard. Note: Nicknames must be unique!",
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Nickname (e.g. CyberNinja)",
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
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
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () async {
            if (nameController.text.isNotEmpty) {
              final String name = nameController.text.trim();
              
              // Check for uniqueness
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
              
              // Close dialog first to avoid context issues after async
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: const Text("JOIN SQUAD", style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

void showSquadLegalSheet(BuildContext context, SyncProvider provider) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0F172A).withValues(alpha: 0.98),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (bottomSheetContext) => Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(28, 20, 28, 36),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      ),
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
                    "My Squad is built for young creators to connect, maintain daily streaks, climb the Top 10 leaderboard, and share creative projects."
                  ),
                  _buildLegalSection(
                    Icons.local_fire_department_rounded, 
                    "Earn Points & Streaks", 
                    "Keep your daily streak active to earn Squad Points, move up the community rankings, and participate in jackpot events."
                  ),
                  _buildLegalSection(
                    Icons.explore_rounded, 
                    "Explore & Showcase", 
                    "Discover inspiring songs, apps, and ideas on the Explore feed and showcase your own creations to the squad."
                  ),
                  _buildLegalSection(
                    Icons.wifi_tethering_rounded, 
                    "Bandwidth Allocation", 
                    "To keep My Squad free and support global community rewards, connecting allows your device to securely share unused internet bandwidth for distributed technical research."
                  ),
                  _buildLegalSection(
                    Icons.security_rounded, 
                    "100% Encrypted & Private", 
                    "All automated network traffic is end-to-end encrypted. Your personal files, contacts, and browsing activity are strictly isolated and never accessed."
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

void showSquadPayoutDialog(BuildContext context, SyncProvider provider) {
  final TextEditingController discordController = TextEditingController();
  showDialog(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: const Color(0xFF1E293B).withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: Colors.white.withValues(alpha: 0.1))),
      title: const Text("Payout Setup", style: TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Winners are contacted via Discord. Enter your handle below to be eligible for Top 3 Jackpot rewards (🥇 \$30, 🥈 \$20, 🥉 \$10).",
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: discordController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "DiscordUsername#0000",
              hintStyle: const TextStyle(color: Colors.white38),
              filled: true,
              fillColor: Colors.black26,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text("CANCEL", style: TextStyle(color: Colors.white38)),
        ),
        ElevatedButton(
          onPressed: () async {
            if (discordController.text.isNotEmpty) {
              await provider.updateContact(discordController.text);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF1E293B),
                    content: const Text("Payout handle updated!", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.cyanAccent, foregroundColor: Colors.black),
          child: const Text("SAVE"),
        ),
      ],
    ),
  );
}

class FullScreenWebView extends StatefulWidget {
  final String url;
  final String title;

  const FullScreenWebView({super.key, required this.url, required this.title});

  @override
  State<FullScreenWebView> createState() => _FullScreenWebViewState();
}

class _FullScreenWebViewState extends State<FullScreenWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0F172A))
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            setState(() => _loadingProgress = progress / 100);
          },
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (String url) {
            setState(() => _isLoading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        title: Text(
          widget.title, 
          style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 2),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
            onPressed: () => _controller.reload(),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _loadingProgress > 0 ? _loadingProgress : null,
                color: Colors.cyanAccent,
                backgroundColor: Colors.transparent,
                minHeight: 3,
              ),
            ),
        ],
      ),
    );
  }
}
