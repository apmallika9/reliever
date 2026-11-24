import 'package:flutter/foundation.dart';

import 'core/network/api_client.dart';
import 'core/network/api_exception.dart';
import 'core/push/push_notification_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/places_repository.dart';
import 'data/repositories/worker_repository.dart';
import 'models/models.dart';

export 'data/repositories/auth_repository.dart'
    show AuthIntent, OtpRequestResult;

class AppState extends ChangeNotifier {
  AppState({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient() {
    _authRepository = AuthRepository(_apiClient);
    _workerRepository = WorkerRepository(_apiClient);
    _placesRepository = PlacesRepository(_apiClient);
    _push = PushNotificationService(_workerRepository);
  }

  final ApiClient _apiClient;
  late final AuthRepository _authRepository;
  late final WorkerRepository _workerRepository;
  late final PlacesRepository _placesRepository;
  late final PushNotificationService _push;

  WorkerProfile? _profile;
  List<JobCard> _jobs = [];
  List<MyShift> _myShifts = [];
  LiveAvailability? _liveAvailability;
  JobFilters _filters = const JobFilters();
  String? _phone;
  String? _pendingFullName;
  bool _isAuthenticated = false;
  bool _onboardingComplete = false;
  bool _isBootstrapping = true;
  bool _isLoading = false;

  WorkerProfile? get profile => _profile;
  List<JobCard> get jobs => List.unmodifiable(_jobs);
  List<MyShift> get myShifts => List.unmodifiable(_myShifts);
  LiveAvailability? get liveAvailability => _liveAvailability;
  JobFilters get filters => _filters;
  String? get phone => _phone;
  String? get pendingFullName => _pendingFullName;
  bool get isAuthenticated => _isAuthenticated;
  bool get onboardingComplete => _onboardingComplete;
  bool get isBootstrapping => _isBootstrapping;
  bool get isLoading => _isLoading;
  PlacesRepository get placesRepository => _placesRepository;
  PushNotificationService get push => _push;

  Future<void> initializePush() => _push.initialize();

  Future<void> consumePendingPushNavigation() =>
      _push.consumePendingNavigation();

  Future<PushStatus> enableNotifications() => _push.enableNotifications();

  void setPendingFullName(String? name) {
    _pendingFullName = name?.trim();
  }

  JobCard? jobById(String id) {
    for (final job in _jobs) {
      if (job.id == id) return job;
    }
    return null;
  }

  Future<void> bootstrap() async {
    _isBootstrapping = true;
    notifyListeners();

    try {
      final token = await _apiClient.tokenStorage.getAccessToken();
      _onboardingComplete =
          await _apiClient.tokenStorage.isOnboardingComplete();
      _phone = await _apiClient.tokenStorage.getPhone();

      if (token != null && token.isNotEmpty) {
        _isAuthenticated = true;
        if (_onboardingComplete) {
          try {
            await Future.wait([
              refreshJobs(),
              refreshMyShifts(),
              refreshLiveAvailability(),
              loadProfile(),
            ]);
            await _push.syncTokenIfAuthenticated();
          } on ApiException catch (error) {
            if (error.statusCode == 401 || error.statusCode == 403) {
              await _clearInvalidSession();
            } else {
              rethrow;
            }
          }
        }
      }
    } catch (_) {
      _isAuthenticated = false;
      _onboardingComplete = false;
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  Future<OtpRequestResult> requestOtp(
    String phone, {
    AuthIntent intent = AuthIntent.signup,
  }) async {
    _phone = phone;
    return _authRepository.requestOtp(phone, intent: intent);
  }

  Future<void> verifyOtp(String phone, String otp) async {
    final session = await _authRepository.verifyOtp(phone, otp);
    await _apiClient.tokenStorage.saveSession(
      accessToken: session.accessToken,
      onboardingComplete: session.onboardingComplete,
      phone: phone,
    );
    _phone = phone;
    _isAuthenticated = true;
    _onboardingComplete = session.onboardingComplete;
    if (_onboardingComplete) {
      await Future.wait([
        refreshJobs(),
        refreshMyShifts(),
        loadProfile(),
      ]);
      await _push.enableNotifications();
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    await _push.unregisterOnLogout();
    await _authRepository.signOut();
    _resetSessionState();
    notifyListeners();
  }

  Future<void> _clearInvalidSession() async {
    await _push.unregisterOnLogout();
    await _authRepository.signOut();
    _resetSessionState();
  }

  void _resetSessionState() {
    _isAuthenticated = false;
    _onboardingComplete = false;
    _profile = null;
    _phone = null;
    _pendingFullName = null;
    _jobs = [];
    _myShifts = [];
    _liveAvailability = null;
    _filters = const JobFilters();
  }

  Future<void> completeOnboarding({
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
    _setLoading(true);
    try {
      _profile = await _workerRepository.upsertProfile(
        fullName: fullName,
        skills: skills,
        preferredCategories: preferredCategories,
        preferredHomeCategories: preferredHomeCategories,
        gender: gender,
        availabilityStatus: availabilityStatus,
        workRadiusKm: workRadiusKm,
        availableUntilMinutes: availableUntilMinutes ?? (20 * 60),
        vehicle: vehicle,
        latitude: latitude,
        longitude: longitude,
        locationLabel: locationLabel,
      );
      _pendingFullName = null;
      _onboardingComplete = true;
      await _apiClient.tokenStorage.setOnboardingComplete(true);
      await Future.wait([refreshJobs(), refreshMyShifts()]);
      await _push.enableNotifications();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadProfile() async {
    try {
      _profile = await _workerRepository.getProfile();
      if (_profile!.phone.isNotEmpty) {
        _phone = _profile!.phone;
      }
      notifyListeners();
    } catch (_) {
      // Profile screen can retry.
    }
  }

  Future<void> updateProfile({
    required String fullName,
    required String skills,
    required List<BusinessType> preferredCategories,
    List<HomeServiceType> preferredHomeCategories = const [],
    required WorkerGender gender,
    required AvailabilityStatus availabilityStatus,
    required int workRadiusKm,
    int? availableUntilMinutes,
    WorkerVehicle? vehicle,
    double? latitude,
    double? longitude,
    String? locationLabel,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      _profile = await _workerRepository.upsertProfile(
        fullName: fullName,
        skills: skills,
        preferredCategories: preferredCategories,
        preferredHomeCategories: preferredHomeCategories,
        gender: gender,
        availabilityStatus: availabilityStatus,
        workRadiusKm: workRadiusKm,
        availableUntilMinutes:
            availableUntilMinutes ?? _profile?.availableUntilMinutes,
        vehicle: vehicle ?? _profile?.vehicle ?? WorkerVehicle.bike,
        latitude: latitude ?? _profile?.latitude,
        longitude: longitude ?? _profile?.longitude,
        locationLabel: locationLabel ?? _profile?.locationLabel,
      );
      if (_profile!.phone.isNotEmpty) {
        _phone = _profile!.phone;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> uploadProfilePhoto({
    required List<int> bytes,
    required String fileName,
    required String contentType,
  }) async {
    _profile = await _workerRepository.uploadProfilePhoto(
      bytes: Uint8List.fromList(bytes),
      fileName: fileName,
      contentType: contentType,
    );
    notifyListeners();
  }

  Future<void> deleteProfilePhoto() async {
    _profile = await _workerRepository.deleteProfilePhoto();
    notifyListeners();
  }

  Future<void> uploadAadhaar({
    required List<int> bytes,
    required String fileName,
    required String contentType,
  }) async {
    _profile = await _workerRepository.uploadAadhaar(
      bytes: Uint8List.fromList(bytes),
      fileName: fileName,
      contentType: contentType,
    );
    notifyListeners();
  }

  Future<void> setFilters(JobFilters filters) async {
    _filters = filters;
    notifyListeners();
    await refreshJobs();
  }

  Future<void> refreshJobs() async {
    _setLoading(true);
    try {
      _jobs = await _workerRepository.listJobs(_filters);
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshMyShifts() async {
    try {
      _myShifts = await _workerRepository.listMyShifts();
      notifyListeners();
    } catch (_) {
      // My Shifts screen can retry.
    }
  }

  Future<MyShift> markEnRoute(String shiftId) async {
    final updated = await _workerRepository.markEnRoute(shiftId);
    _upsertMyShift(updated);
    return updated;
  }

  Future<MyShift> verifyStartOtp(String shiftId, String otp) async {
    final updated = await _workerRepository.verifyStartOtp(shiftId, otp);
    _upsertMyShift(updated);
    return updated;
  }

  Future<MyShift> verifyEndOtp(String shiftId, String otp) async {
    final updated = await _workerRepository.verifyEndOtp(shiftId, otp);
    _upsertMyShift(updated);
    await loadProfile();
    return updated;
  }

  Future<MyShift> rateBusiness(String shiftId, int stars) async {
    final updated = await _workerRepository.rateBusiness(shiftId, stars);
    final withRating = updated.businessRatingStars == null
        ? updated.copyWith(businessRatingStars: stars)
        : updated;
    _upsertMyShift(withRating);
    await refreshMyShifts();
    // Keep the stars we just submitted if the refresh payload is stale/missing.
    final refreshed = _myShifts.where((s) => s.id == shiftId).firstOrNull;
    if (refreshed != null && refreshed.businessRatingStars == null) {
      _upsertMyShift(refreshed.copyWith(businessRatingStars: stars));
    }
    return withRating;
  }

  void _upsertMyShift(MyShift shift) {
    final index = _myShifts.indexWhere((s) => s.id == shift.id);
    if (index >= 0) {
      _myShifts = [..._myShifts]..[index] = shift;
    } else {
      _myShifts = [shift, ..._myShifts];
    }
    notifyListeners();
  }

  Future<void> refreshLiveAvailability() async {
    try {
      _liveAvailability = await _workerRepository.getLiveAvailability();
      notifyListeners();
    } catch (_) {
      // Home can fall back to job-list heuristics.
    }
  }

  Future<JobDetail> loadJobDetail(String shiftId) {
    return _workerRepository.getJob(shiftId);
  }

  Future<JobDetail> expressInterest(String shiftId) async {
    final detail = await _workerRepository.expressInterest(shiftId);
    _upsertJobFromDetail(detail);
    await refreshMyShifts();
    return detail;
  }

  Future<JobDetail> acceptInvite(String shiftId) async {
    final detail = await _workerRepository.acceptInvite(shiftId);
    _upsertJobFromDetail(detail);
    await Future.wait([refreshJobs(), refreshMyShifts()]);
    return detail;
  }

  Future<JobDetail> declineInvite(String shiftId) async {
    final detail = await _workerRepository.declineJob(shiftId);
    _jobs = _jobs.where((j) => j.id != shiftId).toList();
    notifyListeners();
    await Future.wait([refreshJobs(), refreshMyShifts()]);
    return detail;
  }

  Future<JobDetail> declineJob(String shiftId) => declineInvite(shiftId);

  Future<JobDetail> withdrawInterest(String shiftId) async {
    final detail = await _workerRepository.withdrawInterest(shiftId);
    _upsertJobFromDetail(detail);
    await refreshMyShifts();
    return detail;
  }

  void _upsertJobFromDetail(JobDetail detail) {
    final index = _jobs.indexWhere((j) => j.id == detail.id);
    if (index >= 0) {
      _jobs = [..._jobs]..[index] = detail;
    }
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}

late AppState appState;

void initAppState({ApiClient? apiClient}) {
  appState = AppState(apiClient: apiClient);
}
