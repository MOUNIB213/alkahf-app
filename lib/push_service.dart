import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';

/// إشعارات FCM مجانية (Spark): قنوات مخصصة للرسائل والمكالمات والتعليقات.
/// ملاحظة صادقة: إرسال push من جهاز لجهاز يحتاج خادمًا أو Cloud Functions
/// (Blaze) أو خدمة وسيطة؛ هنا نستقبل ونعرض ونحفظ التوكن في وثيقة المستخدم
/// حتى يعمل الإرسال فور ربط أي مرسِل، والمكالمات ترن داخل التطبيق المفتوح
/// عبر Firestore لحظيًا. الرنين والتطبيق مغلق يحتاج FCM data + CallKit.
@pragma('vm:entry-point')
Future<void> caveBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background: ${message.messageId}');
}

abstract final class CavePush {
  static final _local = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static const _channels = [
    AndroidNotificationChannel(
      'messages',
      'الرسائل',
      description: 'رسائل الدردشة',
      importance: Importance.high,
    ),
    AndroidNotificationChannel(
      'calls',
      'المكالمات',
      description: 'مكالمات واردة',
      importance: Importance.max,
    ),
    AndroidNotificationChannel(
      'social',
      'التفاعلات',
      description: 'تعليقات وإعجابات وإشارات',
      importance: Importance.defaultImportance,
    ),
  ];

  static Future<void> init(CaveBackend backend) async {
    if (_ready || backend.isLocal) return;
    _ready = true;
    try {
      FirebaseMessaging.onBackgroundMessage(caveBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      for (final c in _channels) {
        await android?.createNotificationChannel(c);
      }
      final token = await messaging.getToken();
      if (token != null) await backend.saveFcmToken(token);
      messaging.onTokenRefresh.listen(backend.saveFcmToken);
      FirebaseMessaging.onMessage.listen(_show);
    } catch (e) {
      debugPrint('CavePush init failed: $e');
    }
  }

  static Future<void> _show(RemoteMessage m) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('mute_notif') ?? false) return;
    final kind = m.data['kind']?.toString() ?? 'social';
    final channel = kind == 'call'
        ? _channels[1]
        : kind == 'message'
        ? _channels[0]
        : _channels[2];
    await _local.show(
      id: m.hashCode,
      title: m.notification?.title ?? 'الكهف',
      body: m.notification?.body ?? '',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: channel.importance,
          priority: Priority.high,
        ),
      ),
    );
  }
}
