import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/validation/phone_validation.dart';
import '../../models/models.dart';
import '../../widgets/place_search_field.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/dev_otp_banner.dart';

/// Continuous owner signup: name+phone → OTP → business setup.
///
/// Use [initialStep] = 2 when a signed-in owner still needs business setup.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.initialStep = 0});

  /// 0 = owner details, 1 = OTP, 2 = business details
  final int initialStep;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late int _step;
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _localityController = TextEditingController();
  BusinessType _businessType = BusinessType.grocery;
  double? _latitude;
  double? _longitude;
  bool _isSubmitting = false;
  String? _devOtp;
  String? _otpMessage;
  String? _error;
  String? _phoneFieldError;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep.clamp(0, 2);
    final pendingName = appState.pendingOwnerName;
    if (pendingName != null && pendingName.isNotEmpty) {
      _ownerNameController.text = pendingName;
    }
    final phone = appState.phone;
    if (phone != null && phone.isNotEmpty) {
      _phoneController.text = phone;
    }
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    _businessNameController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    super.dispose();
  }

  String get _stepTitle {
    switch (_step) {
      case 0:
        return 'Create account';
      case 1:
        return 'Verify phone';
      default:
        return 'Set up your business';
    }
  }

  Future<void> _continue() async {
    if (_isSubmitting) return;

    if (_step == 0) {
      final name = _ownerNameController.text.trim();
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
        appState.setPendingOwnerName(name);
        final result = await appState.requestOtp(phone, intent: AuthIntent.signup);
        if (!mounted) return;
        setState(() {
          _step = 1;
          _error = null;
          _phoneController.text = phone;
          _devOtp = result.devOtp;
          _otpMessage = result.message;
          if (result.devOtp != null) {
            _otpController.text = result.devOtp!;
          }
        });
      } on ApiException catch (error) {
        if (mounted) {
          setState(() => _error = error.displayMessage);
        }
      } catch (_) {
        if (mounted) {
          setState(() => _error = 'Unexpected error');
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
      return;
    }

    if (_step == 1) {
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
        setState(() => _step = 2);
      } on ApiException catch (error) {
        if (mounted) showApiError(context, error);
      } catch (_) {
        if (mounted) {
          showApiError(context, ApiException.network('Unexpected error'));
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
      return;
    }

    final businessName = _businessNameController.text.trim();
    final address = _addressController.text.trim();
    final locality = _localityController.text.trim();
    final ownerName = _ownerNameController.text.trim().isNotEmpty
        ? _ownerNameController.text.trim()
        : (appState.pendingOwnerName ?? 'Owner');

    if (businessName.isEmpty || address.isEmpty || locality.isEmpty) {
      showApiError(
        context,
        ApiException.network('Please fill in all business details'),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await appState.completeOnboarding(
        ownerName: ownerName,
        businessName: businessName,
        businessType: _businessType,
        addressLine: address,
        locality: locality,
        latitude: _latitude,
        longitude: _longitude,
      );
      if (mounted) context.go(AppRoutes.home);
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

  Future<void> _goBack() async {
    if (_step == 2 && appState.isAuthenticated) {
      await appState.signOut();
      if (!mounted) return;
      context.go(AppRoutes.welcome);
      return;
    }
    if (_step > 0 && _step < 2) {
      setState(() => _step -= 1);
      return;
    }
    context.go(AppRoutes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_step + 1) / 3;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_stepTitle),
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
                'Step ${_step + 1} of 3',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: SingleChildScrollView(
                  child: _buildStepBody(),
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
                      : Text(_ctaLabel),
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

  String get _ctaLabel {
    switch (_step) {
      case 0:
        return 'Send OTP';
      case 1:
        return 'Verify & continue';
      default:
        return 'Finish setup';
    }
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tell us about you',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'We will verify your phone, then set up your business.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            if (_error != null) ...[
              AuthErrorBanner(message: _error!),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _ownerNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Owner name',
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
      case 1:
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
              decoration: const InputDecoration(
                labelText: 'OTP',
                prefixIcon: Icon(Icons.lock_outline),
                hintText: 'Enter 6-digit code',
              ),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your business details',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nearby workers are alerted when you need cover in ~30 minutes.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _businessNameController,
              decoration: const InputDecoration(
                labelText: 'Business name',
                prefixIcon: Icon(Icons.store_outlined),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<BusinessType>(
              initialValue: _businessType,
              decoration: const InputDecoration(
                labelText: 'Business type',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: BusinessType.values
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(type.label),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _businessType = value);
              },
            ),
            const SizedBox(height: 16),
            PlaceSearchField(
              placesRepository: appState.placesRepository,
              controller: _addressController,
              labelText: 'Business address',
              helperText: _latitude != null && _longitude != null
                  ? 'Pinned (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})'
                  : 'Pick a Google suggestion to pin coordinates',
              onManualEdit: () {
                setState(() {
                  _latitude = null;
                  _longitude = null;
                });
              },
              onPlaceSelected: (place) {
                setState(() {
                  _localityController.text = place.locality;
                  _latitude = place.latitude;
                  _longitude = place.longitude;
                });
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _localityController,
              decoration: const InputDecoration(
                labelText: 'Locality',
                prefixIcon: Icon(Icons.map_outlined),
              ),
            ),
          ],
        );
    }
  }
}
