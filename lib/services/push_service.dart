import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/app_config.dart';
import '../core/theme.dart';
import 'supabase_service.dart';

class PushService {
  PushService._();

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  /// Incremented whenever a notification is tapped and the app should open
  /// the notifications tab.
  static final ValueNotifier<int> openRequests = ValueNotifier<int>(0);

  static bool _initialized = false;
  static bool _registered = false;
  static StreamSubscription<String>? _tokenSubscription;

  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> initialize() async {
    if (_initialized || !supported) return;
    _initialized = true;

    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: AppConfig.firebaseApiKey,
          appId: AppConfig.firebaseAppId,
          messagingSenderId: AppConfig.firebaseSenderId,
          projectId: AppConfig.firebaseProjectId,
          storageBucket: AppConfig.firebaseStorageBucket,
        ),
      );

      const channel = AndroidNotificationChannel(
        'new_reports',
        'Yeni İhbarlar',
        description: 'Kampüste yeni bir sürdürülebilirlik ihbarı açıldığında.',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('notification_icon'),
        ),
      );

      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);

      FirebaseMessaging.onMessageOpenedApp.listen((_) {
        openRequests.value++;
      });

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        Timer(const Duration(milliseconds: 900), () {
          openRequests.value++;
        });
      }

      FirebaseMessaging.onMessage.listen((message) {
        // The in-app realtime banner handles foreground announcements.
        debugPrint('FCM foreground: ${message.notification?.title}');
      });

      _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh
          .listen((token) => _saveToken(token));
    } catch (error) {
      debugPrint('PushService.initialize failed: $error');
    }
  }

  static Future<void> registerForUser() async {
    if (!supported || _registered) return;
    _registered = true;

    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();

      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );

      await FirebaseMessaging.instance.subscribeToTopic('all_users');

      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _saveToken(token);
    } catch (error) {
      debugPrint('PushService.registerForUser failed: $error');
    }
  }

  static Future<void> signOutCleanup() async {
    if (!supported) return;
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic('all_users');
      await _tokenSubscription?.cancel();
      _tokenSubscription = null;
      _registered = false;
    } catch (_) {}
  }

  static Future<void> _saveToken(String token) async {
    final userId = SupabaseService.userId;
    if (userId == null) return;
    try {
      await SupabaseService.client.from('device_tokens').upsert(
        {
          'user_id': userId,
          'token': token,
          'platform': defaultTargetPlatform.name,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'token',
      );
    } catch (error) {
      debugPrint('device token save failed: $error');
    }
  }

  static Future<void> showLocal({
    required String title,
    required String body,
  }) async {
    if (!supported) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'new_reports',
        'Yeni İhbarlar',
        channelDescription:
            'Kampüste yeni bir sürdürülebilirlik ihbarı açıldığında.',
        importance: Importance.high,
        priority: Priority.high,
        icon: 'notification_icon',
        color: AppColors.brand,
        styleInformation: BigTextStyleInformation(''),
      ),
    );
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  // The system displays the notification payload while the app is in the
  // background; nothing else is required here.
}
