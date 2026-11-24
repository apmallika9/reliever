import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/phone_validation.dart';
import '../../data/repositories/auth_repository.dart';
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
    clearApiErrors(context);
    setState(() {
      _error = null;
      _phoneFieldError = null;
      _isSubmitting = true;
    });
    try {
      if (!_otpSent) {
        final phoneError = PhoneValidation.validate(_phoneController.text);
        if (phoneError != null) {
          setState(() => _phoneFieldError = phoneError);
          return;
        }
        final phone = PhoneValidation.normalize(_phoneController.text);
        final result =
            await appState.requestOtp(phone, intent: AuthIntent.login);
        setState(() {
          _otpSent = true;
          _devOtp = result.devOtp;
          _otpMessage = result.message;
          if (result.devOtp != null) {
            _otpController.text = result.devOtp!;
          }
        });
      } else {
        final otp = _otpController.text.trim();
        if (otp.length != 6) {
          setState(() => _error = 'Enter the 6-digit OTP');
          return;
        }
        final phone = PhoneValidation.normalize(_phoneController.text);
        await appState.verifyOtp(phone, otp);
        if (!mounted) return;
        clearApiErrors(context);
        if (appState.onboardingComplete) {
          context.go(AppRoutes.home);
        } else {
          context.go('${AppRoutes.signup}?step=home');
        }
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.displayMessage);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Something went wrong');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            clearApiErrors(context);
            context.go(AppRoutes.welcome);
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Sign in',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in to request help for your home.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          if (_error != null) ...[
            AuthErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            enabled: !_otpSent,
            decoration: InputDecoration(
              labelText: 'Phone',
              errorText: _phoneFieldError,
            ),
          ),
          if (_otpSent) ...[
            const SizedBox(height: 12),
            if (_devOtp != null) ...[
              DevOtpBanner(otp: _devOtp!, message: _otpMessage),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _otpController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(labelText: 'OTP'),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSubmitting ? null : _continue,
            child: Text(_otpSent ? 'Verify & continue' : 'Send OTP'),
          ),
          TextButton(
            onPressed: () {
              clearApiErrors(context);
              context.go(AppRoutes.signup);
            },
            child: const Text('Create an account'),
          ),
        ],
      ),
    );
  }
}
