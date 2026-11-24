import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/home_repository.dart';
import '../network/api_exception.dart';
import '../router/app_router.dart';

const _tokenPrefsKey = 'reliever_home_fcm_token';

typedef RequestActivityCallback = Future<void> Function(String requestId);

enum PushStatus {
  unsupported,
  unavailable,
  needsPermission,
  denied,
  enabled,
}

class PushNotificationService extends ChangeNotifier {
  PushNotificationService(
    this._homeRepository, {
    RequestActivityCallback? onRequestActivity,
  }) : _onRequestActivity = onRequestActivity;

  final HomeRepository _homeRepository;
  final RequestActivityCallback? _onRequestActivity;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  bool _firebaseReady = false;
  PushStatus _status = PushStatus.unsupported;
  String? _pendingRequestId;

  PushStatus get status => _status;

  String get statusLabel => switch (_status) {
        PushStatus.unsupported =>
          'Request alerts need the Android app (not available in Chrome)',
        PushStatus.unavailable =>
          'Push not configured — add google-services.json from Firebase',
        PushStatus.needsPermission =>
          'Tap Enable to allow request notifications',
        PushStatus.denied =>
          'Notifications blocked — enable them in Android Settings',
        PushStatus.enabled => 'Request alerts are on',
      };

  Future<void> initialize() async {
    if (kIsWeb || !_isAndroid) {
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
    _openedSub ??=
        FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);

    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      _queueRequestNavigation(initial);
    }

    _tokenRefreshSub ??= messaging.onTokenRefresh.listen((token) async {
      await _persistAndRegister(token);
    });

    await refreshStatus();
  }

  Future<void> consumePendingNavigation() async {
    final requestId = _pendingRequestId;
    if (requestId == null || requestId.isEmpty) return;
    _pendingRequestId = null;
    _goToNearby(requestId);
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
          await _homeRepository.unregisterDeviceToken(token);
        } on ApiException catch (_) {}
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
      await _homeRepository.registerDeviceToken(token, platform: 'ANDROID');
    } on ApiException catch (error) {
      debugPrint('FCM register failed: ${error.displayMessage}');
    }
  }

  void _showForegroundSnack(RemoteMessage message) {
    unawaited(_notifyRequestActivity(message));
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final title = message.notification?.title ?? 'Request update';
    final body = message.notification?.body ?? '';
    final requestId = message.data['shiftId'];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(body.isEmpty ? title : '$title\n$body'),
        action: requestId == null || requestId.isEmpty
            ? null
            : SnackBarAction(
                label: 'View',
                onPressed: () => _goToNearby(requestId),
              ),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  void _openFromMessage(RemoteMessage message) {
    unawaited(_notifyRequestActivity(message));
    _queueRequestNavigation(message);
  }

  Future<void> _notifyRequestActivity(RemoteMessage message) async {
    final requestId = message.data['shiftId'];
    if (requestId == null || requestId.isEmpty) return;
    await _onRequestActivity?.call(requestId);
  }

  void _queueRequestNavigation(RemoteMessage message) {
    final requestId = message.data['shiftId'];
    if (requestId == null || requestId.isEmpty) return;
    _pendingRequestId = requestId;
    _goToNearby(requestId);
  }

  void _goToNearby(String requestId) {
    final routerContext = rootNavigatorKey.currentContext;
    if (routerContext == null) {
      _pendingRequestId = requestId;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = rootNavigatorKey.currentContext;
      if (ctx == null) {
        _pendingRequestId = requestId;
        return;
      }
      GoRouter.of(ctx).go('/');
      GoRouter.of(ctx).push('/nearby-workers');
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
