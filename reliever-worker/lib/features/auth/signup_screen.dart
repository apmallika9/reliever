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

/// Worker signup: name + phone → OTP, then onboarding wizard.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  int _step = 0;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  bool _isSubmitting = false;
  String? _devOtp;
  String? _otpMessage;
  String? _error;
  String? _phoneFieldError;

  @override
  void initState() {
    super.initState();
    final pendingName = appState.pendingFullName;
    if (pendingName != null && pendingName.isNotEmpty) {
      _nameController.text = pendingName;
    }
    final phone = appState.phone;
    if (phone != null && phone.isNotEmpty) {
      _phoneController.text = phone;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;

    if (_step == 0) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        setState(() => _error = 'Please enter your name');
        return;
      }
      final phoneError = PhoneValidation.validate(_phoneController.text);
      if (phoneError != null) {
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
        appState.setPendingFullName(name);
        final result =
            await appState.requestOtp(phone, intent: AuthIntent.signup);
        if (!mounted) return;
        setState(() {
          _step = 1;
          _phoneController.text = phone;
          _devOtp = result.devOtp;
          _otpMessage = result.message;
          if (result.devOtp != null) {
            _otpController.text = result.devOtp!;
          }
        });
      } on ApiException catch (error) {
        if (mounted) setState(() => _error = error.displayMessage);
      } catch (_) {
        if (mounted) setState(() => _error = 'Unexpected error');
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await appState.verifyOtp(
        PhoneValidation.normalize(_phoneController.text),
        _otpController.text.trim(),
      );
      if (!mounted) return;
      if (appState.onboardingComplete) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account already exists. Signed you in.'),
          ),
        );
        context.go(AppRoutes.home);
        return;
      }
      context.go(AppRoutes.onboarding);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } catch (_) {
      if (mounted) {
        showApiError(context, ApiException.network('Unexpected error'));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _goBack() {
    if (_step > 0) {
      setState(() => _step -= 1);
      return;
    }
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_step + 1) / 2;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_step == 0 ? 'Create account' : 'Verify phone'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goBack,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                color: AppColors.primary,
              ),
              const SizedBox(height: 8),
              Text(
                'Step ${_step + 1} of 2',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: _step == 0 ? _buildNamePhone() : _buildOtp(),
                ),
              ),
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
                      : Text(_step == 0 ? 'Send OTP' : 'Verify & continue'),
                ),
              ),
              if (_step == 0) ...[
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('Already have an account? Sign in'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNamePhone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tell us about you',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'We will verify your phone, then set up your work profile.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        if (_error != null) ...[
          AuthErrorBanner(message: _error!),
          const SizedBox(height: 16),
        ],
        TextField(
          controller: _nameController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Full name',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _phoneController,
          keyboardType: TextInputType.phone,
          inputFormatters: PhoneValidation.inputFormatters(),
          onChanged: (_) {
            if (_phoneFieldError != null || _error != null) {
              setState(() {
                _phoneFieldError = null;
                _error = null;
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
      ],
    );
  }

  Widget _buildOtp() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Enter the OTP',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Code sent to ${_phoneController.text.trim()}',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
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
    );
  }
}
