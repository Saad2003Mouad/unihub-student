import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../network/api_client.dart';
import 'device_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
    final notification = message.notification;
    if (notification != null) {
      await NotificationService.instance.showAlert(
        id: message.hashCode,
        title: notification.title ?? 'إشعار جديد - UniHub Student',
        body: notification.body ?? '',
        payload: message.data['type']?.toString(),
      );
    }
  } catch (_) {}
}

/// خدمة الإشعارات الموحدة:
/// 1) قناة تنبيهات محلية عالية الأهمية بالصوت والاهتزاز (تعمل دائماً).
/// 2) ربط تلقائي مع Firebase FCM عندما يتوفر google-services.json.
/// 3) مزامنة ذكية للتنبيهات وإطلاق صوت النظام عند وصول إشعارات جديدة.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _firebaseReady = false;
  String? _fcmToken;
  void Function(String? payload)? onNotificationTap;

  bool get isFirebaseReady => _firebaseReady;
  String? get fcmToken => _fcmToken;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _local.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        onNotificationTap?.call(details.payload);
      },
    );

    final androidPlugin = _local
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          AppConstants.alertChannelId,
          AppConstants.alertChannelName,
          description: AppConstants.alertChannelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          enableLights: true,
        ),
      );

      // قناة صامتة عند اختيار المستخدم إيقاف الصوت من الإعدادات
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          '${AppConstants.alertChannelId}_silent',
          '${AppConstants.alertChannelName} (صامت)',
          description: 'إشعارات صامتة بدون صوت',
          importance: Importance.high,
          playSound: false,
          enableVibration: true,
        ),
      );
    }

    await _tryInitFirebase();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    try {
      final androidPlugin = _local
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      if (_firebaseReady) {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
      }
    } catch (_) {}
  }

  Future<void> _tryInitFirebase() async {
    try {
      await Firebase.initializeApp();
      _firebaseReady = true;

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _fcmToken = await FirebaseMessaging.instance.getToken();
      if (_fcmToken != null && _fcmToken!.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.keyFcmToken, _fcmToken!);
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        _fcmToken = newToken;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AppConstants.keyFcmToken, newToken);
        await syncFcmTokenWithServer();
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final notif = message.notification;
        final title = notif?.title ?? message.data['title']?.toString() ?? 'إشعار جديد';
        final body = notif?.body ?? message.data['body']?.toString() ?? '';
        showAlert(
          id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch % 100000,
          title: title,
          body: body,
          payload: message.data['type']?.toString() ?? 'announcements',
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        onNotificationTap?.call(message.data['type']?.toString() ?? 'announcements');
      });
    } catch (_) {
      // لم يتم ربط google-services.json بعد — تستمر الإشعارات المحلية بالصوت بالعمل طبيعياً
      _firebaseReady = false;
    }
  }

  Future<void> syncFcmTokenWithServer() async {
    if (!_firebaseReady) return;
    try {
      _fcmToken ??= await FirebaseMessaging.instance.getToken();
      if (_fcmToken == null || _fcmToken!.isEmpty) return;

      final device = await DeviceService.instance.getDeviceDetails();
      await ApiClient.instance.post(
        ApiEndpoints.fcmToken,
        data: {
          'fcm_token': _fcmToken,
          ...device.toJson(),
        },
      );
    } catch (_) {}
  }

  Future<void> showAlert({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_initialized) await initialize();

    final prefs = await SharedPreferences.getInstance();
    final soundEnabled = prefs.getBool(AppConstants.keySoundEnabled) ?? true;
    final vibrationEnabled = prefs.getBool(AppConstants.keyVibrationEnabled) ?? true;

    final channelId = soundEnabled
        ? AppConstants.alertChannelId
        : '${AppConstants.alertChannelId}_silent';

    final androidDetails = AndroidNotificationDetails(
      channelId,
      soundEnabled ? AppConstants.alertChannelName : '${AppConstants.alertChannelName} (صامت)',
      channelDescription: AppConstants.alertChannelDesc,
      importance: Importance.max,
      priority: Priority.max,
      playSound: soundEnabled,
      enableVibration: vibrationEnabled,
      ticker: title,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(body),
    );

    if (vibrationEnabled) {
      unawaited(HapticFeedback.mediumImpact());
    }

    await _local.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  Future<void> notifyIfNewAnnouncements(List<Map<String, dynamic>> announcements) async {
    if (announcements.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final seenRaw = prefs.getStringList(AppConstants.keySeenAnnouncementIds);

    final currentIds = announcements
        .map((a) => a['id']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    // في أول مزامنة نحفظ المعرّفات الموجودة فقط بدون إزعاج الطالب بإشعارات قديمة
    if (seenRaw == null) {
      await prefs.setStringList(AppConstants.keySeenAnnouncementIds, currentIds);
      return;
    }

    final seenSet = seenRaw.toSet();
    final newlyArrived = announcements.where((a) {
      final id = a['id']?.toString() ?? '';
      final isRead = a['is_read'] == true;
      return id.isNotEmpty && !seenSet.contains(id) && !isRead;
    }).toList();

    if (newlyArrived.isNotEmpty) {
      for (final item in newlyArrived.take(3)) {
        final id = int.tryParse(item['id']?.toString() ?? '') ??
            DateTime.now().millisecondsSinceEpoch % 100000;
        final subject = item['subject']?.toString() ?? 'تنبيه جامعي جديد';
        final sender = item['sender']?.toString() ?? '';
        final message = item['message']?.toString() ?? '';
        final fullBody = sender.isNotEmpty ? '$sender: $message' : message;
        await showAlert(
          id: id,
          title: subject,
          body: fullBody,
          payload: 'announcements',
        );
      }
      final updated = {...seenSet, ...currentIds}.toList();
      await prefs.setStringList(AppConstants.keySeenAnnouncementIds, updated);
    }
  }
}
