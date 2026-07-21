import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mappers/domain_mappers.dart';

class ShopRepository {
  ShopRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<BusinessProfile> completeOnboarding({
    required String ownerName,
    required String shopName,
    required ShopType shopType,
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
        'shopName': shopName,
        'shopType': shopTypeToApi(shopType),
        'addressLine': addressLine,
        'locality': locality,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return businessProfileFromShopJson(json, ownerName: ownerName);
  }

  Future<BusinessProfile> getMyShop() async {
    final json = await _apiClient.get('/business/shop', authenticated: true);
    return businessProfileFromShopJson(json);
  }

  Future<BusinessProfile> updateShop({
    required String ownerName,
    required String shopName,
    required ShopType shopType,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final json = await _apiClient.put(
      '/business/shop',
      authenticated: true,
      body: {
        'ownerName': ownerName,
        'shopName': shopName,
        'shopType': shopTypeToApi(shopType),
        'addressLine': addressLine,
        'locality': locality,
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return businessProfileFromShopJson(json);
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
