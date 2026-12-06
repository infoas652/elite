import 'dart:io';
import 'dart:ui';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static ApiService? _api;

  static Future<void> init(ApiService api) async {
    _api = api;

    await _messaging.requestPermission(
      alert: true, badge: true, sound: true,
    );

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    const channel = AndroidNotificationChannel(
      'elite_notifications',
      'إشعارات Elite',
      description: 'إشعارات تطبيق Elite للأقمشة',
      importance: Importance.high,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
  }

  static Future<void> registerToken() async {
    if (_api == null) return;
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _api!.post('/notifications/register-token', {
          'token': token,
          'device_type': Platform.isIOS ? 'ios' : 'android',
        });
      }
      _messaging.onTokenRefresh.listen((newToken) async {
        try {
          await _api!.post('/notifications/register-token', {
            'token': newToken,
            'device_type': Platform.isIOS ? 'ios' : 'android',
          });
        } catch (_) {}
      });
    } catch (_) {}
  }

  static Future<void> unregisterToken() async {
    if (_api == null) return;
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _api!.post('/notifications/unregister-token', {'token': token});
      }
    } catch (_) {}
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    if (notification == null) return;
    _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'elite_notifications', 'إشعارات Elite',
          channelDescription: 'إشعارات تطبيق Elite للأقمشة',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static void _handleMessageTap(RemoteMessage message) {}
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}
