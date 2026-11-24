import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../models/models.dart';
import '../mappers/domain_mappers.dart';

class WorkerRepository {
  WorkerRepository(this._apiClient, {http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final ApiClient _apiClient;
  final http.Client _httpClient;

  Future<WorkerProfile> getProfile() async {
    final json = await _apiClient.get('/worker/profile', authenticated: true);
    return profileFromJson(json);
  }

  Future<WorkerProfile> upsertProfile({
    required String fullName,
    required String skills,
    required List<BusinessType> preferredCategories,
    List<HomeServiceType> preferredHomeCategories = const [],
    required WorkerGender gender,
    required AvailabilityStatus availabilityStatus,
    required int workRadiusKm,
    int? availableUntilMinutes,
    WorkerVehicle vehicle = WorkerVehicle.bike,
    double? latitude,
    double? longitude,
    String? locationLabel,
  }) async {
    final json = await _apiClient.put(
      '/worker/profile',
      authenticated: true,
      body: {
        'fullName': fullName,
        'skills': skills,
        'preferredCategories':
            preferredCategories.map(businessTypeToApi).toList(),
        'preferredHomeCategories':
            preferredHomeCategories.map(homeServiceTypeToApi).toList(),
        'gender': workerGenderToApi(gender),
        'availabilityStatus': availabilityToApi(availabilityStatus),
        'availableUntil': localTimeMinutesToApi(availableUntilMinutes),
        'vehicle': workerVehicleToApi(vehicle),
        'workRadiusKm': workRadiusKm,
        'latitude': latitude,
        'longitude': longitude,
        'locationLabel': locationLabel,
      },
    );
    return profileFromJson(json);
  }

  Future<WorkerProfile> uploadProfilePhoto({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) {
    return _uploadMedia(
      presignPath: '/worker/profile/photo/upload-url',
      confirmPath: '/worker/profile/photo/confirm',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  Future<WorkerProfile> deleteProfilePhoto() async {
    await _apiClient.delete('/worker/profile/photo', authenticated: true);
    return getProfile();
  }

  Future<WorkerProfile> uploadAadhaar({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) {
    return _uploadMedia(
      presignPath: '/worker/kyc/aadhaar/upload-url',
      confirmPath: '/worker/kyc/aadhaar/confirm',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  Future<WorkerProfile> _uploadMedia({
    required String presignPath,
    required String confirmPath,
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    final presign = await _apiClient.post(
      presignPath,
      authenticated: true,
      body: {
        'fileName': fileName,
        'contentType': contentType,
      },
    );
    final uploadUrl = presign['uploadUrl'] as String?;
    final objectKey = presign['objectKey'] as String?;
    final putContentType =
        (presign['contentType'] as String?) ?? contentType;
    if (uploadUrl == null || objectKey == null) {
      throw ApiException.network('Upload URL was not returned by the server');
    }

    late final http.Response putResponse;
    try {
      putResponse = await _httpClient.put(
        Uri.parse(uploadUrl),
        headers: {'Content-Type': putContentType},
        body: bytes,
      );
    } catch (_) {
      throw ApiException.network('Unable to upload file to storage');
    }
    if (putResponse.statusCode < 200 || putResponse.statusCode >= 300) {
      throw ApiException(
        statusCode: putResponse.statusCode,
        code: 'STORAGE_UPLOAD_FAILED',
        message: 'File upload failed (${putResponse.statusCode})',
      );
    }

    final confirmed = await _apiClient.post(
      confirmPath,
      authenticated: true,
      body: {
        'objectKey': objectKey,
        'contentType': putContentType,
      },
    );
    return profileFromJson(confirmed);
  }

  Future<List<JobCard>> listJobs(JobFilters filters) async {
    final params = <String, String>{};
    if (filters.category != null) {
      params['category'] = businessTypeToApi(filters.category!);
    }
    if (filters.maxDistanceKm != null) {
      params['maxDistanceKm'] = '${filters.maxDistanceKm}';
    }
    if (filters.minPay != null) {
      params['minPay'] = '${filters.minPay}';
    }
    if (filters.urgentOnly) {
      params['urgentOnly'] = 'true';
    }
    final query = params.isEmpty
        ? ''
        : '?${params.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
    final list = await _apiClient.getList(
      '/worker/jobs$query',
      authenticated: true,
    );
    return list
        .map((item) => jobCardFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<JobDetail> getJob(String shiftId) async {
    final json = await _apiClient.get(
      '/worker/jobs/$shiftId',
      authenticated: true,
    );
    return jobDetailFromJson(json);
  }

  Future<JobDetail> expressInterest(String shiftId) async {
    final json = await _apiClient.post(
      '/worker/jobs/$shiftId/interest',
      authenticated: true,
    );
    return jobDetailFromJson(json);
  }

  Future<JobDetail> acceptInvite(String shiftId) async {
    final json = await _apiClient.post(
      '/worker/jobs/$shiftId/invite/accept',
      authenticated: true,
    );
    return jobDetailFromJson(json);
  }

  Future<JobDetail> declineInvite(String shiftId) async {
    final json = await _apiClient.post(
      '/worker/jobs/$shiftId/decline',
      authenticated: true,
    );
    return jobDetailFromJson(json);
  }

  Future<JobDetail> declineJob(String shiftId) => declineInvite(shiftId);

  Future<JobDetail> withdrawInterest(String shiftId) async {
    await _apiClient.delete(
      '/worker/jobs/$shiftId/interest',
      authenticated: true,
    );
    return getJob(shiftId);
  }

  Future<List<MyShift>> listMyShifts() async {
    final list = await _apiClient.getList(
      '/worker/shifts',
      authenticated: true,
    );
    return list
        .map((item) => myShiftFromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<MyShift> markEnRoute(String shiftId) async {
    final json = await _apiClient.post(
      '/worker/shifts/$shiftId/en-route',
      authenticated: true,
    );
    return myShiftFromJson(json);
  }

  Future<MyShift> verifyStartOtp(String shiftId, String otp) async {
    final json = await _apiClient.post(
      '/worker/shifts/$shiftId/verify-start-otp',
      authenticated: true,
      body: {'otp': otp},
    );
    return myShiftFromJson(json);
  }

  Future<MyShift> verifyEndOtp(String shiftId, String otp) async {
    final json = await _apiClient.post(
      '/worker/shifts/$shiftId/verify-end-otp',
      authenticated: true,
      body: {'otp': otp},
    );
    return myShiftFromJson(json);
  }

  Future<MyShift> rateBusiness(String shiftId, int stars) async {
    final json = await _apiClient.post(
      '/worker/shifts/$shiftId/rate-business',
      authenticated: true,
      body: {'stars': stars},
    );
    return myShiftFromJson(json);
  }

  Future<LiveAvailability> getLiveAvailability() async {
    final json = await _apiClient.get(
      '/worker/live-availability',
      authenticated: true,
    );
    return liveAvailabilityFromJson(json);
  }

  Future<void> registerDeviceToken(
    String token, {
    String platform = 'ANDROID',
  }) async {
    await _apiClient.post(
      '/worker/device-tokens',
      authenticated: true,
      body: {
        'token': token,
        'platform': platform,
      },
    );
  }

  Future<void> unregisterDeviceToken(String token) async {
    await _apiClient.delete(
      '/worker/device-tokens',
      authenticated: true,
      body: {'token': token},
    );
  }
}
