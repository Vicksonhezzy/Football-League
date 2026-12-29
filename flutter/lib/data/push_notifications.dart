import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Receives league pushes (scores, match-day reminders).
///
/// The app only receives. Sending happens in Cloud Functions, so no server
/// credentials ship with the app.
class PushNotifications {
  PushNotifications._();
  static final instance = PushNotifications._();

  static const topic = 'all';

  static const _channel = AndroidNotificationChannel(
    'sbc_league',
    'League updates',
    description: 'Scores and match-day reminders',
    importance: Importance.high,
  );

  final _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> init() async {
    if (_ready || kIsWeb) return;
    _ready = true;

    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();

    // iOS shows foreground pushes itself when asked to.
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    if (Platform.isAndroid) {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      // Android doesn't show pushes while the app is open, so show them here.
      // In the background the system shows them without any app code.
      FirebaseMessaging.onMessage.listen(_showForeground);
    }

    await messaging.subscribeToTopic(topic);
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;
    await _local.show(
      id: message.messageId?.hashCode ?? n.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
