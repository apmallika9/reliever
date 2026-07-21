import '../../core/network/api_client.dart';

class PlacesRepository {
  PlacesRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<PlacesAutocompleteResult> autocomplete(String query) async {
    final json = await _apiClient.get(
      '/places/autocomplete?q=${Uri.encodeQueryComponent(query)}',
      authenticated: true,
    );
    final suggestions = (json['suggestions'] as List<dynamic>? ?? [])
        .map((item) => PlaceSuggestion.fromJson(item as Map<String, dynamic>))
        .toList();
    return PlacesAutocompleteResult(
      configured: json['configured'] as bool? ?? false,
      suggestions: suggestions,
    );
  }

  Future<PlaceDetails> details(String placeId) async {
    final json = await _apiClient.get(
      '/places/details?placeId=${Uri.encodeQueryComponent(placeId)}',
      authenticated: true,
    );
    return PlaceDetails.fromJson(json);
  }

  Future<ReverseGeocodeResult> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    final json = await _apiClient.get(
      '/places/reverse?lat=$latitude&lng=$longitude',
      authenticated: true,
    );
    return ReverseGeocodeResult(
      configured: json['configured'] as bool? ?? false,
      formattedAddress: json['formattedAddress'] as String?,
      locality: json['locality'] as String?,
    );
  }
}

class PlacesAutocompleteResult {
  const PlacesAutocompleteResult({
    required this.configured,
    required this.suggestions,
  });

  final bool configured;
  final List<PlaceSuggestion> suggestions;
}

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.placeId,
    required this.description,
    required this.mainText,
    required this.secondaryText,
  });

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) {
    return PlaceSuggestion(
      placeId: json['placeId'] as String? ?? '',
      description: json['description'] as String? ?? '',
      mainText: json['mainText'] as String? ?? '',
      secondaryText: json['secondaryText'] as String? ?? '',
    );
  }

  final String placeId;
  final String description;
  final String mainText;
  final String secondaryText;
}

/// Human-readable address from place details (prefers short line).
String placeDisplayAddress(PlaceDetails place) {
  final line = place.addressLine.trim();
  if (line.isNotEmpty) return line;
  return place.formattedAddress.trim();
}

class PlaceDetails {
  const PlaceDetails({
    required this.placeId,
    required this.formattedAddress,
    required this.addressLine,
    required this.locality,
    this.latitude,
    this.longitude,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    return PlaceDetails(
      placeId: json['placeId'] as String? ?? '',
      formattedAddress: json['formattedAddress'] as String? ?? '',
      addressLine: json['addressLine'] as String? ?? '',
      locality: json['locality'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  final String placeId;
  final String formattedAddress;
  final String addressLine;
  final String locality;
  final double? latitude;
  final double? longitude;
}

class ReverseGeocodeResult {
  const ReverseGeocodeResult({
    required this.configured,
    this.formattedAddress,
    this.locality,
  });

  final bool configured;
  final String? formattedAddress;
  final String? locality;
}
