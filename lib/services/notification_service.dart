import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter/foundation.dart';
import 'dart:ui';
import 'pulse_analytics_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("SYSLOG: Application Context: Background FCM signal received (${message.messageId}).");
  PulseAnalyticsService().recordInstalledPing();
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> init() async {
    tz.initializeTimeZones();

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint("SYSLOG: Application Context: User interaction detected with notification handler.");
      },
    );

    await _fcm.requestPermission();
    await _fcm.subscribeToTopic('global_wave');
    await _fcm.subscribeToTopic('promotions');

    try {
      final token = await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        await PulseAnalyticsService().updateFcmToken(token);
      }
    } catch (e) {
      debugPrint("SYSLOG: FCM Token retrieval deferred: $e");
    }

    _fcm.onTokenRefresh.listen((newToken) {
      PulseAnalyticsService().updateFcmToken(newToken);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("SYSLOG: Application Context: Foreground FCM signal received.");
      PulseAnalyticsService().recordInstalledPing();
      if (message.notification != null) {
        _showLocalNotification(
          message.notification!.title ?? 'New Alert',
          message.notification!.body ?? '',
        );
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("SYSLOG: Application Context: Activity resumed from background signal context.");
      PulseAnalyticsService().recordInstalledPing();
    });

    await _scheduleDailyDiagnostic();
  }

  Future<void> _showLocalNotification(String title, String body) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'fcm_alerts_channel',
      'System Alerts',
      channelDescription: 'Important updates from the My Squad community',
      importance: Importance.high,
      priority: Priority.high,
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecond,
      title,
      body,
      platformDetails,
    );
  }

  Future<void> sendWaveAlert(String handle) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'wave_alerts_channel_v2',
      'Squad Shout-outs',
      channelDescription: 'Real-time alerts when new members join the squad',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableLights: true,
      color: const Color(0xFF22D3EE),
      ledColor: const Color(0xFF22D3EE),
      ledOnMs: 1000,
      ledOffMs: 500,
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecond,
      'NEW SQUAD MEMBER! 🌊',
      '$handle just joined the movement. Say ssup!',
      platformDetails,
    );
  }

  Future<void> sendExploreAlert(String title, String body) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'explore_alerts_channel',
      'Explore Updates',
      channelDescription: 'Real-time alerts when new items are posted in Explore',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableLights: true,
      color: const Color(0xFF22D3EE),
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecond + 1,
      'NEW ON EXPLORE! 🧭',
      body.isNotEmpty ? body : title,
      platformDetails,
    );
  }

  Future<void> sendBroadcastAlert(String title, String body) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'broadcast_alerts_channel',
      'Squad Announcements',
      channelDescription: 'Important announcements from the admin team',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableLights: true,
      color: const Color(0xFF22D3EE),
    );
    final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      DateTime.now().millisecond + 2,
      title.isNotEmpty ? title : 'SQUAD ANNOUNCEMENT 📢',
      body,
      platformDetails,
    );
  }

  Future<NotificationResponse?> getLaunchNotification() async {
    final NotificationAppLaunchDetails? details =
        await _notifications.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      return details.notificationResponse;
    }
    return null;
  }

  Future<void> _scheduleDailyDiagnostic() async {
    try {
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'daily_integrity_channel',
        'System Integrity',
        channelDescription: 'Daily community sync',
        importance: Importance.low,
        priority: Priority.low,
        enableVibration: false,
        playSound: false,
      );

      final NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

      await _notifications.zonedSchedule(
        101,
        'Ready to sync with the Squad',
        'Verify link integrity and secure your squad link for the day.',
        _nextInstanceOfTime(8, 30),
        platformDetails,
        payload: 'trigger_sync',
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );

      debugPrint("SYSLOG: Application Context: Connectivity maintenance task scheduled.");
    } catch (e) {
      debugPrint("SYSLOG: Connectivity maintenance task schedule deferred: $e");
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
