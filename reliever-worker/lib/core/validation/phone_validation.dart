import 'package:flutter/services.dart';

/// Phone helpers aligned with backend:
/// `^\+?[1-9]\d{7,14}$` (E.164-style), with India-friendly normalization.
abstract final class PhoneValidation {
  static final _e164 = RegExp(r'^\+[1-9]\d{7,14}$');
  static final _indianMobile = RegExp(r'^[6-9]\d{9}$');
  static final _indianWithCountry = RegExp(r'^91[6-9]\d{9}$');

  /// `+91` + 10-digit mobile.
  static const int indianMaxLength = 13;

  /// E.164 max: `+` + 15 digits.
  static const int e164MaxLength = 16;

  static List<TextInputFormatter> inputFormatters() => [
        FilteringTextInputFormatter.allow(RegExp(r'[+\d]')),
        const _PhoneLengthFormatter(),
      ];

  /// Strips spaces/dashes and normalizes common India formats to `+91…`.
  static String normalize(String input) {
    var value = input.trim().replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (value.isEmpty) return value;

    if (value.startsWith('00')) {
      value = '+${value.substring(2)}';
    }

    if (_indianMobile.hasMatch(value)) {
      return '+91$value';
    }

    if (_indianWithCountry.hasMatch(value)) {
      return '+$value';
    }

    return value;
  }

  /// Returns an error message, or `null` when valid.
  static String? validate(String input) {
    final raw = input.trim();
    if (raw.isEmpty) {
      return 'Please enter your phone number';
    }

    final normalized = normalize(raw);

    if (!normalized.startsWith('+')) {
      return 'Include country code, e.g. +919876543210';
    }

    if (normalized.contains(RegExp(r'[^+\d]'))) {
      return 'Phone number can only contain digits and +';
    }

    if (!_e164.hasMatch(normalized)) {
      return 'Enter a valid phone number (8–15 digits with country code)';
    }

    if (normalized.startsWith('+91') && normalized.length != 13) {
      return 'Indian mobile numbers must be 10 digits after +91';
    }

    if (normalized.startsWith('+91') &&
        !RegExp(r'^\+91[6-9]\d{9}$').hasMatch(normalized)) {
      return 'Enter a valid Indian mobile number';
    }

    return null;
  }

  static bool isValid(String input) => validate(input) == null;
}

/// Caps length: India `+91…` at 13 chars; otherwise E.164 max 16.
class _PhoneLengthFormatter extends TextInputFormatter {
  const _PhoneLengthFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final max = text.startsWith('+91')
        ? PhoneValidation.indianMaxLength
        : PhoneValidation.e164MaxLength;

    if (text.length <= max) return newValue;

    final truncated = text.substring(0, max);
    return TextEditingValue(
      text: truncated,
      selection: TextSelection.collapsed(offset: truncated.length),
    );
  }
}
