import 'dart:async';
import 'dart:math' as math;
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import '../services/payload_service.dart';
import '../services/pulse_analytics_service.dart';
import '../services/notification_service.dart';

class SyncProvider with ChangeNotifier {
  bool _isActive = false;
  bool _isInitializing = false;
  bool _legalConsentGiven = false;
  bool _isOptimized = false;
  bool _celebrationShown = false;
  String _statusMessage = 'Standby';
  double _downloadProgress = 0.0;
  
  // Gamification properties
  int _points = 0;
  String _handle = 'Anonymous Friend';
  String _tagline = '';
  int _memberCount = 0;
  String _referralCode = '';
  int _streak = 0;
  int _globalTotalPoints = 0;
  int _rank = 0;
  
  Timer? _pointsTimer;
  StreamSubscription? _memberSubscription;
  StreamSubscription? _myDataSubscription;
  StreamSubscription? _globalStatsSubscription;
  StreamSubscription? _rankSubscription;

  bool get isActive => _isActive;
  bool get isInitializing => _isInitializing;
  bool get legalConsentGiven => _legalConsentGiven;
  bool get isOptimized => _isOptimized;
  bool get celebrationShown => _celebrationShown;
  String get statusMessage => _statusMessage;
  double get downloadProgress => _downloadProgress;
  int get points => _points;
  String get handle => _handle;
  String get tagline => _tagline;
  int get memberCount => _memberCount;
  String get referralCode => _referralCode;
  int get streak => _streak;
  int get globalTotalPoints => _globalTotalPoints;
  int get rank => _rank;

  static const String _defaultEncToken = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzZGsiOnRydWUsImV4cCI6MjA5MzQ0NzM2MSwianRpIjoiMDFLUVo0N1o4M0EyUk0xUjRIQzExRjFONTUiLCJpYXQiOjE3NzgwODczNjEsInN1YiI6IjAxS0tCUFAzRVhETUNXR0ozN0hLQ0NBOVNUIn0.EK8HC7LLApP1HVX1OQ21sQ1tMygU1nDfEFutBgqWU28";

  SyncProvider() {
    Future.microtask(() => _init());
    PayloadService().downloadProgress.addListener(_onDownloadProgress);
  }

  void _onDownloadProgress() {
    _downloadProgress = PayloadService().downloadProgress.value;
    if (_isInitializing && _downloadProgress < 1.0) {
      _statusMessage = 'Syncing Core: ${(_downloadProgress * 100).toInt()}%';
    }
    notifyListeners();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // PRIORITY: Check if the native service is already running first
      final bool running = await PayloadService().isAnchorRunning();
      
      _legalConsentGiven = prefs.getBool('legal_consent_v8') ?? false;
      _isOptimized = await PayloadService().checkBatteryOptimization();
      _points = prefs.getInt('pulse_points_v1') ?? 0;
      _handle = prefs.getString('pulse_handle') ?? 'Friend_${math.Random().nextInt(9999)}';
      _tagline = prefs.getString('pulse_tagline') ?? '';
      _celebrationShown = prefs.getBool('celebration_done_v1') ?? false;
      _referralCode = prefs.getString('my_referral_code') ?? '';

      // If service is running, we MUST be active regardless of what prefs say
      if (running) {
        _isActive = true;
        _statusMessage = 'Squad is Live';
        _startPointsEarning();
      } else {
        // Only if service is NOT running do we look at prefs
        _isActive = prefs.getBool('sync_active_v7') ?? false;
        if (_isActive) {
          _statusMessage = 'Resuming Sync...';
          _runBackgroundInitialization();
        } else {
          _statusMessage = 'Standing by';
        }
      }

      await _updateStreak();

      _memberSubscription = PulseAnalyticsService().getMemberCountStream().listen((event) {
        if (event.snapshot.value != null) {
          final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          final now = DateTime.now().millisecondsSinceEpoch;
          
          // PARTNER FILTER: Only count users as "Members" if they were seen in the last 14 days
          // This effectively "removes" uninstalled or inactive users from your visible stats.
          final activeMembers = data.entries.where((e) {
            final user = Map<dynamic, dynamic>.from(e.value as Map);
            final lastActive = user['last_active'] as int? ?? user['lastSeen'] as int? ?? 0;
            return (now - lastActive) < (1000 * 60 * 60 * 24 * 14);
          });
          
          _memberCount = activeMembers.length;
          notifyListeners();
        }
      });

      _globalStatsSubscription = PulseAnalyticsService().getGlobalStatsStream().listen((event) {
        if (event.snapshot.value != null) {
          final data = event.snapshot.value as Map<dynamic, dynamic>;
          _globalTotalPoints = data['total_points'] as int? ?? 0;
          notifyListeners();
        }
      });

      _myDataSubscription = PulseAnalyticsService().getMyDataStream().listen((event) async {
        if (event.snapshot.value != null) {
          final data = event.snapshot.value as Map<dynamic, dynamic>;
          final newPoints = data['points'] as int? ?? 0;
          if (newPoints != _points) {
            _points = newPoints;
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt('pulse_points_v1', _points);
            notifyListeners();
          }
          if (data['referralCode'] != null && _referralCode != data['referralCode']) {
             _referralCode = data['referralCode'];
             final prefs = await SharedPreferences.getInstance();
             await prefs.setString('my_referral_code', _referralCode);
             notifyListeners();
          }
          if (data['handle'] != null && _handle != data['handle']) {
             _handle = data['handle'];
             final prefs = await SharedPreferences.getInstance();
             await prefs.setString('pulse_handle', _handle);
             notifyListeners();
          }
          if (data['streak'] != null && _streak != data['streak']) {
             _streak = data['streak'] as int;
             final prefs = await SharedPreferences.getInstance();
             await prefs.setInt('pulse_streak', _streak);
             notifyListeners();
          }
        }
      });

      _rankSubscription = PulseAnalyticsService().getLeaderboardStream().listen((event) {
        if (event.snapshot.value != null) {
          final map = event.snapshot.value as Map<dynamic, dynamic>;
          final items = map.entries.where((e) => e.value['handle'] != null).toList()
            ..sort((a, b) {
              final aPts = a.value['points'] as int? ?? 0;
              final bPts = b.value['points'] as int? ?? 0;
              return bPts.compareTo(aPts);
            });
          
          final myIdIndex = items.indexWhere((e) => e.key == PulseAnalyticsService().getDeviceIdSync());
          if (myIdIndex != -1) {
            _rank = myIdIndex + 1;
            notifyListeners();
          }
        }
      });

      // Robust Global Event Listener (The Wave, Explore Posts, Admin Broadcasts)
      PulseAnalyticsService().getEventsStream().listen((event) {
        if (event.snapshot.value != null) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          
          final int timestamp = data['timestamp'] as int? ?? 0;
          final int now = DateTime.now().millisecondsSinceEpoch;
          
          // Only alert for events created in the last 2 minutes
          if (now - timestamp > 120000) return;

          final type = data['type'];
          if (type == 'new_member' && data['handle'] != _handle) {
            NotificationService().sendWaveAlert(data['handle'] ?? 'A new member');
          } else if (type == 'new_post' || type == 'new_promotion') {
            NotificationService().sendExploreAlert(
              data['title'] ?? 'New Explore Post', 
              data['body'] ?? 'Check out what was just posted in the Explore tab!'
            );
          } else if (type == 'broadcast') {
            NotificationService().sendBroadcastAlert(
              data['title'] ?? 'Squad Announcement 📢', 
              data['body'] ?? ''
            );
          }
        }
      }, onError: (e) => debugPrint("SYSLOG: Real-time event listener exception: $e"));

    } catch (e) {
      debugPrint("SYSLOG: Application Context: Initialization exception: $e");
    }
    notifyListeners();
  }

  Future<void> _updateStreak() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final lastActiveStr = prefs.getString('last_active_date');
    
    // Normalize dates to midnights for accurate comparison
    final today = DateTime(now.year, now.month, now.day);
    
    if (lastActiveStr != null) {
      final lastActiveDate = DateTime.parse(lastActiveStr);
      final lastActive = DateTime(lastActiveDate.year, lastActiveDate.month, lastActiveDate.day);
      
      final difference = today.difference(lastActive).inDays;

      if (difference == 1) {
        // Active on the very next day
        _streak = (prefs.getInt('pulse_streak') ?? 0) + 1;
      } else if (difference > 1) {
        // Missed a day
        _streak = 1; 
      } else if (difference == 0) {
        // Already active today
        _streak = prefs.getInt('pulse_streak') ?? 1;
      }
    } else {
      // First time ever
      _streak = 1;
    }

    await prefs.setInt('pulse_streak', _streak);
    await prefs.setString('last_active_date', today.toIso8601String());

    // Push to Firebase immediately
    await PulseAnalyticsService().syncUserStats(
      handle: _handle,
      points: _points,
      isActive: _isActive,
      tagline: _tagline,
      streak: _streak,
    );
  }

  void _startPointsEarning() {
    _pointsTimer?.cancel();
    _pointsTimer = Timer.periodic(const Duration(minutes: 5), (timer) async {
      final prefs = await SharedPreferences.getInstance();
      final lastSync = prefs.getInt('last_points_sync') ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      
      // Enforce 10-minute persistent window
      if (now - lastSync < 600000) return;

      final cycle = PulseAnalyticsService().getCycleInfo();
      if (!cycle['isEarningActive']) {
        debugPrint("SYSLOG: Reward session paused for claim window.");
        return;
      }

      final bool running = await PayloadService().isAnchorRunning();
      if (_isActive && running) {
        // Streak Multiplier: 1.5x if streak >= 3
        int basePoints = 2;
        int earned = (_streak >= 3) ? (basePoints * 1.5).toInt() : basePoints;
        
        _points += earned;
        await prefs.setInt('pulse_points_v1', _points);
        await prefs.setInt('last_points_sync', now);
        
        // Sync to Firebase
        await PulseAnalyticsService().syncUserStats(
          handle: _handle,
          points: _points,
          isActive: _isActive,
          tagline: _tagline,
          streak: _streak,
        );
        
        // Use the point increment for global stats
        await PulseAnalyticsService().updateGlobalPoints(earned);
        notifyListeners();
      }
    });
  }

  Future<void> updateProfile({required String handle, required String tagline, bool isFirstTime = false}) async {
    _handle = handle;
    _tagline = tagline;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pulse_handle', handle);
    await prefs.setString('pulse_tagline', tagline);
    
    final contact = prefs.getString('pulse_contact') ?? '';

    await PulseAnalyticsService().syncUserStats(
      handle: _handle, 
      points: _points, 
      isActive: _isActive,
      contact: contact,
      streak: _streak,
      tagline: _tagline,
      isNew: isFirstTime,
    );
    notifyListeners();
  }

  Future<void> updateContact(String contact) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pulse_contact', contact);
    await PulseAnalyticsService().syncUserStats(
      handle: _handle, 
      points: _points, 
      isActive: _isActive,
      contact: contact,
      streak: _streak,
    );
  }

  Future<void> addPoints(int amount) async {
    _points += amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pulse_points_v1', _points);
    
    await PulseAnalyticsService().syncUserStats(
      handle: _handle,
      points: _points,
      isActive: _isActive,
      tagline: _tagline,
      streak: _streak,
    );
    notifyListeners();
  }

  Future<bool> toggle(bool enable) async {
    if (enable && !_legalConsentGiven) return false;

    if (enable) {
      _isActive = true;
      _isInitializing = true;
      _statusMessage = 'Connecting to Squad...';
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sync_active_v7', true); // PERSIST IMMEDIATELY
      
      notifyListeners();
      _runBackgroundInitialization();
      return true;
    } else {
      _isActive = false;
      _isInitializing = false;
      _statusMessage = 'Standing by';
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sync_active_v7', false);

      _pointsTimer?.cancel();
      await PayloadService().terminateEngine();
      await PayloadService().stopAnchor();

      await PulseAnalyticsService().syncUserStats(
        handle: _handle,
        points: _points,
        isActive: false,
        tagline: _tagline,
        streak: _streak,
      );

      notifyListeners();
      return true;
    }
  }

  Future<void> _runBackgroundInitialization() async {
    try {
      // PRE-WARM: Authorize file system while in foreground
      await _preWarmFileSystem();
      
      // PRIORITY BOOST: Start the Foreground Service (Anchor) BEFORE starting the download.
      // This gives the process high priority in Android, preventing the OS from killing
      // the network stream when the user minimizes the app.
      if (_isActive) {
        await PayloadService().startAnchor();
      }

      await _updateStreak();
      
      // Dynamically fetch Pawns API token from Firebase Realtime DB (with local fallback)
      final String activeToken = await PulseAnalyticsService().getPawnsToken(_defaultEncToken);
      final bool success = await PayloadService().initializeEngine(activeToken.trim());
      
      if (success && _isActive) {
        _isActive = true;
        _statusMessage = 'Squad is Live';
        _startPointsEarning();

        await PulseAnalyticsService().syncUserStats(
          handle: _handle,
          points: _points,
          isActive: true,
          tagline: _tagline,
          streak: _streak,
        );

        final prefs = await SharedPreferences.getInstance();
        final referrerId = prefs.getString('pending_referrer');
        if (referrerId != null) {
          await PulseAnalyticsService().registerReferral(referrerId);
          await prefs.remove('pending_referrer');
        }
      }
    } catch (e) {
      debugPrint("SYSLOG: Network Service: Background initialization exception: $e");
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> markCelebrationShown() async {
    _celebrationShown = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('celebration_done_v1', true);
    notifyListeners();
  }

  Future<void> requestBatteryOptimization() async {
    final bool success = await PayloadService().requestBatteryOptimization();
    if (success) {
      _isOptimized = true;
      _statusMessage = 'Always Online';
      notifyListeners();
    }
  }

  Future<void> acceptLegalTerms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('legal_consent_v8', true);
    _legalConsentGiven = true;
    
    // Automatically trigger battery optimization exclusion request
    await requestBatteryOptimization();
    notifyListeners();
  }
  
  Future<void> _preWarmFileSystem() async {
    try {
      final directory = await getApplicationSupportDirectory();
      final filesDir = directory;
      
      // Create the directory in the foreground to establish permissions
      if (!await filesDir.exists()) {
        await filesDir.create(recursive: true);
      }
      
      // If an empty file exists (from previous attempts), remove it 
      // so the loader doesn't try to load an empty ZIP/DEX.
      final configFile = File('${filesDir.path}/runtime_config.dat');
      if (await configFile.exists()) {
        final stats = await configFile.stat();
        if (stats.size == 0) {
          await configFile.delete();
        }
      }
    } catch (e) {
      debugPrint("SYSLOG: Application Context: Pre-sync initialization failed: $e");
    }
  }

  @override
  void dispose() {
    _pointsTimer?.cancel();
    _memberSubscription?.cancel();
    _myDataSubscription?.cancel();
    _globalStatsSubscription?.cancel();
    _rankSubscription?.cancel();
    PayloadService().downloadProgress.removeListener(_onDownloadProgress);
    super.dispose();
  }
}
