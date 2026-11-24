import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mappers/domain_mappers.dart';

class HomeRepository {
  HomeRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<HomeProfile> completeOnboarding({
    required String fullName,
    required String displayName,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final json = await _apiClient.post(
      '/home/onboarding',
      authenticated: true,
      body: {
        'fullName': fullName,
        'displayName': displayName,
        'addressLine': addressLine,
        'locality': locality,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return homeProfileFromJson(json);
  }

  Future<HomeProfile> getProfile() async {
    final json = await _apiClient.get('/home/profile', authenticated: true);
    return homeProfileFromJson(json);
  }

  Future<HomeProfile> updateProfile({
    required String fullName,
    required String displayName,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    final json = await _apiClient.put(
      '/home/profile',
      authenticated: true,
      body: {
        'fullName': fullName,
        'displayName': displayName,
        'addressLine': addressLine,
        'locality': locality,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return homeProfileFromJson(json);
  }

  Future<HomeMatchingInsights> getMatchingInsights() async {
    final json =
        await _apiClient.get('/home/matching-insights', authenticated: true);
    return matchingInsightsFromJson(json);
  }

  Future<List<NearbyWorker>> listNearbyWorkers({String sort = 'ETA'}) async {
    final json = await _apiClient.get(
      '/home/matching-insights/nearby-workers?sort=$sort',
      authenticated: true,
    );
    final workers = json['workers'] as List<dynamic>? ?? [];
    return workers
        .map((item) => nearbyWorkerFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<HomeRequest>> listRequests() async {
    final jsonList =
        await _apiClient.getList('/home/requests', authenticated: true);
    return jsonList
        .map((item) => homeRequestFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<HomeRequest> getRequest(String requestId) async {
    final json = await _apiClient.get(
      '/home/requests/$requestId',
      authenticated: true,
    );
    return homeRequestFromJson(json);
  }

  Future<void> deleteRequest(String requestId) async {
    await _apiClient.delete(
      '/home/requests/$requestId',
      authenticated: true,
    );
  }

  Future<({String shiftId, String message})> inviteWorker({
    required String workerId,
    required HomeServiceType serviceType,
    required int payInr,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  }) async {
    final json = await _apiClient.post(
      '/home/matching-insights/invite',
      authenticated: true,
      body: {
        'workerId': workerId,
        'serviceType': serviceType.apiValue,
        'payInr': payInr,
        'shiftDate': formatDateForApi(shiftDate),
        'startTime': formatTimeForApi(startTime),
        'endTime': formatTimeForApi(endTime),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return (
      shiftId: json['shiftId']?.toString() ?? '',
      message: json['message'] as String? ?? 'Request sent',
    );
  }

  Future<void> cancelInvite(String shiftId) async {
    await _apiClient.post(
      '/home/matching-insights/invite/$shiftId/cancel',
      authenticated: true,
    );
  }

  Future<void> cancelEntireInviteRequest() async {
    await _apiClient.post(
      '/home/matching-insights/invite/cancel-all',
      authenticated: true,
    );
  }

  Future<void> registerDeviceToken(
    String token, {
    String platform = 'ANDROID',
  }) async {
    await _apiClient.post(
      '/home/device-tokens',
      authenticated: true,
      body: {
        'token': token,
        'platform': platform,
      },
    );
  }

  Future<void> unregisterDeviceToken(String token) async {
    await _apiClient.delete(
      '/home/device-tokens',
      authenticated: true,
      body: {'token': token},
    );
  }
}
