import 'package:flutter/foundation.dart';

import 'core/network/api_client.dart';
import 'core/network/api_exception.dart';
import 'core/push/push_notification_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/places_repository.dart';
import 'data/repositories/business_repository.dart';
import 'data/repositories/shift_repository.dart';
import 'models/models.dart';

export 'data/repositories/auth_repository.dart' show AuthIntent, OtpRequestResult;

class AppState extends ChangeNotifier {
  AppState({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient() {
    _authRepository = AuthRepository(_apiClient);
    _businessRepository = BusinessRepository(_apiClient);
    _shiftRepository = ShiftRepository(_apiClient);
    _placesRepository = PlacesRepository(_apiClient);
    _push = PushNotificationService(
      _businessRepository,
      onShiftActivity: (_) async {
        await refreshShifts();
        await refreshMatchingInsights();
      },
    );
  }

  final ApiClient _apiClient;
  late final AuthRepository _authRepository;
  late final BusinessRepository _businessRepository;
  late final ShiftRepository _shiftRepository;
  late final PlacesRepository _placesRepository;
  late final PushNotificationService _push;

  List<Shift> _shifts = [];
  MatchingInsights? _matchingInsights;
  BusinessProfile? _profile;
  String? _phone;
  String? _pendingOwnerName;
  bool _isAuthenticated = false;
  bool _onboardingComplete = false;
  bool _isBootstrapping = true;
  bool _isLoading = false;

  List<Shift> get shifts => List.unmodifiable(_shifts);
  MatchingInsights? get matchingInsights => _matchingInsights;
  BusinessProfile? get profile => _profile;
  String? get phone => _phone;
  String? get pendingOwnerName => _pendingOwnerName;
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

  void setPendingOwnerName(String? name) {
    _pendingOwnerName = name?.trim();
  }

  Shift? shiftById(String id) {
    for (final shift in _shifts) {
      if (shift.id == id) return shift;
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
              refreshShifts(),
              loadProfile(),
              refreshMatchingInsights(),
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
        refreshShifts(),
        loadProfile(),
        refreshMatchingInsights(),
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
    _pendingOwnerName = null;
    _shifts = [];
    _matchingInsights = null;
  }

  Future<void> completeOnboarding({
    required String ownerName,
    required String businessName,
    required BusinessType businessType,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    _setLoading(true);
    try {
      final profile = await _businessRepository.completeOnboarding(
        ownerName: ownerName,
        businessName: businessName,
        businessType: businessType,
        addressLine: addressLine,
        locality: locality,
        latitude: latitude,
        longitude: longitude,
      );
      _profile = BusinessProfile(
        ownerName: ownerName,
        phone: _phone ?? '',
        business: profile.business,
      );
      _pendingOwnerName = null;
      _onboardingComplete = true;
      await _apiClient.tokenStorage.setOnboardingComplete(true);
      await refreshShifts();
      await refreshMatchingInsights();
      await _push.enableNotifications();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> loadProfile() async {
    try {
      _profile = await _businessRepository.getMyBusiness();
      if (_profile!.phone.isNotEmpty) {
        _phone = _profile!.phone;
      }
      notifyListeners();
    } catch (_) {
      // Profile is optional on home; profile screen shows retry.
    }
  }

  Future<void> updateProfile({
    required String ownerName,
    required String businessName,
    required BusinessType businessType,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    _isLoading = true;
    notifyListeners();
    try {
      _profile = await _businessRepository.updateMyBusiness(
        ownerName: ownerName,
        businessName: businessName,
        businessType: businessType,
        addressLine: addressLine,
        locality: locality,
        latitude: latitude,
        longitude: longitude,
      );
      if (_profile!.phone.isNotEmpty) {
        _phone = _profile!.phone;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshShifts({bool showLoading = false}) async {
    if (showLoading) {
      _setLoading(true);
    }
    try {
      _shifts = await _shiftRepository.listShifts();
      notifyListeners();
    } finally {
      if (showLoading) {
        _setLoading(false);
      }
    }
  }

  Future<void> refreshMatchingInsights() async {
    try {
      _matchingInsights = await _shiftRepository.getMatchingInsights();
    } catch (error, stack) {
      // Insights are optional on home — never leave the card spinning forever.
      debugPrint('matching insights refresh failed: $error\n$stack');
      _matchingInsights = const MatchingInsights();
    }
    notifyListeners();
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
    _isLoading = true;
    notifyListeners();
    try {
      final shift = await _shiftRepository.createShift(
        roleTitle: roleTitle,
        shiftDate: shiftDate,
        startTime: startTime,
        endTime: endTime,
        payInr: payInr,
        skillsRequired: skillsRequired,
        genderPreference: genderPreference,
        urgent: urgent,
      );
      _shifts = [shift, ..._shifts];
      return shift;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<WorkerCandidate>> loadCandidates(String shiftId) {
    return _shiftRepository.listCandidates(shiftId);
  }

  Future<SearchProgress> loadSearchProgress(String shiftId) {
    return _shiftRepository.getSearchProgress(shiftId);
  }

  Future<List<NearbyWorker>> listNearbyWorkers({String sort = 'ETA'}) {
    return _shiftRepository.listNearbyWorkers(sort: sort);
  }

  Future<({String shiftId, String message})> inviteNearbyWorker({
    required String workerId,
    required int payInr,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  }) async {
    final result = await _shiftRepository.inviteWorker(
      workerId: workerId,
      payInr: payInr,
      shiftDate: shiftDate,
      startTime: startTime,
      endTime: endTime,
      notes: notes,
    );
    await refreshShifts();
    await refreshMatchingInsights();
    return result;
  }

  Future<Shift> getShift(String shiftId) {
    return _shiftRepository.getShift(shiftId);
  }

  Future<void> cancelNearbyInvite(String shiftId) async {
    await _shiftRepository.cancelInvite(shiftId);
    await refreshShifts();
    await refreshMatchingInsights();
  }

  Future<void> cancelEntireNearbyRequest() async {
    await _shiftRepository.cancelEntireInviteRequest();
    await refreshShifts();
    await refreshMatchingInsights();
  }

  Future<Shift> assignWorker(String shiftId, WorkerCandidate worker) async {
    _setLoading(true);
    try {
      final updated = await _shiftRepository.assignWorker(shiftId, worker.id);
      _replaceShift(updated);
      return updated;
    } finally {
      _setLoading(false);
    }
  }

  Future<Shift> rateWorker(String shiftId, int stars) async {
    _setLoading(true);
    try {
      final updated = await _shiftRepository.rateWorker(shiftId, stars);
      _replaceShift(updated);
      return updated;
    } finally {
      _setLoading(false);
    }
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
    _isLoading = true;
    notifyListeners();
    try {
      final updated = await _shiftRepository.updateShift(
        shiftId: shiftId,
        roleTitle: roleTitle,
        shiftDate: shiftDate,
        startTime: startTime,
        endTime: endTime,
        payInr: payInr,
        skillsRequired: skillsRequired,
        genderPreference: genderPreference,
        urgent: urgent,
      );
      _replaceShift(updated);
      return updated;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> deleteShift(String shiftId) async {
    _setLoading(true);
    try {
      await _shiftRepository.deleteShift(shiftId);
      _shifts = _shifts
          .map(
            (shift) => shift.id == shiftId
                ? shift.copyWith(status: ShiftStatus.cancelled)
                : shift,
          )
          .toList();
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }

  void _replaceShift(Shift updated) {
    _shifts = _shifts
        .map((shift) => shift.id == updated.id ? updated : shift)
        .toList();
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
