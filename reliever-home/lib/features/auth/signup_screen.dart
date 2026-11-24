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
import '../../widgets/place_search_field.dart';
import 'widgets/auth_error_banner.dart';
import 'widgets/dev_otp_banner.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key, this.initialStep = 0});

  final int initialStep;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  late int _step;
  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91');
  final _otpController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _localityController = TextEditingController();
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
    _displayNameController.dispose();
    _addressController.dispose();
    _localityController.dispose();
    super.dispose();
  }

  String get _stepTitle => switch (_step) {
        0 => 'Create account',
        1 => 'Verify phone',
        _ => 'Set up your home',
      };

  Future<void> _continue() async {
    if (_isSubmitting) return;
    clearApiErrors(context);
    setState(() {
      _error = null;
      _phoneFieldError = null;
      _isSubmitting = true;
    });
    try {
      if (_step == 0) {
        final name = _ownerNameController.text.trim();
        if (name.isEmpty) {
          setState(() => _error = 'Please enter your name');
          return;
        }
        final phoneError = PhoneValidation.validate(_phoneController.text);
        if (phoneError != null) {
          setState(() => _phoneFieldError = phoneError);
          return;
        }
        final phone = PhoneValidation.normalize(_phoneController.text);
        appState.setPendingOwnerName(name);
        final result =
            await appState.requestOtp(phone, intent: AuthIntent.signup);
        if (!mounted) return;
        clearApiErrors(context);
        setState(() {
          _step = 1;
          _devOtp = result.devOtp;
          _otpMessage = result.message;
          if (result.devOtp != null) {
            _otpController.text = result.devOtp!;
          }
        });
      } else if (_step == 1) {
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
          setState(() => _step = 2);
        }
      } else {
        final fullName = _ownerNameController.text.trim();
        final displayName = _displayNameController.text.trim();
        final address = _addressController.text.trim();
        final locality = _localityController.text.trim();
        if (displayName.isEmpty || address.isEmpty || locality.isEmpty) {
          setState(() => _error = 'Please fill in all home details');
          return;
        }
        if (_latitude == null || _longitude == null) {
          setState(
            () => _error =
                'Pick a Google Maps suggestion so we can pin your home location',
          );
          return;
        }
        await appState.completeOnboarding(
          fullName: fullName.isEmpty ? displayName : fullName,
          displayName: displayName,
          addressLine: address,
          locality: locality,
          latitude: _latitude,
          longitude: _longitude,
        );
        if (mounted) {
          clearApiErrors(context);
          context.go(AppRoutes.home);
        }
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() => _error = error.displayMessage);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_stepTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            clearApiErrors(context);
            if (_step > 0 && _step < 2) {
              setState(() {
                _error = null;
                _step -= 1;
              });
            } else {
              context.go(AppRoutes.welcome);
            }
          },
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (_error != null) ...[
            AuthErrorBanner(message: _error!),
            const SizedBox(height: 12),
          ],
          if (_step == 0) ...[
            Text(
              'We will verify your phone, then set up your home address.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _ownerNameController,
              decoration: const InputDecoration(labelText: 'Your name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Phone',
                errorText: _phoneFieldError,
              ),
            ),
          ] else if (_step == 1) ...[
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
          ] else ...[
            Text(
              'Where should workers come?',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _displayNameController,
              decoration: const InputDecoration(
                labelText: 'Home label',
                hintText: 'e.g. Whitefield apartment',
              ),
            ),
            const SizedBox(height: 12),
            PlaceSearchField(
              placesRepository: appState.placesRepository,
              controller: _addressController,
              labelText: 'Home address',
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
            const SizedBox(height: 12),
            TextField(
              controller: _localityController,
              decoration: const InputDecoration(
                labelText: 'Locality',
                prefixIcon: Icon(Icons.map_outlined),
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _isSubmitting ? null : _continue,
            child: Text(_step == 2 ? 'Finish setup' : 'Continue'),
          ),
        ],
      ),
    );
  }
}
