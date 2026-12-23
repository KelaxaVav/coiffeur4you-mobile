import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'firestore_service.dart';

const String bookingNotificationChannelId = 'coiffeur4you_bookings';
const String bookingNotificationChannelName = 'Buchungen / Bookings';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background messages with a `notification` payload are displayed natively
  // by Android & iOS. Keep this handler lightweight.
  debugPrint('[FCM Background] ${message.messageId} data=${message.data}');
}

class PushNotificationService {
  PushNotificationService({
    required this.firestoreService,
    required this.onBookingTapped,
  });

  final FirestoreService firestoreService;
  final void Function(String bookingId, String? dateKey) onBookingTapped;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;

  String? _currentToken;
  bool _initialized = false;

  String? get currentToken => _currentToken;

  Future<bool> initializeAndRegister({
    required String ownerUid,
    required String locale,
  }) async {
    if (kIsWeb) return false;

    final messaging = FirebaseMessaging.instance;

    // 1. Request native notification permissions (iOS prompt + Android 13+)
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final granted =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    // Show banners even while app is in foreground on iOS
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Initialize flutter_local_notifications (v23 named-args API)
    if (!_initialized) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: iosInit,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            final parts = payload.split('|');
            onBookingTapped(parts[0], parts.length > 1 ? parts[1] : null);
          }
        },
      );

      // Ensure Android notification channel matches Next.js `channelId`
      const channel = AndroidNotificationChannel(
        bookingNotificationChannelId,
        bookingNotificationChannelName,
        description: 'Instant alerts for new, rescheduled, and cancelled salon bookings.',
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      // Foreground FCM listener -> show heads-up local notification on Android
      _foregroundSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Background tap listener
      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleTapMessage);

      // Terminated-state tap check
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        _handleTapMessage(initialMsg);
      }

      _initialized = true;
    }

    if (!granted) return false;

    // 3. Fetch & persist standard FCM registration token to Firestore `owner_devices`
    // Standard FCM tokens work directly with firebase-admin `sendEachForMulticast`
    // without enabling opt-in FID mode.
    // ignore: deprecated_member_use
    final token = await messaging.getToken();
    if (token != null && token.length >= 10) {
      _currentToken = token;
      await _saveToken(token: token, ownerUid: ownerUid, locale: locale);
    }

    await _tokenRefreshSub?.cancel();
    // ignore: deprecated_member_use
    _tokenRefreshSub = messaging.onTokenRefresh.listen((newToken) async {
      if (newToken.length < 10) return;
      final oldToken = _currentToken;
      _currentToken = newToken;
      await _saveToken(token: newToken, ownerUid: ownerUid, locale: locale);
      if (oldToken != null && oldToken != newToken) {
        try {
          await firestoreService.unregisterOwnerDevice(oldToken);
        } catch (_) {}
      }
    });

    return true;
  }

  Future<void> updateDeviceLocale({
    required String ownerUid,
    required String locale,
  }) async {
    final token = _currentToken;
    if (token == null || token.length < 10) return;
    await _saveToken(token: token, ownerUid: ownerUid, locale: locale);
  }

  Future<void> unregisterOnSignOut() async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    final token = _currentToken;
    _currentToken = null;
    if (token != null && token.isNotEmpty) {
      try {
        await firestoreService.unregisterOwnerDevice(token);
      } catch (_) {}
    }
  }

  Future<void> _saveToken({
    required String token,
    required String ownerUid,
    required String locale,
  }) async {
    final platform = Platform.isIOS ? 'ios' : 'android';
    final deviceLabel = Platform.isIOS ? 'iPhone / iPad' : 'Android Device';
    await firestoreService.registerOwnerDevice(
      token: token,
      platform: platform,
      ownerUid: ownerUid,
      locale: locale,
      deviceName: deviceLabel,
    );
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notif = message.notification;
    if (notif == null) return;

    // On Android, FCM does not show system banners in foreground automatically
    if (!Platform.isAndroid) return;

    final bookingId = (message.data['bookingId'] as String?) ?? '';
    final dateKey = (message.data['dateKey'] as String?) ?? '';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        bookingNotificationChannelId,
        bookingNotificationChannelName,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: notif.title,
      body: notif.body,
      notificationDetails: details,
      payload: bookingId.isNotEmpty ? '$bookingId|$dateKey' : null,
    );
  }

  void _handleTapMessage(RemoteMessage message) {
    final bookingId = message.data['bookingId'] as String?;
    final dateKey = message.data['dateKey'] as String?;
    if (bookingId != null && bookingId.isNotEmpty) {
      onBookingTapped(bookingId, dateKey);
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _foregroundSub?.cancel();
    _openedAppSub?.cancel();
  }
}
