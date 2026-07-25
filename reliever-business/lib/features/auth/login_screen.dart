import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/phone_validation.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/dev_otp_banner.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  bool _otpSent = false;
  bool _isSubmitting = false;
  String? _devOtp;
  String? _otpMessage;
  String? _error;
  String? _phoneFieldError;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;

    final phoneError = PhoneValidation.validate(_phoneController.text);
    if (!_otpSent && phoneError != null) {
      setState(() {
        _phoneFieldError = phoneError;
        _error = null;
      });
      return;
    }

    final phone = PhoneValidation.normalize(_phoneController.text);

    setState(() {
      _isSubmitting = true;
      _error = null;
      _phoneFieldError = null;
    });
    clearApiErrors(context);

    try {
      if (!_otpSent) {
        final result = await appState.requestOtp(
          phone,
          intent: AuthIntent.login,
        );
        if (!mounted) return;
        setState(() {
          _otpSent = true;
          _phoneController.text = phone;
          _devOtp = result.devOtp;
          _otpMessage = result.message;
          if (result.devOtp != null) {
            _otpController.text = result.devOtp!;
          }
        });
        return;
      }

      await appState.verifyOtp(phone, _otpController.text.trim());
      if (!mounted) return;
      if (appState.onboardingComplete) {
        context.go(AppRoutes.home);
      } else {
        context.go('${AppRoutes.signup}?step=business');
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.displayMessage);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Unexpected error');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (appState.isBootstrapping) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Sign in'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.welcome),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in to request emergency cover at your business.',
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                AuthErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                enabled: !_otpSent,
                inputFormatters: PhoneValidation.inputFormatters(),
                onChanged: (_) {
                  if (_error != null || _phoneFieldError != null) {
                    setState(() {
                      _error = null;
                      _phoneFieldError = null;
                    });
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Phone number',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  hintText: '+919876543210',
                  helperText: 'Use country code, e.g. +91 then 10-digit mobile',
                  errorText: _phoneFieldError,
                ),
              ),
              if (_otpSent) ...[
                const SizedBox(height: 16),
                if (_devOtp != null) ...[
                  DevOtpBanner(otp: _devOtp!, message: _otpMessage),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'OTP',
                    prefixIcon: Icon(Icons.lock_outline),
                    hintText: 'Enter 6-digit code',
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSubmitting ? null : _continue,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_otpSent ? 'Verify & continue' : 'Send OTP'),
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => context.go(AppRoutes.signup),
                  child: const Text("Don't have an account? Create one"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
