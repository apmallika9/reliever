import '../../core/network/api_client.dart';
import '../../models/models.dart';
import '../mappers/domain_mappers.dart';

class ShiftRepository {
  ShiftRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Shift>> listShifts() async {
    final jsonList = await _apiClient.getList('/business/shifts', authenticated: true);
    return jsonList
        .map((item) => shiftFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Shift> getShift(String shiftId) async {
    final json = await _apiClient.get(
      '/business/shifts/$shiftId',
      authenticated: true,
    );
    return shiftFromJson(json);
  }

  Future<Shift> createShift({
    required String roleTitle,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    required int payInr,
    required String skillsRequired,
    required GenderPreference genderPreference,
    required bool urgent,
  }) async {
    final json = await _apiClient.post(
      '/business/shifts',
      authenticated: true,
      body: {
        'roleTitle': roleTitle,
        'shiftDate': formatDateForApi(shiftDate),
        'startTime': formatTimeForApi(startTime),
        'endTime': formatTimeForApi(endTime),
        'payInr': payInr,
        'skillsRequired': skillsRequired,
        'genderPreference': genderPreferenceToApi(genderPreference),
        'urgent': urgent,
      },
    );
    return shiftFromJson(json);
  }

  Future<List<WorkerCandidate>> listCandidates(String shiftId) async {
    final json = await _apiClient.get(
      '/business/shifts/$shiftId/candidates',
      authenticated: true,
    );
    final candidates = json['candidates'] as List<dynamic>? ?? [];
    return candidates
        .map((item) => candidateFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Shift> assignWorker(String shiftId, String workerId) async {
    final json = await _apiClient.post(
      '/business/shifts/$shiftId/assign',
      authenticated: true,
      body: {'workerId': workerId},
    );
    return shiftFromJson(json);
  }

  Future<Shift> rateWorker(String shiftId, int stars) async {
    final json = await _apiClient.post(
      '/business/shifts/$shiftId/rate-worker',
      authenticated: true,
      body: {'stars': stars},
    );
    return shiftFromJson(json);
  }

  Future<Shift> updateShift({
    required String shiftId,
    required String roleTitle,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    required int payInr,
    required String skillsRequired,
    required GenderPreference genderPreference,
    required bool urgent,
  }) async {
    final json = await _apiClient.put(
      '/business/shifts/$shiftId',
      authenticated: true,
      body: {
        'roleTitle': roleTitle,
        'shiftDate': formatDateForApi(shiftDate),
        'startTime': formatTimeForApi(startTime),
        'endTime': formatTimeForApi(endTime),
        'payInr': payInr,
        'skillsRequired': skillsRequired,
        'genderPreference': genderPreferenceToApi(genderPreference),
        'urgent': urgent,
      },
    );
    return shiftFromJson(json);
  }

  Future<void> deleteShift(String shiftId) async {
    await _apiClient.delete(
      '/business/shifts/$shiftId',
      authenticated: true,
    );
  }

  Future<MatchingInsights> getMatchingInsights() async {
    final json = await _apiClient.get(
      '/business/matching-insights',
      authenticated: true,
    );
    return matchingInsightsFromJson(json);
  }

  Future<List<NearbyWorker>> listNearbyWorkers({String sort = 'ETA'}) async {
    final json = await _apiClient.get(
      '/business/matching-insights/nearby-workers?sort=$sort',
      authenticated: true,
    );
    final workers = json['workers'] as List<dynamic>? ?? [];
    return workers
        .map((item) => nearbyWorkerFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<({String shiftId, String message})> inviteWorker({
    required String workerId,
    required int payInr,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  }) async {
    final json = await _apiClient.post(
      '/business/matching-insights/invite',
      authenticated: true,
      body: {
        'workerId': workerId,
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
      '/business/matching-insights/invite/$shiftId/cancel',
      authenticated: true,
    );
  }

  Future<void> cancelEntireInviteRequest() async {
    await _apiClient.post(
      '/business/matching-insights/invite/cancel-all',
      authenticated: true,
    );
  }

  Future<SearchProgress> getSearchProgress(String shiftId) async {
    final json = await _apiClient.get(
      '/business/shifts/$shiftId/search-progress',
      authenticated: true,
    );
    return searchProgressFromJson(json);
  }
}
