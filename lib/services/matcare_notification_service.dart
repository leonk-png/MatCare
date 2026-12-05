import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'clerk_auth_service.dart';
import 'worker_api_client.dart';

final matCareNavigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> matCareFirebaseBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  } catch (_) {
    // Firebase can be intentionally unconfigured in local builds.
  }
}

class MatCareNotificationService {
  MatCareNotificationService._();
  static final instance = MatCareNotificationService._();

  late final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _tapSubscription;
  StreamSubscription<String>? _registrationSubscription;
  String? _installationId;
  bool _registeredForAccount = false;
  Future<void>? _initializeFuture;
  bool _firebaseReady = false;

  bool get isConfigured => _firebaseReady;
  bool get isPlatformSupported => !kIsWeb;

  Future<void> initialize() {
    if (!isPlatformSupported) return Future.value();
    return _initializeFuture ??= _doInitialize();
  }

  Future<void> _doInitialize() async {
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _messaging = FirebaseMessaging.instance;
      _firebaseReady = true;
      FirebaseMessaging.onBackgroundMessage(matCareFirebaseBackgroundHandler);
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings();
      await _local.initialize(
        settings: const InitializationSettings(
          android: androidInit,
          iOS: iosInit,
        ),
        onDidReceiveNotificationResponse: (response) =>
            _navigate(response.payload),
      );
      const channel = AndroidNotificationChannel(
        'matcare_updates',
        'MatCare updates',
        description: 'Appointment and pregnancy education reminders.',
        importance: Importance.high,
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
      _foregroundSubscription = FirebaseMessaging.onMessage.listen(
        _showForeground,
      );
      _tapSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _navigate(message.data['destination']?.toString()),
      );
      _registrationSubscription = _messaging.onRegistered.listen((
        installationId,
      ) {
        _installationId = installationId;
        unawaited(_registerToken(installationId));
      });
      // Auto-init is disabled in native manifests. This sync can only trigger
      // registration when a previous explicit opt-in enabled it.
      unawaited(syncDeviceToken().catchError((_) {}));
      final initial = await _messaging.getInitialMessage();
      if (initial != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _navigate(initial.data['destination']?.toString()),
        );
      }
    } catch (_) {
      _firebaseReady = false;
    }
  }

  Future<AuthorizationStatus> permissionStatus() async {
    if (!_firebaseReady) return AuthorizationStatus.notDetermined;
    return (await _messaging.getNotificationSettings()).authorizationStatus;
  }

  Future<AuthorizationStatus> requestPermission() async {
    if (!_firebaseReady) {
      throw StateError('Firebase is not configured for this build.');
    }
    final existing = await permissionStatus();
    if (existing == AuthorizationStatus.denied ||
        existing == AuthorizationStatus.deniedPermanently) {
      return existing;
    }
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _messaging.setAutoInitEnabled(true);
      await syncDeviceToken();
    }
    return settings.authorizationStatus;
  }

  Future<void> disableAutoInit() async {
    if (!_firebaseReady) return;
    await _messaging.setAutoInitEnabled(false);
  }

  Future<void> syncDeviceToken() async {
    if (!_firebaseReady) return;
    if (!_messaging.isAutoInitEnabled) return;
    final status = await permissionStatus();
    if (status != AuthorizationStatus.authorized &&
        status != AuthorizationStatus.provisional) {
      return;
    }
    if (Platform.isIOS) {
      String? apnsToken;
      for (var attempt = 0; attempt < 10 && apnsToken == null; attempt++) {
        apnsToken = await _messaging.getAPNSToken();
        if (apnsToken == null) {
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
      }
      if (apnsToken == null) {
        throw StateError('Apple push registration is not ready yet.');
      }
    }
    await _messaging.register();
  }

  Future<void> unregisterCurrentDevice() async {
    if (!_firebaseReady || !_registeredForAccount) return;
    final token = _installationId;
    if (token == null) return;
    await _api().post<Object?>('/api/notifications/unregister-device', {
      'token': token,
    }, (data) => data);
    _registeredForAccount = false;
  }

  Future<Map<String, dynamic>> loadPreferences() async =>
      _api().get<Map<String, dynamic>>(
        '/api/notifications/preferences',
        (data) => Map<String, dynamic>.from(data as Map),
      );

  Future<Map<String, dynamic>> savePreferences(
    Map<String, Object?> preferences,
  ) async => _api().put<Map<String, dynamic>>(
    '/api/notifications/preferences',
    preferences,
    (data) => Map<String, dynamic>.from(data as Map),
  );

  Future<void> sendTest() async =>
      _api().post<Object?>('/api/notifications/test', const {}, (data) => data);

  WorkerApiClient _api() =>
      WorkerApiClient(accessToken: ClerkAuthService().accessToken);

  Future<void> _registerToken(String token) async {
    if (!_firebaseReady) return;
    try {
      final preferences = await loadPreferences();
      if (preferences['pushNotificationsEnabled'] != true) return;
      await _api().post<Object?>('/api/notifications/register-device', {
        'token': token,
        'platform': !kIsWeb && Platform.isIOS ? 'ios' : 'android',
      }, (data) => data);
      _registeredForAccount = true;
    } catch (_) {
      // The next app launch or token refresh retries. Never log or persist raw tokens here.
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'matcare_updates',
        'MatCare updates',
        channelDescription: 'Appointment and pregnancy education reminders.',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
    await _local.show(
      id: (message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch) &
          0x7FFFFFFF,
      title: notification.title ?? 'MatCare',
      body: notification.body ?? 'Your MatCare reminder is ready.',
      notificationDetails: details,
      payload: message.data['destination']?.toString(),
    );
  }

  void _navigate(String? destination) {
    const routes = <String, String>{
      'appointments': '/health',
      'education': '/journey',
      'milestones': '/journey',
      'general': '/home',
      'settings': '/settings',
    };
    final route = routes[destination];
    if (route != null) matCareNavigatorKey.currentState?.pushNamed(route);
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _tapSubscription?.cancel();
    await _registrationSubscription?.cancel();
  }
}
