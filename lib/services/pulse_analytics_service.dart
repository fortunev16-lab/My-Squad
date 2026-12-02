import 'dart:async';
import 'package:firebase_database/firebase_database.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PulseAnalyticsService {
  static final PulseAnalyticsService _instance = PulseAnalyticsService._internal();
  factory PulseAnalyticsService() => _instance;
  PulseAnalyticsService._internal();

  static String extractNickname(Map<dynamic, dynamic>? map) {
    if (map == null) return '';
    final candidate = map['handle'] ??
        map['nickname'] ??
        map['username'] ??
        map['displayName'] ??
        map['name'];
    if (candidate != null) {
      final str = candidate.toString().trim();
      if (str.isNotEmpty && str != 'null') {
        return str;
      }
    }
    return '';
  }

  /// Checks if the user device is still installed based on background heartbeats (within 7 days).
  static bool isUserInstalled(Map<dynamic, dynamic>? map) {
    if (map == null) return false;
    if (map['uninstalled'] == true) return false;
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int lastPing = map['last_installed_ping'] as int? ?? map['last_active'] as int? ?? map['lastSeen'] as int? ?? 0;
    if (lastPing == 0) return true; // Default to installed for new/legacy records
    const sevenDaysMs = 1000 * 60 * 60 * 24 * 7;
    return (now - lastPing) < sevenDaysMs;
  }

  /// Status tag helper for admin analytics:
  /// Returns "installed_active" (active within 24h), "installed_inactive" (installed, ping within 7d), or "uninstalled" (stale ping >7d).
  static String getUserInstallationStatus(Map<dynamic, dynamic>? map) {
    if (map == null) return "unknown";
    if (map['uninstalled'] == true) return "uninstalled";
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int lastPing = map['last_installed_ping'] as int? ?? map['last_active'] as int? ?? map['lastSeen'] as int? ?? 0;
    if (lastPing == 0) return "installed_active";
    const sevenDaysMs = 1000 * 60 * 60 * 24 * 7;
    const oneDayMs = 1000 * 60 * 60 * 24;
    final diff = now - lastPing;
    if (diff > sevenDaysMs) {
      return "uninstalled";
    } else if (diff > oneDayMs) {
      return "installed_inactive";
    } else {
      return "installed_active";
    }
  }

  final _db = FirebaseDatabase.instance.ref();
  String? _deviceId;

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

    final prefs = await SharedPreferences.getInstance();

    try {
      const channel = MethodChannel('com.mysquad.elite.network/pulse');
      final String? nativeId = await channel.invokeMethod<String>('get_device_fingerprint');
      if (nativeId != null && nativeId.trim().isNotEmpty && nativeId != 'unknown') {
        final sanitized = nativeId.trim().replaceAll(RegExp(r'[.#$\[\]]'), '_');
        _deviceId = sanitized;
        await prefs.setString('device_stable_id', sanitized);
        return _deviceId!;
      }
    } catch (e) {
      debugPrint("SYSLOG: Native device fingerprint lookup deferred: $e");
    }

    final cached = prefs.getString('device_stable_id');
    if (cached != null && cached.length >= 8) {
      _deviceId = cached;
      return _deviceId!;
    }

    String rawId = 'unknown';
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        rawId = iosInfo.identifierForVendor ?? _generateLocalUuid(prefs);
      } else if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        final String hwId = androidInfo.id.isNotEmpty
            ? androidInfo.id
            : (androidInfo.fingerprint.isNotEmpty
                ? androidInfo.fingerprint
                : _generateLocalUuid(prefs));
        rawId = 'hw_${androidInfo.manufacturer}_${androidInfo.model}_$hwId'
            .replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
      } else {
        rawId = _generateLocalUuid(prefs);
      }
    } catch (_) {
      rawId = _generateLocalUuid(prefs);
    }

    final id = rawId.replaceAll(RegExp(r'[.#$\[\]]'), '_');
    _deviceId = id;
    await prefs.setString('device_stable_id', id);
    return _deviceId!;
  }

  String _generateLocalUuid(SharedPreferences prefs) {
    final existing = prefs.getString('device_local_uuid');
    if (existing != null && existing.length >= 16) return existing;
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    final uuid =
        '${bytes.sublist(0, 4).map(hex).join()}'
        '-${bytes.sublist(4, 6).map(hex).join()}'
        '-${bytes.sublist(6, 8).map(hex).join()}'
        '-${bytes.sublist(8, 10).map(hex).join()}'
        '-${bytes.sublist(10, 16).map(hex).join()}';
    prefs.setString('device_local_uuid', uuid);
    return uuid;
  }

  Future<String> _getUserCountry() async {
    try {
      final response = await http.get(
        Uri.parse('https://ipapi.co/json/'),
        headers: {'User-Agent': 'MySquadApp/1.0'},
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['country_code'] != null) return data['country_code'];
      }
    } catch (_) {}

    try {
      final response = await http.get(Uri.parse('https://ipwho.is/')).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['country_code'] != null) {
          return data['country_code'];
        }
      }
    } catch (_) {}

    return 'XX';
  }

  Future<bool> isHandleTaken(String handle) async {
    final targetLower = handle.trim().toLowerCase();
    if (targetLower.isEmpty) return false;

    try {
      final handleSnap = await _db.child('handles').child(targetLower).get();
      if (handleSnap.exists && handleSnap.value != null) {
        final existingUid = handleSnap.value.toString();
        final myId = await getDeviceId();
        if (existingUid != myId) return true;
      }
    } catch (_) {}

    try {
      final querySnap = await _db.child('leaderboard').orderByChild('handle').equalTo(handle.trim()).get();
      if (querySnap.exists && querySnap.value is Map) {
        final myId = await getDeviceId();
        final map = querySnap.value as Map<dynamic, dynamic>;
        final now = DateTime.now().millisecondsSinceEpoch;
        const thirtyDays = 1000 * 60 * 60 * 24 * 30;

        return map.entries.any((e) {
          if (e.key == myId) return false;
          if (e.value is! Map) return false;
          final userData = Map<dynamic, dynamic>.from(e.value as Map);
          final lastActive = userData['last_active'] as int? ?? userData['lastSeen'] as int? ?? 0;
          return (now - lastActive) < thirtyDays;
        });
      }
    } catch (e) {
      debugPrint("SYSLOG: Failed handle check query: $e");
    }

    return false;
  }

  Future<void> updateFcmToken(String token) async {
    if (token.isEmpty) return;
    final id = await getDeviceId();
    await _db.child('leaderboard').child(id).update({
      'fcm_token': token,
      'last_installed_ping': ServerValue.timestamp,
      'uninstalled': false,
    });
  }

  Future<void> recordInstalledPing() async {
    final id = await getDeviceId();
    await _db.child('leaderboard').child(id).update({
      'last_installed_ping': ServerValue.timestamp,
      'uninstalled': false,
    });
  }

  Future<void> updateOnlineStatus(bool isOnline) async {
    final id = await getDeviceId();
    const timestamp = ServerValue.timestamp;
    final updates = <String, dynamic>{
      'uid': id,
      'active': isOnline,
      'last_active': timestamp,
      'lastSeen': timestamp,
      'last_installed_ping': timestamp,
      'uninstalled': false,
    };
    if (isOnline) {
      updates['turned_on_at'] = timestamp;
      updates['last_turned_on'] = timestamp;
    } else {
      updates['turned_off_at'] = timestamp;
      updates['last_turned_off'] = timestamp;
    }
    await _db.child('leaderboard').child(id).update(updates);
  }

  Future<void> recordConnectionToggle(bool isOnline) async {
    final id = await getDeviceId();
    const timestamp = ServerValue.timestamp;
    
    final updates = <String, dynamic>{
      'uid': id,
      'active': isOnline,
      'last_active': timestamp,
      'lastSeen': timestamp,
      'last_installed_ping': timestamp,
      'uninstalled': false,
    };
    if (isOnline) {
      updates['turned_on_at'] = timestamp;
      updates['last_turned_on'] = timestamp;
    } else {
      updates['turned_off_at'] = timestamp;
      updates['last_turned_off'] = timestamp;
    }
    
    await _db.child('leaderboard').child(id).update(updates);
    
    await _db.child('bandwidth_logs').child(id).push().set({
      'event': isOnline ? 'TURNED_ON' : 'TURNED_OFF',
      'timestamp': timestamp,
      'active': isOnline,
    });
  }

  Future<void> syncUserStats({
    required String handle,
    required bool isActive,
    String contact = '',
    String tagline = '',
    int streak = 0,
    bool isNew = false,
  }) async {
    final id = await getDeviceId();
    
    final prefs = await SharedPreferences.getInstance();
    String? myCode = prefs.getString('my_referral_code');
    if (myCode == null || myCode.isEmpty) {
      String candidateCode = id.substring(id.length >= 6 ? id.length - 6 : 0).toUpperCase();
      try {
        final snap = await _db.child('codes').child(candidateCode).get();
        if (snap.exists && snap.value != null && snap.value != id) {
          final rng = math.Random();
          candidateCode = '${candidateCode.substring(0, math.min(4, candidateCode.length))}${rng.nextInt(90) + 10}';
        }
      } catch (_) {}
      myCode = candidateCode;
      await prefs.setString('my_referral_code', myCode);
    }

    final existingSnapshot = await _db.child('leaderboard').child(id).get();
    String currentCountry = 'XX';
    String effectiveHandle = handle;
    
    if (existingSnapshot.exists && existingSnapshot.value is Map) {
      final existingData = Map<String, dynamic>.from(existingSnapshot.value as Map);
      currentCountry = existingData['country'] as String? ?? 'XX';

      final existingName = extractNickname(existingData);
      if (existingName.isNotEmpty && (handle.startsWith('Friend_') || handle == 'SquadMember' || handle == 'Anonymous' || handle.isEmpty)) {
        effectiveHandle = existingName;
      }
    }

    final stats = <String, dynamic>{
      'uid': id,
      'handle': effectiveHandle,
      'active': isActive,
      'contact': contact,
      'tagline': tagline,
      'streak': streak,
      'referralCode': myCode,
      'country': currentCountry,
      'last_active': ServerValue.timestamp,
      'lastSeen': ServerValue.timestamp,
      'last_installed_ping': ServerValue.timestamp,
      'uninstalled': false,
      'referrer': prefs.getString('confirmed_referrer_uid') ?? '',
    };
    if (isActive) {
      stats['turned_on_at'] = ServerValue.timestamp;
      stats['last_turned_on'] = ServerValue.timestamp;
    } else {
      stats['turned_off_at'] = ServerValue.timestamp;
      stats['last_turned_off'] = ServerValue.timestamp;
    }

    await _db.child('leaderboard').child(id).update(stats);
    await _db.child('codes').child(myCode).set(id);
    if (effectiveHandle.isNotEmpty && !effectiveHandle.startsWith('Friend_')) {
      await _db.child('handles').child(effectiveHandle.trim().toLowerCase()).set(id);
    }

    _getUserCountry().then((freshCountry) async {
      if (freshCountry != 'XX' && freshCountry != currentCountry) {
        await _db.child('leaderboard').child(id).update({'country': freshCountry});
        final freshUpper = freshCountry.toUpperCase();
        if (freshUpper == 'US' || freshUpper == 'USA') {
          await _db.child('global_stats/usa_members').runTransaction((Object? val) {
            int count = val as int? ?? 0;
            return Transaction.success(count + 1);
          });
        }
      }
    });

    await _db.child('leaderboard').child(id).child('active').onDisconnect().set(false);
    await _db.child('leaderboard').child(id).child('turned_off_at').onDisconnect().set(ServerValue.timestamp);
    await _db.child('leaderboard').child(id).child('last_turned_off').onDisconnect().set(ServerValue.timestamp);
    await _db.child('leaderboard').child(id).child('last_active').onDisconnect().set(ServerValue.timestamp);

    await registerNewMemberIfFirst(effectiveHandle);
  }

  Future<void> registerNewMemberIfFirst(String handle) async {
    final id = await getDeviceId();
    final prefs = await SharedPreferences.getInstance();

    final bool alreadyRegistered = prefs.getBool('member_registered_v1') ?? false;
    if (alreadyRegistered) return;

    final snapshot = await _db.child('leaderboard').child(id).child('joined_at').get();
    if (snapshot.exists) {
      await prefs.setBool('member_registered_v1', true);
      return;
    }

    await _db.child('leaderboard').child(id).update({
      'joined_at': ServerValue.timestamp,
      'last_installed_ping': ServerValue.timestamp,
      'uninstalled': false,
    });
    await prefs.setBool('member_registered_v1', true);

    await _db.child('global_stats/total_members').runTransaction((Object? val) {
      int count = val as int? ?? 0;
      return Transaction.success(count + 1);
    });

    await _db.child('global_events').push().set({
      'type': 'new_member',
      'handle': handle,
      'timestamp': ServerValue.timestamp,
    });

    _getUserCountry().then((country) async {
      final upper = country.toUpperCase();
      if (upper == 'US' || upper == 'USA') {
        await _db.child('global_stats/usa_members').runTransaction((Object? val) {
          int count = val as int? ?? 0;
          return Transaction.success(count + 1);
        });
        await _db.child('leaderboard').child(id).update({'country': country});
      } else if (country != 'XX') {
        await _db.child('leaderboard').child(id).update({'country': country});
      }
    });
  }

  Stream<DatabaseEvent> getEventsStream() {
    return _db.child('global_events').onChildAdded;
  }

  Stream<DatabaseEvent> getTop3SpotlightsStream() {
    return _db.child('featured_spotlights').onValue;
  }

  /// Returns true if a spotlight entry is still within its 24h window.
  static bool isSpotlightActive(Map<String, dynamic> item, {int? nowMs}) {
    final int now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final int expiresAt = item['expiresAt'] as int? ?? 0;
    return expiresAt == 0 || now < expiresAt;
  }

  Future<void> bookPaidSpotlight({
    required int rank,
    required String projectTitle,
    required String projectCategory,
    required String imageUrl,
    required String linkUrl,
    required String shoutout,
    required String linkType,
    required String mpesaRef,
  }) async {
    final id = await getDeviceId();
    final prefs = await SharedPreferences.getInstance();
    final handle = prefs.getString('pulse_handle') ?? 'Squad Member';
    final country = prefs.getString('pulse_country') ?? 'US';
    final int now = DateTime.now().millisecondsSinceEpoch;
    final int expiresAt = now + (24 * 60 * 60 * 1000);
    final double priceUsd = (rank == 1) ? 5.0 : 2.5;

    final spotlightData = <String, dynamic>{
      'rank': rank,
      'priceUsd': priceUsd,
      'projectTitle': projectTitle,
      'projectCategory': projectCategory,
      'imageUrl': imageUrl,
      'projectImageUrl': imageUrl,
      'externalLink': linkUrl,
      'projectLinkUrl': linkUrl,
      'projectLinkType': linkType,
      'shoutout': shoutout,
      'winnerHandle': handle,
      'country': country,
      'buyerUid': id,
      'mpesaRef': mpesaRef,
      'createdAt': now,
      'expiresAt': expiresAt,
      'claimed': true,
      'optedOut': false,
    };

    await _db.child('featured_spotlights').child('rank_$rank').set(spotlightData);
    await _db.child('spotlight_history').push().set(spotlightData);
    await _db.child('featured_wallpaper').set(spotlightData);

    await _db.child('global_events').push().set({
      'type': 'new_promotion',
      'title': '🔥 New Spotlight Feature: $projectTitle',
      'body': '$handle featured $projectTitle in Spotlight #$rank!',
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
        await registerReferral(referrerId);
        return true;
      }
    }
    return false;
  }

  Stream<DatabaseEvent> getLeaderboardStream({int limit = 100}) {
    return _db.child('leaderboard').orderByChild('last_active').limitToLast(limit).onValue;
  }

  Future<void> ensureGlobalStatsInitialized() async {
    try {
      final snap = await _db.child('global_stats/total_members').get();
      if (!snap.exists || snap.value == null) {
        final lbSnap = await _db.child('leaderboard').get();
        if (lbSnap.exists && lbSnap.value is Map) {
          final map = lbSnap.value as Map;
          int total = 0;
          int us = 0;
          map.forEach((k, v) {
            if (v is Map) {
              final userMap = Map<dynamic, dynamic>.from(v);
              final handle = extractNickname(userMap);
              if (handle.isNotEmpty) {
                total++;
                final country = (userMap['country'] as String? ?? 'XX').toUpperCase().trim();
                if (country == 'US' || country == 'USA') {
                  us++;
                }
              }
            }
          });
          await _db.child('global_stats').update({
            'total_members': total,
            'usa_members': us,
          });
        }
      }
    } catch (e) {
      debugPrint("SYSLOG: Failed to initialize global stats counts: $e");
    }
  }

  Stream<DatabaseEvent> getMemberCountStream() {
    return _db.child('global_stats').onValue;
  }

  Stream<DatabaseEvent> getGlobalStatsStream() {
    return _db.child('global_stats').onValue;
  }

  Stream<DatabaseEvent> getMyDataStream() async* {
    final id = await getDeviceId();
    yield* _db.child('leaderboard').child(id).onValue;
  }

  Future<void> registerReferral(String referrerId) async {
    final myId = await getDeviceId();
    if (referrerId == myId) return;

    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool('referral_processed') == true) {
      await prefs.remove('pending_referrer');
      return;
    }

    await _db.child('leaderboard').child(myId).update({
      'referralClaimed': true,
      'referrer': referrerId,
    });

    await prefs.setBool('referral_processed', true);
    await prefs.setString('confirmed_referrer_uid', referrerId);
    await prefs.remove('pending_referrer');
  }
}
