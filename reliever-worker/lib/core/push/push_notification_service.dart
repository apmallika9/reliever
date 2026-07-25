import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/worker_repository.dart';
import '../network/api_exception.dart';
import '../router/app_router.dart';

const _tokenPrefsKey = 'fcm_device_token';

enum PushStatus {
  /// Chrome / iOS / desktop — FCM not wired in this MVP.
  unsupported,

  /// Firebase failed (usually missing google-services.json).
  unavailable,

  /// Ready to ask the user for permission.
  needsPermission,

  /// System permission denied / permanently denied.
  denied,

  /// Permission granted and token sync attempted.
  enabled,
}

/// Handles FCM on Android. No-ops on web / when Firebase is not configured.
class PushNotificationService extends ChangeNotifier {
  PushNotificationService(this._workerRepository);

  final WorkerRepository _workerRepository;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  bool _firebaseReady = false;
  PushStatus _status = PushStatus.unsupported;
  String? _pendingShiftId;

  PushStatus get status => _status;

  String get statusLabel => switch (_status) {
        PushStatus.unsupported =>
          'Job alerts need the Android app (not available in Chrome)',
        PushStatus.unavailable =>
          'Push not configured — add google-services.json from Firebase',
        PushStatus.needsPermission =>
          'Tap Enable to allow shift notifications',
        PushStatus.denied =>
          'Notifications blocked — enable them in Android Settings',
        PushStatus.enabled => 'Shift alerts are on',
      };

  Future<void> initialize() async {
    if (kIsWeb || (!_isAndroid)) {
      _status = PushStatus.unsupported;
      notifyListeners();
      return;
    }

    try {
      await Firebase.initializeApp();
    } catch (error) {
      debugPrint('Firebase init skipped: $error');
      _status = PushStatus.unavailable;
      notifyListeners();
      return;
    }

    _firebaseReady = true;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    final messaging = FirebaseMessaging.instance;
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _foregroundSub ??= FirebaseMessaging.onMessage.listen(_showForegroundSnack);
    _openedSub ??= FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);

    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      _queueShiftNavigation(initial);
    }

    _tokenRefreshSub ??= messaging.onTokenRefresh.listen((token) async {
      await _persistAndRegister(token);
    });

    await refreshStatus();
  }

  /// Navigate to a job opened from a notification after auth bootstrap completes.
  Future<void> consumePendingNavigation() async {
    final shiftId = _pendingShiftId;
    if (shiftId == null || shiftId.isEmpty) return;
    _pendingShiftId = null;
    _goToJob(shiftId);
  }

  Future<void> refreshStatus() async {
    if (!_firebaseReady) {
      if (_status != PushStatus.unsupported && _status != PushStatus.unavailable) {
        _status = PushStatus.unavailable;
        notifyListeners();
      }
      return;
    }

    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        _status = PushStatus.enabled;
      case AuthorizationStatus.denied:
        _status = PushStatus.denied;
      case AuthorizationStatus.notDetermined:
        _status = PushStatus.needsPermission;
    }
    notifyListeners();
  }

  /// Shows the system notification permission dialog (Android 13+), then registers the FCM token.
  Future<PushStatus> enableNotifications() async {
    if (kIsWeb || !_isAndroid) {
      _status = PushStatus.unsupported;
      notifyListeners();
      return _status;
    }
    if (!_firebaseReady) {
      await initialize();
      if (!_firebaseReady) {
        return _status;
      }
    }

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      _status = PushStatus.enabled;
      notifyListeners();
      await syncTokenIfAuthenticated();
    } else if (settings.authorizationStatus == AuthorizationStatus.denied) {
      _status = PushStatus.denied;
      notifyListeners();
    } else {
      _status = PushStatus.needsPermission;
      notifyListeners();
    }
    return _status;
  }

  Future<void> syncTokenIfAuthenticated() async {
    if (!_firebaseReady) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      await _persistAndRegister(token);
      if (_status != PushStatus.enabled) {
        _status = PushStatus.enabled;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('FCM token sync skipped: $error');
    }
  }

  Future<void> unregisterOnLogout() async {
    if (!_firebaseReady) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenPrefsKey);
      if (token != null && token.isNotEmpty) {
        try {
          await _workerRepository.unregisterDeviceToken(token);
        } on ApiException catch (_) {
          // Best-effort on logout.
        }
        await prefs.remove(_tokenPrefsKey);
      }
      await FirebaseMessaging.instance.deleteToken();
    } catch (error) {
      debugPrint('FCM unregister skipped: $error');
    }
  }

  Future<void> _persistAndRegister(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenPrefsKey, token);
    try {
      await _workerRepository.registerDeviceToken(token, platform: 'ANDROID');
    } on ApiException catch (error) {
      debugPrint('FCM register failed: ${error.displayMessage}');
    }
  }

  void _showForegroundSnack(RemoteMessage message) {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final title = message.notification?.title ?? 'New shift';
    final body = message.notification?.body ?? '';
    final shiftId = message.data['shiftId'];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        action: shiftId == null || shiftId.isEmpty
            ? null
            : SnackBarAction(
                label: 'Open',
                onPressed: () => _goToJob(shiftId),
              ),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  void _openFromMessage(RemoteMessage message) {
    _queueShiftNavigation(message);
  }

  void _queueShiftNavigation(RemoteMessage message) {
    final shiftId = message.data['shiftId'];
    if (shiftId == null || shiftId.isEmpty) return;
    _pendingShiftId = shiftId;
    _goToJob(shiftId);
  }

  void _goToJob(String shiftId) {
    final routerContext = rootNavigatorKey.currentContext;
    if (routerContext == null) {
      _pendingShiftId = shiftId;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = rootNavigatorKey.currentContext;
      if (ctx == null) {
        _pendingShiftId = shiftId;
        return;
      }
      GoRouter.of(ctx).go('/');
      GoRouter.of(ctx).push('/incoming/$shiftId');
    });
  }

  Future<void> disposeSubscriptions() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedSub?.cancel();
  }

  static bool get _isAndroid {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid;
    } catch (_) {
      return defaultTargetPlatform == TargetPlatform.android;
    }
  }
}

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}
