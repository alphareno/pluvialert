// lib/services/notification_service.dart
import "dart:convert";
import "package:firebase_messaging/firebase_messaging.dart";
import "package:flutter/material.dart";
import "package:flutter_local_notifications/flutter_local_notifications.dart";
import "package:logger/logger.dart";
import "cache_service.dart";

/// Background message handler — HARUS top-level function
@pragma("vm:entry-point")
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase init sudah dilakukan di main.dart
  final logger = Logger();
  logger.d("FCM background: \${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final _logger = Logger();
  final _fcm = FirebaseMessaging.instance;
  final _localNotif = FlutterLocalNotificationsPlugin();

  static const _channelId = "pluvialert_flood_warning";
  static const _channelName = "Peringatan Banjir PLUVIALERT";
  static const _channelDesc =
      "Notifikasi peringatan dini banjir dari PLUVIALERT";

  Future<void> initialize() async {
    try {
      // 1. Request permission
      await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // 2. Android channel
      const channel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
        enableVibration: true,
        playSound: true,
      );
      await _localNotif
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      // 3. Init local notif
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings("@drawable/ic_notification"),
      );
      await _localNotif.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotifTap,
      );

      // 4. FCM token
      final token = await _fcm.getToken();
      if (token != null) {
        _logger.d("FCM Token: \${token.substring(0, 20)}...");
        await CacheService().saveFcmToken(token);
      }

      // 5. Subscribe topic
      await _fcm.subscribeToTopic("malang_flood_warning");

      // 6. Handlers
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      FirebaseMessaging.onMessageOpenedApp.listen(_onNotifOpenedApp);
    } catch (e) {
      _logger.e('Notification init error: $e');
      // App tetap jalan meski notifikasi gagal init
    }
  }

  void _onForegroundMessage(RemoteMessage message) {
    _logger.d("FCM foreground: \${message.notification?.title}");
    _showLocalNotification(
      title: message.notification?.title ?? "⚠️ PLUVIALERT",
      body: message.notification?.body ?? "",
      payload: json.encode(message.data),
      riskLevel: message.data["riskLevel"] ?? "warning",
    );
  }

  void _onNotifOpenedApp(RemoteMessage message) {
    _logger.d("Notif buka app: \${message.data}");
  }

  void _onNotifTap(NotificationResponse response) {
    _logger.d("Notif di-tap: \${response.payload}");
  }

  Future<void> _showLocalNotification({
    required String title,
    required String body,
    String? payload,
    String riskLevel = "warning",
  }) async {
    // Color sebagai int (bukan class Color)
    final colorValue = riskLevel == "danger"
        ? 0xFFB71C1C
        : riskLevel == "warning"
            ? 0xFFE65100
            : 0xFF2E7D32;

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      color: Color(colorValue),
      icon: "@drawable/ic_notification",
      styleInformation: BigTextStyleInformation(body),
    );

    await _localNotif.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  /// Kirim notifikasi lokal untuk geofencing alert
  Future<void> sendGeofenceAlert({
    required String floodPointName,
    required String riskLevel,
    required String llmMessage,
  }) async {
    final emoji = riskLevel == "danger"
        ? "🚨"
        : riskLevel == "warning"
            ? "⚠️"
            : "✅";
    await _showLocalNotification(
      title: "\$emoji PLUVIALERT — \$floodPointName",
      body: llmMessage,
      riskLevel: riskLevel,
    );
  }

  Future<String?> getToken() => _fcm.getToken();
}
