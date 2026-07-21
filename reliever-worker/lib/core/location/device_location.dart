import 'package:geolocator/geolocator.dart';

class DeviceLocationResult {
  const DeviceLocationResult({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Reads the device/browser location when the user grants permission.
abstract final class DeviceLocation {
  static Future<DeviceLocationResult> current() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw StateError(
        'Location is turned off. Enable it in system settings, or search for your work area.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission is blocked. Allow it in browser/site settings, or search for your work area.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return DeviceLocationResult(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }
}
