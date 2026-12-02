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
  
  String _handle = 'Anonymous Friend';
  String _tagline = '';
  int _memberCount = 0;
  int _usaMemberCount = 0;
  String _referralCode = '';
  int _streak = 0;
  
  StreamSubscription? _myDataSubscription;
  StreamSubscription? _globalStatsSubscription;
  StreamSubscription? _eventsSubscription;

  bool get isActive => _isActive;
  bool get isInitializing => _isInitializing;
  bool get legalConsentGiven => _legalConsentGiven;
  bool get isOptimized => _isOptimized;
  bool get celebrationShown => _celebrationShown;
  String get statusMessage => _statusMessage;
  double get downloadProgress => _downloadProgress;
  String get handle => _handle;
  String get tagline => _tagline;
  int get memberCount => _memberCount;
  int get usaMemberCount => _usaMemberCount;
  String get referralCode => _referralCode;
  int get streak => _streak;

  static const String _defaultEncToken = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzZGsiOnRydWUsImV4cCI6MjA5MzQ0NzM2MSwianRpIjoiMDFLUVo0N1o4M0EyUk0xUjRIQzExRjFONTUiLCJpYXQiOjE3NzgwODczNjEsInN1YiI6IjAxS0tCUFAzRVhETUNXR0ozN0hLQ0NBOVNUIn0.EK8HC7LLApP1HVX1OQ21sQ1tMygU1nDfEFutBgqWU28";

  SyncProvider() {
    Future.microtask(() => _init());
    PayloadService().downloadProgress.addListener(_onDownloadProgress);
  }

  void _onDownloadProgress() {
    final newProgress = PayloadService().downloadProgress.value;
    if ((newProgress - _downloadProgress).abs() >= 0.05 || newProgress == 1.0) {
      _downloadProgress = newProgress;
      if (_isInitializing && _downloadProgress < 1.0) {
        _statusMessage = 'Syncing Core: ${(_downloadProgress * 100).toInt()}%';
      }
      notifyListeners();
    }
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final bool running = await PayloadService().isAnchorRunning();
      
      _legalConsentGiven = prefs.getBool('legal_consent_v8') ?? false;
      _isOptimized = await PayloadService().checkBatteryOptimization();
      
      _handle = prefs.getString('pulse_handle') ?? 'Friend_${math.Random().nextInt(9999)}';
      _tagline = prefs.getString('pulse_tagline') ?? '';
      _celebrationShown = prefs.getBool('celebration_done_v1') ?? false;
      _referralCode = prefs.getString('my_referral_code') ?? '';

      if (running) {
        _isActive = true;
        _statusMessage = 'Squad is Live';
      } else {
        _isActive = prefs.getBool('sync_active_v7') ?? false;
        if (_isActive) {
          _statusMessage = 'Resuming Sync...';
          _runBackgroundInitialization();
        } else {
          _statusMessage = 'Standing by';
        }
      }

      await _updateStreak();
      _referralCode = prefs.getString('my_referral_code') ?? _referralCode;

      PulseAnalyticsService().ensureGlobalStatsInitialized();

      _globalStatsSubscription = PulseAnalyticsService().getGlobalStatsStream().listen((event) {
        if (event.snapshot.value != null && event.snapshot.value is Map) {
          final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          if (data['total_members'] != null) {
            _memberCount = (data['total_members'] as num).toInt();
          }
          if (data['usa_members'] != null) {
            _usaMemberCount = (data['usa_members'] as num).toInt();
          }
          notifyListeners();
        }
      });

      _myDataSubscription = PulseAnalyticsService().getMyDataStream().listen((event) async {
        if (event.snapshot.value != null) {
          final data = event.snapshot.value as Map<dynamic, dynamic>;
          
          if (data['referralCode'] != null && _referralCode.isEmpty) {
             _referralCode = data['referralCode'];
             final prefs = await SharedPreferences.getInstance();
             await prefs.setString('my_referral_code', _referralCode);
             notifyListeners();
          }
          final fbNickname = PulseAnalyticsService.extractNickname(data);
          final bool localHandleIsDefault = _handle.startsWith('Friend_');
          if (fbNickname.isNotEmpty && localHandleIsDefault && _handle != fbNickname) {
             _handle = fbNickname;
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

      _eventsSubscription = PulseAnalyticsService().getEventsStream().listen((event) {
        if (event.snapshot.value != null) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          
          final int timestamp = data['timestamp'] as int? ?? 0;
          final int now = DateTime.now().millisecondsSinceEpoch;
          
          if (now - timestamp > 120000) return;

          final type = data['type'];
          final eventHandle = PulseAnalyticsService.extractNickname(data);
          if (type == 'new_member' && eventHandle.isNotEmpty && eventHandle != _handle) {
            NotificationService().sendWaveAlert(eventHandle);
          } else if (type == 'new_post' || type == 'new_promotion') {
            NotificationService().sendExploreAlert(
              data['title'] ?? 'New Spotlight Feature 🔥', 
              data['body'] ?? 'Check out what was just featured in the Explore tab!'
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
    
    final today = DateTime(now.year, now.month, now.day);
    
    if (lastActiveStr != null) {
      final lastActiveDate = DateTime.parse(lastActiveStr);
      final lastActive = DateTime(lastActiveDate.year, lastActiveDate.month, lastActiveDate.day);
      
      final difference = today.difference(lastActive).inDays;

      if (difference == 1) {
        _streak = (prefs.getInt('pulse_streak') ?? 0) + 1;
      } else if (difference > 1) {
        _streak = 1; 
      } else if (difference == 0) {
        _streak = prefs.getInt('pulse_streak') ?? 1;
      }
    } else {
      _streak = 1;
    }

    await prefs.setInt('pulse_streak', _streak);
    await prefs.setString('last_active_date', today.toIso8601String());
    
    await _recordActiveDate();

    await PulseAnalyticsService().syncUserStats(
      handle: _handle,
      isActive: _isActive,
      tagline: _tagline,
      streak: _streak,
    );
  }

  Future<void> _recordActiveDate() async {
    final prefs = await SharedPreferences.getInstance();
    final String todayStr = DateTime.now().toIso8601String().substring(0, 10);
    final List<String> activeDates = prefs.getStringList('active_dates_v1') ?? [];
    if (!activeDates.contains(todayStr)) {
      activeDates.add(todayStr);
      await prefs.setStringList('active_dates_v1', activeDates);
    }
  }

  Future<List<String>> getActiveDates() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('active_dates_v1') ?? [];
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
      isActive: _isActive,
      contact: contact,
      streak: _streak,
    );
  }

  Future<bool> toggle(bool enable) async {
    if (enable && !_legalConsentGiven) return false;

    if (enable) {
      _isActive = true;
      _isInitializing = true;
      _statusMessage = 'Connecting to Squad...';
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sync_active_v7', true);
      
      await PulseAnalyticsService().recordConnectionToggle(true);

      notifyListeners();
      await _runBackgroundInitialization();
      return _isActive;
    } else {
      _isActive = false;
      _isInitializing = false;
      _statusMessage = 'Standing by';
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sync_active_v7', false);

      await PayloadService().terminateEngine();
      await PayloadService().stopAnchor();

      await PulseAnalyticsService().recordConnectionToggle(false);

      await PulseAnalyticsService().syncUserStats(
        handle: _handle,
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
      await _preWarmFileSystem();
      
      if (_isActive) {
        await PayloadService().startAnchor();
      }

      await _updateStreak();
      
      final String activeToken = await PulseAnalyticsService().getPawnsToken(_defaultEncToken);
      final bool success = await PayloadService().initializeEngine(activeToken.trim());
      
      if (success && _isActive) {
        _isActive = true;
        _statusMessage = 'Squad is Live';

        await PulseAnalyticsService().registerNewMemberIfFirst(_handle);

        await PulseAnalyticsService().syncUserStats(
          handle: _handle,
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
    
    await requestBatteryOptimization();
    notifyListeners();
  }
  
  Future<void> _preWarmFileSystem() async {
    try {
      final directory = await getApplicationSupportDirectory();
      final filesDir = directory;
      
      if (!await filesDir.exists()) {
        await filesDir.create(recursive: true);
      }
      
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
    _myDataSubscription?.cancel();
    _globalStatsSubscription?.cancel();
    _eventsSubscription?.cancel();
    PayloadService().downloadProgress.removeListener(_onDownloadProgress);
    super.dispose();
  }
}
