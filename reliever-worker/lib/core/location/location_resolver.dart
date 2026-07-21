import '../../data/repositories/places_repository.dart';
import 'location_label.dart';

/// Resolves GPS coordinates to a street address, or a short readable fallback.
abstract final class LocationResolver {
  static Future<String> readableLabel({
    required PlacesRepository places,
    required double latitude,
    required double longitude,
  }) async {
    try {
      final reverse = await places.reverseGeocode(
        latitude: latitude,
        longitude: longitude,
      );
      final address = reverse.formattedAddress?.trim();
      if (address != null && address.isNotEmpty) {
        return address;
      }
    } catch (_) {
      // Fall through to coordinate label.
    }
    return LocationLabel.coordinateFallback(latitude, longitude);
  }
}
