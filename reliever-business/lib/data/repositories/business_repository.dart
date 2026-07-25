import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mappers/domain_mappers.dart';

class BusinessRepository {
  BusinessRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<BusinessProfile> completeOnboarding({
    required String ownerName,
    required String businessName,
    required BusinessType businessType,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final json = await _apiClient.post(
      '/business/onboarding',
      authenticated: true,
      body: {
        'ownerName': ownerName,
        'businessName': businessName,
        'businessType': businessTypeToApi(businessType),
        'addressLine': addressLine,
        'locality': locality,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return businessProfileFromJson(json, ownerName: ownerName);
  }

  Future<BusinessProfile> getMyBusiness() async {
    final json = await _apiClient.get('/business/profile', authenticated: true);
    return businessProfileFromJson(json);
  }

  Future<BusinessProfile> updateMyBusiness({
    required String ownerName,
    required String businessName,
    required BusinessType businessType,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final json = await _apiClient.put(
      '/business/profile',
      authenticated: true,
      body: {
        'ownerName': ownerName,
        'businessName': businessName,
        'businessType': businessTypeToApi(businessType),
        'addressLine': addressLine,
        'locality': locality,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return businessProfileFromJson(json);
  }

  Future<void> registerDeviceToken(
    String token, {
    String platform = 'ANDROID',
  }) async {
    await _apiClient.post(
      '/business/device-tokens',
      authenticated: true,
      body: {
        'token': token,
        'platform': platform,
      },
    );
  }

  Future<void> unregisterDeviceToken(String token) async {
    await _apiClient.delete(
      '/business/device-tokens',
      authenticated: true,
      body: {'token': token},
    );
  }
}
