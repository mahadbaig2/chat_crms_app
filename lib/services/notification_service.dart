import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService {
  // LAZY access — do NOT eagerly call FirebaseMessaging.instance
  // because Firebase may not be initialized yet.
  FirebaseMessaging? _fcm;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final Logger _logger = Logger();

  Future<void> initialize() async {
    try {
      // This will throw if Firebase is not initialized
      _fcm = FirebaseMessaging.instance;

      // Set background handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // Request permissions
      await _fcm!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // Initialize local notifications for foreground
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings();
      const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (details) {
          _logger.i('Notification clicked: ${details.payload}');
        },
      );

      // Listen for foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        _logger.d('Foreground message received: ${message.notification?.title}');
        _showLocalNotification(message);
      });

      // Listen for background message clicks
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        _logger.i('Message clicked while app in background: ${message.data}');
      });

      _logger.i('NotificationService initialized successfully');
    } catch (e) {
      _logger.e('NotificationService initialization failed (Firebase may not be configured): $e');
      // Do not rethrow — the app should still work without notifications
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final android = message.notification?.android;

    if (notification != null && android != null) {
      await _localNotifications.show(
        id: notification.hashCode,
        title: notification.title,
        body: notification.body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'chat_messages',
            'Chat Messages',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: message.data.toString(),
      );
    }
  }

  Future<String?> getToken() async {
    try {
      return await _fcm?.getToken();
    } catch (e) {
      _logger.e('Failed to get FCM token: $e');
      return null;
    }
  }

  /// Registers the current FCM token with the backend for push delivery.
  Future<void> registerWithBackend(Future<void> Function(String token) register) async {
    try {
      final token = await getToken();
      if (token == null || token.isEmpty) return;
      await register(token);
      _logger.i('Push token registered with backend');

      _fcm?.onTokenRefresh.listen((newToken) async {
        try {
          await register(newToken);
          _logger.i('Refreshed push token registered with backend');
        } catch (e) {
          _logger.e('Failed to register refreshed push token: $e');
        }
      });
    } catch (e) {
      _logger.e('Failed to register push token with backend: $e');
    }
  }
}
