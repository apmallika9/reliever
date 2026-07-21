/// Helpers for showing worker location labels (address vs GPS fallback).
abstract final class LocationLabel {
  static final _legacyGpsFallback = RegExp(
    r'^Current location\s*\(\s*(-?\d+\.?\d*)\s*,\s*(-?\d+\.?\d*)\s*\)\s*$',
  );

  static final _gpsPrefix = RegExp(r'^GPS · ');

  /// Short readable label when reverse geocode is unavailable.
  static String coordinateFallback(double latitude, double longitude) {
    final latHem = latitude >= 0 ? 'N' : 'S';
    final lngHem = longitude >= 0 ? 'E' : 'W';
    return 'GPS · ${latitude.abs().toStringAsFixed(4)}° $latHem, '
        '${longitude.abs().toStringAsFixed(4)}° $lngHem';
  }

  /// True for legacy "Current location (lat, lng)" labels saved before this fix.
  static bool isLegacyGpsFallback(String? label) {
    if (label == null || label.trim().isEmpty) return false;
    return _legacyGpsFallback.hasMatch(label.trim());
  }

  /// True when the label is only coordinates (no street address).
  static bool isCoordinateOnly(String? label) {
    final trimmed = label?.trim() ?? '';
    if (trimmed.isEmpty) return false;
    return isLegacyGpsFallback(trimmed) || _gpsPrefix.hasMatch(trimmed);
  }

  /// True when we should try reverse-geocoding coords into a street address.
  static bool shouldResolveAddress(String? label) {
    final trimmed = label?.trim() ?? '';
    if (trimmed.isEmpty) return true;
    if (trimmed == 'Not set' || trimmed == 'Pinned location') return true;
    return isCoordinateOnly(trimmed);
  }

  /// Readable display text for profile and edit screens.
  static String displayText(
    String? label, {
    double? latitude,
    double? longitude,
  }) {
    final trimmed = label?.trim() ?? '';
    if (trimmed.isNotEmpty &&
        trimmed != 'Not set' &&
        trimmed != 'Pinned location' &&
        !isLegacyGpsFallback(trimmed)) {
      return trimmed;
    }

    final legacy = _legacyGpsFallback.firstMatch(trimmed);
    if (legacy != null) {
      final lat = double.tryParse(legacy.group(1)!);
      final lng = double.tryParse(legacy.group(2)!);
      if (lat != null && lng != null) {
        return coordinateFallback(lat, lng);
      }
    }

    if (latitude != null && longitude != null) {
      return coordinateFallback(latitude, longitude);
    }

    return trimmed.isEmpty ? 'Not set' : trimmed;
  }
}
