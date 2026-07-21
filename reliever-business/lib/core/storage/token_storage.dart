import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// JWT/session storage. Uses SharedPreferences on web (secure storage often
/// hangs in Chrome), and flutter_secure_storage on mobile/desktop.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _secure = storage ?? const FlutterSecureStorage(),
        _useWebPrefs = kIsWeb;

  TokenStorage.memory()
      : _secure = null,
        _useWebPrefs = false,
        _memory = <String, String>{};

  static const _accessTokenKey = 'reliever_business_access_token';
  static const _onboardingCompleteKey = 'reliever_business_onboarding_complete';
  static const _phoneKey = 'reliever_business_phone';

  final FlutterSecureStorage? _secure;
  final bool _useWebPrefs;
  Map<String, String>? _memory;
  SharedPreferences? _prefs;

  Future<void> saveSession({
    required String accessToken,
    required bool onboardingComplete,
    String? phone,
  }) async {
    await write(_accessTokenKey, accessToken);
    await write(_onboardingCompleteKey, onboardingComplete.toString());
    if (phone != null && phone.isNotEmpty) {
      await write(_phoneKey, phone);
    }
  }

  Future<String?> getAccessToken() => read(_accessTokenKey);

  Future<String?> getPhone() => read(_phoneKey);

  Future<bool> isOnboardingComplete() async {
    final value = await read(_onboardingCompleteKey);
    return value == 'true';
  }

  Future<void> setOnboardingComplete(bool value) {
    return write(_onboardingCompleteKey, value.toString());
  }

  Future<void> clear() async {
    await delete(_accessTokenKey);
    await delete(_onboardingCompleteKey);
    await delete(_phoneKey);
  }

  Future<void> write(String key, String value) async {
    if (_memory != null) {
      _memory![key] = value;
      return;
    }
    if (_useWebPrefs) {
      final prefs = await _webPrefs();
      await prefs.setString(key, value);
      return;
    }
    await _secure!.write(key: key, value: value).timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
  }

  Future<String?> read(String key) async {
    if (_memory != null) {
      return _memory![key];
    }
    if (_useWebPrefs) {
      final prefs = await _webPrefs();
      return prefs.getString(key);
    }
    try {
      return await _secure!.read(key: key).timeout(const Duration(seconds: 3));
    } catch (_) {
      return null;
    }
  }

  Future<void> delete(String key) async {
    if (_memory != null) {
      _memory!.remove(key);
      return;
    }
    if (_useWebPrefs) {
      final prefs = await _webPrefs();
      await prefs.remove(key);
      return;
    }
    try {
      await _secure!.delete(key: key).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  Future<SharedPreferences> _webPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }
}
