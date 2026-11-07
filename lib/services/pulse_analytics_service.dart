import 'package:firebase_database/firebase_database.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class PulseAnalyticsService {
  static final PulseAnalyticsService _instance = PulseAnalyticsService._internal();
  factory PulseAnalyticsService() => _instance;
  PulseAnalyticsService._internal() {
    _initRemoteConfig();
  }

  final _db = FirebaseDatabase.instance.ref();
  String? _deviceId;
  
  // Local Defaults (used if Firebase config fails)
  static const _defaultDuration = Duration(days: 1);
  static const _defaultClaim = Duration(hours: 6);
  static final _defaultStart = DateTime(2026, 1, 1, 13, 0); // 8:00 AM EST (13:00 UTC)

  // Live Config Cached
  Map<String, dynamic>? _remoteConfig;

  void _initRemoteConfig() {
    _db.child('config/cycle').onValue.listen((event) {
      if (event.snapshot.value != null) {
        _remoteConfig = Map<String, dynamic>.from(event.snapshot.value as Map);
      }
    });
  }

  Future<String> getPawnsToken(String defaultToken) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final snapshot = await _db.child('config').child('pawns_token').get();
      if (snapshot.exists && snapshot.value != null) {
        String token = snapshot.value.toString().trim().replaceAll('"', '').trim();
        if (token.isNotEmpty) {
          await prefs.setString('cached_pawns_token', token);
          return token;
        }
      }
      return prefs.getString('cached_pawns_token') ?? defaultToken;
    } catch (e) {
      debugPrint("SYSLOG: Remote Config: Failed to fetch pawns_token from Firebase, using fallback: $e");
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('cached_pawns_token') ?? defaultToken;
    }
  }

  String? getDeviceIdSync() => _deviceId;

  Future<String> getDeviceId() async {
    if (_deviceId != null) return _deviceId!;
    
    final deviceInfo = DeviceInfoPlugin();
    String rawId;
    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      rawId = androidInfo.id; // Unique hardware ID
    } else {
      rawId = 'unknown_node';
    }
    
    // Sanitize ID for Firebase: paths must not contain '.', '#', '$', '[', or ']'
    _deviceId = rawId.replaceAll(RegExp(r'[.#$\[\]]'), '_');
    return _deviceId!;
  }

  /// Calculates current cycle info using Live Firebase config
  Map<String, dynamic> getCycleInfo() {
    final now = DateTime.now();
    
    // Parse remote config - removing hard fallbacks as requested
    // If Firebase data is missing, we use defaults to prevent crashes, but priority is 100% remote
    final DateTime start = _remoteConfig?['start'] != null 
        ? DateTime.parse(_remoteConfig!['start'].toString()) 
        : _defaultStart;
    
    final int durationDays = _remoteConfig?['duration_days'] is int 
        ? _remoteConfig!['duration_days'] 
        : (_remoteConfig?['duration_days'] != null ? int.tryParse(_remoteConfig!['duration_days'].toString()) ?? 14 : 14);

    final int claimDays = _remoteConfig?['claim_days'] is int 
        ? _remoteConfig!['claim_days'] 
        : (_remoteConfig?['claim_days'] != null ? int.tryParse(_remoteConfig!['claim_days'].toString()) ?? 1 : 1);

    final Duration duration = Duration(days: durationDays);
    final Duration claim = Duration(days: claimDays);
    
    if (now.isBefore(start)) {
      return {
        'index': 0,
        'isEarningActive': true,
        'isClaimWindow': false,
        'earningEnd': start.add(duration),
        'cycleEnd': start.add(duration + claim),
      };
    }

    final elapsed = now.difference(start);
    final totalCycleLength = duration + claim;
    
    final currentCycleIndex = elapsed.inSeconds ~/ totalCycleLength.inSeconds;
    final currentCycleStart = start.add(totalCycleLength * currentCycleIndex);
    final earningEnd = currentCycleStart.add(duration);
    final cycleEnd = currentCycleStart.add(totalCycleLength);
    
    final isEarningActive = now.isBefore(earningEnd);
    final isClaimWindow = now.isAfter(earningEnd) && now.isBefore(cycleEnd);
    
    return {
      'index': currentCycleIndex,
      'isEarningActive': isEarningActive,
      'isClaimWindow': isClaimWindow,
      'earningEnd': earningEnd,
      'cycleEnd': cycleEnd,
    };
  }

  Future<String> _getUserCountry() async {
    try {
      // Primary: ipapi.co (Added User-Agent header for better reliability)
      final response = await http.get(
        Uri.parse('https://ipapi.co/json/'),
        headers: {'User-Agent': 'MySquadApp/1.0'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['country_code'] != null) return data['country_code'];
      }
    } catch (e) {
      // Log removed to reduce noise as requested
    }

    try {
      // Secondary: ipwho.is (Backup provider)
      final response = await http.get(Uri.parse('https://ipwho.is/')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['country_code'] != null) {
          return data['country_code'];
        }
      }
    } catch (e) {
      // Log removed to reduce noise as requested
    }

    return 'XX'; // Only returns XX if both services fail
  }

  Future<bool> isHandleTaken(String handle) async {
    final snapshot = await _db.child('leaderboard').orderByChild('handle').equalTo(handle).get();
    if (snapshot.exists) {
      final myId = await getDeviceId();
      final map = snapshot.value as Map<dynamic, dynamic>;
      
      final now = DateTime.now().millisecondsSinceEpoch;
      const thirtyDays = 1000 * 60 * 60 * 24 * 30; // Protect names for 30 days of inactivity

      // If the handle is taken by someone else AND they have been active in the last 30 days
      return map.entries.any((e) {
        if (e.key == myId) return false;
        final userData = Map<dynamic, dynamic>.from(e.value as Map);
        final lastActive = userData['last_active'] as int? ?? userData['lastSeen'] as int? ?? 0;
        return (now - lastActive) < thirtyDays;
      });
    }
    return false;
  }

  Future<void> updateOnlineStatus(bool isOnline) async {
    final id = await getDeviceId();
    await _db.child('leaderboard').child(id).update({
      'active': isOnline,
      'last_active': ServerValue.timestamp,
      'lastSeen': ServerValue.timestamp,
    });
  }

  Future<void> syncUserStats({
    required String handle,
    required int points,
    required bool isActive,
    String contact = '',
    String tagline = '',
    int streak = 0,
    bool isNew = false,
  }) async {
    final id = await getDeviceId();
    final cycle = getCycleInfo();
    
    // Generate unique short referral code if not exists
    final prefs = await SharedPreferences.getInstance();
    String? myCode = prefs.getString('my_referral_code');
    if (myCode == null) {
      myCode = id.substring(id.length - 6).toUpperCase();
      await prefs.setString('my_referral_code', myCode);
    }

    // Instantly prepare stats with 'XX' or existing country to allow zero-delay UI slide
    final existingSnapshot = await _db.child('leaderboard').child(id).get();
    int finalPoints = points;
    String currentCountry = 'XX';
    if (existingSnapshot.exists && existingSnapshot.value is Map) {
      final existingData = Map<String, dynamic>.from(existingSnapshot.value as Map);
      final fbPoints = existingData['points'] as int? ?? 0;
      if (fbPoints > finalPoints) {
        finalPoints = fbPoints;
      }
      currentCountry = existingData['country'] as String? ?? 'XX';
    }

    final stats = {
      'uid': id, 
      'handle': handle,
      'points': finalPoints,
      'active': isActive,
      'contact': contact,
      'tagline': tagline,
      'streak': streak,
      'referralCode': myCode,
      'country': currentCountry,
      'last_active': ServerValue.timestamp,
      'lastSeen': ServerValue.timestamp,
      'cycleIndex': cycle['index'],
      'referrer': prefs.getString('confirmed_referrer_uid') ?? '',
    };
    
    await _db.child('leaderboard').child(id).update(stats);
    await _db.child('codes').child(myCode).set(id);

    // Run the IP country lookup asynchronously in the background so it doesn't stall the UI toggle!
    _getUserCountry().then((freshCountry) async {
      if (freshCountry != 'XX' && freshCountry != currentCountry) {
        await _db.child('leaderboard').child(id).update({'country': freshCountry});
      }
    });

    // PERSISTENCE PARTNER: Handle disconnects gracefully
    await _db.child('leaderboard').child(id).child('active').onDisconnect().set(false);
    await _db.child('leaderboard').child(id).child('last_active').onDisconnect().set(ServerValue.timestamp);
    await _db.child('leaderboard').child(id).child('lastSeen').onDisconnect().set(ServerValue.timestamp);

    if (isNew) {
      await _db.child('global_events').push().set({
        'type': 'new_member',
        'handle': handle,
        'timestamp': ServerValue.timestamp,
      });
    }
  }

  Stream<DatabaseEvent> getEventsStream() {
    return _db.child('global_events').onChildAdded;
  }

  Stream<DatabaseEvent> getFeaturedWallpaperStream() {
    return _db.child('featured_wallpaper').onValue;
  }

  Future<void> submitDailySpotlight({
    required String imageUrl,
    required String shoutout,
    required String externalLink,
  }) async {
    final id = await getDeviceId();
    final prefs = await SharedPreferences.getInstance();
    final handle = prefs.getString('pulse_handle') ?? 'Champion';
    final country = prefs.getString('pulse_country') ?? 'XX';
    final cycle = getCycleInfo();

    final spotlightData = {
      'imageUrl': imageUrl,
      'winnerHandle': handle,
      'country': country,
      'shoutout': shoutout,
      'externalLink': externalLink,
      'winnerUid': id,
      'updatedAt': ServerValue.timestamp,
      'cycleIndex': cycle['index'],
    };

    await _db.child('featured_wallpaper').set(spotlightData);
    await _db.child('spotlight_history').child('cycle_${cycle['index']}').set(spotlightData);
  }

  Future<void> submitDiscord(String discord, {int rank = 1, String prize = "\$30"}) async {
    final id = await getDeviceId();
    final cycle = getCycleInfo();
    await _db.child('winners').child('cycle_${cycle['index']}').child(id).set({
      'discord': discord,
      'rank': rank,
      'prize': prize,
      'timestamp': ServerValue.timestamp,
    });
  }

  Future<bool> applyReferralCode(String code) async {
    final cleanCode = code.trim().toUpperCase();
    final snapshot = await _db.child('codes').child(cleanCode).get();
    
    if (snapshot.exists) {
      final referrerId = snapshot.value as String;
      final myId = await getDeviceId();
      
      if (referrerId != myId) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('pending_referrer', referrerId);
        // Instantly register referral points to ensure instant payout!
        await registerReferral(referrerId);
        return true;
      }
    }
    return false;
  }

  Stream<DatabaseEvent> getLeaderboardStream() {
    // Show all users who have earned points, sorted by points
    return _db.child('leaderboard')
        .orderByChild('points')
        .onValue;
  }

  Stream<DatabaseEvent> getMemberCountStream() {
    return _db.child('leaderboard').onValue;
  }

  Stream<DatabaseEvent> getGlobalStatsStream() {
    return _db.child('global_stats').onValue;
  }

  Future<void> updateGlobalPoints(int increment) async {
    final ref = _db.child('global_stats/total_points');
    await ref.runTransaction((Object? post) {
      if (post == null) {
        return Transaction.success(increment);
      }
      if (post is int) {
        return Transaction.success(post + increment);
      }
      return Transaction.abort();
    });
  }

  Stream<DatabaseEvent> getMyDataStream() async* {
    final id = await getDeviceId();
    yield* _db.child('leaderboard').child(id).onValue;
  }

  Future<void> registerReferral(String referrerId) async {
    final myId = await getDeviceId();
    final prefs = await SharedPreferences.getInstance();
    
    // FRAUD PREVENTION: Check Firebase & local prefs if this device has ever claimed a referral
    if (prefs.getBool('referral_processed') == true) return;
    final snapshot = await _db.child('leaderboard').child(myId).child('referralClaimed').get();
    if (snapshot.exists && snapshot.value == true) {
      await prefs.setBool('referral_processed', true);
      return;
    }
    
    if (referrerId != myId) {
      // Awarding 100 points to the referrer and 50 to the new user
      final referrerPointsRef = _db.child('leaderboard').child(referrerId).child('points');
      await referrerPointsRef.runTransaction((Object? val) {
        int points = val as int? ?? 0;
        return Transaction.success(points + 100);
      });
      
      final myPointsRef = _db.child('leaderboard').child(myId).child('points');
      await myPointsRef.runTransaction((Object? val) {
        int points = val as int? ?? 0;
        return Transaction.success(points + 50);
      });

      // Mark as claimed in both Firebase and local prefs
      await _db.child('leaderboard').child(myId).child('referralClaimed').set(true);
      await prefs.setBool('referral_processed', true);
      await prefs.setString('confirmed_referrer_uid', referrerId);
    }
  }
}
