import 'package:shared_preferences/shared_preferences.dart';

/// Session storage via SharedPreferences (reliable on Flutter web).
class TokenStorage {
  TokenStorage();

  TokenStorage.memory() : _memory = <String, String>{};

  static const _accessTokenKey = 'reliever_worker_access_token';
  static const _onboardingCompleteKey = 'reliever_worker_onboarding_complete';
  static const _phoneKey = 'reliever_worker_phone';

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

  Future<void> setOnboardingComplete(bool value) =>
      write(_onboardingCompleteKey, value.toString());

  Future<void> clear() async {
    if (_memory != null) {
      _memory!.clear();
      return;
    }
    final prefs = await _ensurePrefs();
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_onboardingCompleteKey);
    await prefs.remove(_phoneKey);
  }

  Future<void> write(String key, String value) async {
    if (_memory != null) {
      _memory![key] = value;
      return;
    }
    final prefs = await _ensurePrefs();
    await prefs.setString(key, value);
  }

  Future<String?> read(String key) async {
    if (_memory != null) {
      return _memory![key];
    }
    final prefs = await _ensurePrefs();
    return prefs.getString(key);
  }

  Future<SharedPreferences> _ensurePrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }
}
