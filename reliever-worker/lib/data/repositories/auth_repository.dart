import '../../core/network/api_client.dart';
import '../mappers/domain_mappers.dart';

enum AuthIntent { login, signup }

class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<OtpRequestResult> requestOtp(
    String phone, {
    AuthIntent intent = AuthIntent.signup,
  }) async {
    final json = await _apiClient.post(
      '/auth/otp/request',
      body: {
        'phone': normalizePhone(phone),
        'role': 'WORKER',
        'intent': intent == AuthIntent.login ? 'LOGIN' : 'SIGNUP',
      },
    );
    return OtpRequestResult(
      message: json['message'] as String? ?? 'OTP sent',
      devOtp: json['devOtp'] as String?,
      deliveryMode: json['deliveryMode'] as String?,
    );
  }

  Future<AuthSession> verifyOtp(String phone, String otp) async {
    final json = await _apiClient.post(
      '/auth/otp/verify',
      body: {
        'phone': normalizePhone(phone),
        'otp': otp,
      },
    );
    return AuthSession(
      accessToken: json['accessToken'] as String,
      expiresInSeconds: json['expiresInSeconds'] as int? ?? 3600,
      onboardingComplete: json['onboardingComplete'] as bool? ?? false,
    );
  }

  Future<void> signOut() => _apiClient.tokenStorage.clear();
}

class OtpRequestResult {
  const OtpRequestResult({
    required this.message,
    this.devOtp,
    this.deliveryMode,
  });

  final String message;
  final String? devOtp;
  final String? deliveryMode;
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.expiresInSeconds,
    required this.onboardingComplete,
  });

  final String accessToken;
  final int expiresInSeconds;
  final bool onboardingComplete;
}
