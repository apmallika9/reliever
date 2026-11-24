import 'package:flutter/foundation.dart';

import 'core/network/api_client.dart';
import 'core/push/push_notification_service.dart';
import 'core/storage/token_storage.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/home_repository.dart';
import 'data/repositories/places_repository.dart';
import 'models/models.dart';

late final AppState appState;

void initAppState() {
  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final homeRepository = HomeRepository(apiClient);
  appState = AppState(
    tokenStorage: tokenStorage,
    authRepository: AuthRepository(apiClient),
    homeRepository: homeRepository,
    placesRepository: PlacesRepository(apiClient),
    push: PushNotificationService(
      homeRepository,
      onRequestActivity: (_) async {
        await appState.refreshRequests();
        await appState.refreshMatchingInsights();
      },
    ),
  );
}

class AppState extends ChangeNotifier {
  AppState({
    required TokenStorage tokenStorage,
    required AuthRepository authRepository,
    required HomeRepository homeRepository,
    required PlacesRepository placesRepository,
    required PushNotificationService push,
  })  : _tokenStorage = tokenStorage,
        _authRepository = authRepository,
        _homeRepository = homeRepository,
        _placesRepository = placesRepository,
        _push = push;

  final TokenStorage _tokenStorage;
  final AuthRepository _authRepository;
  final HomeRepository _homeRepository;
  final PlacesRepository _placesRepository;
  final PushNotificationService _push;

  bool _isBootstrapping = true;
  bool _loggedIn = false;
  bool _onboardingComplete = false;
  HomeProfile? _profile;
  HomeMatchingInsights? _matchingInsights;
  List<HomeRequest> _requests = [];
  String? _pendingOwnerName;
  String? _phone;

  bool get isBootstrapping => _isBootstrapping;
  bool get loggedIn => _loggedIn;
  bool get onboardingComplete => _onboardingComplete;
  HomeProfile? get profile => _profile;
  HomeMatchingInsights? get matchingInsights => _matchingInsights;
  List<HomeRequest> get requests => List.unmodifiable(_requests);
  String? get pendingOwnerName => _pendingOwnerName;
  String? get phone => _phone;
  PlacesRepository get placesRepository => _placesRepository;
  PushNotificationService get push => _push;

  Future<void> initializePush() => _push.initialize();
  Future<void> consumePendingPushNavigation() => _push.consumePendingNavigation();
  Future<PushStatus> enableNotifications() => _push.enableNotifications();

  Future<void> bootstrap() async {
    _isBootstrapping = true;
    notifyListeners();
    try {
      final token = await _tokenStorage.getAccessToken();
      _loggedIn = token != null && token.isNotEmpty;
      _onboardingComplete = await _tokenStorage.isOnboardingComplete();
      _phone = await _tokenStorage.getPhone();
      if (_loggedIn && _onboardingComplete) {
        try {
          await Future.wait([
            loadProfile(),
            refreshMatchingInsights(),
            refreshRequests(),
          ]);
        } catch (_) {}
      }
    } finally {
      _isBootstrapping = false;
      notifyListeners();
    }
  }

  void setPendingOwnerName(String name) {
    _pendingOwnerName = name.trim();
  }

  Future<OtpRequestResult> requestOtp(
    String phone, {
    AuthIntent intent = AuthIntent.signup,
  }) {
    return _authRepository.requestOtp(phone, intent: intent);
  }

  Future<void> verifyOtp(String phone, String otp) async {
    final session = await _authRepository.verifyOtp(phone, otp);
    await _tokenStorage.saveSession(
      accessToken: session.accessToken,
      onboardingComplete: session.onboardingComplete,
      phone: phone,
    );
    _loggedIn = true;
    _onboardingComplete = session.onboardingComplete;
    _phone = phone;
    if (_onboardingComplete) {
      await loadProfile();
      await refreshMatchingInsights();
      await refreshRequests();
      await _push.syncTokenIfAuthenticated();
    }
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String fullName,
    required String displayName,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    _profile = await _homeRepository.completeOnboarding(
      fullName: fullName,
      displayName: displayName,
      addressLine: addressLine,
      locality: locality,
      latitude: latitude,
      longitude: longitude,
    );
    _onboardingComplete = true;
    await _tokenStorage.setOnboardingComplete(true);
    await refreshMatchingInsights();
    notifyListeners();
  }

  Future<void> loadProfile() async {
    _profile = await _homeRepository.getProfile();
    notifyListeners();
  }

  Future<void> updateProfile({
    required String fullName,
    required String displayName,
    required String addressLine,
    required String locality,
    double? latitude,
    double? longitude,
  }) async {
    _profile = await _homeRepository.updateProfile(
      fullName: fullName,
      displayName: displayName,
      addressLine: addressLine,
      locality: locality,
      latitude: latitude,
      longitude: longitude,
    );
    notifyListeners();
  }

  Future<void> refreshMatchingInsights() async {
    try {
      _matchingInsights = await _homeRepository.getMatchingInsights();
    } catch (_) {
      _matchingInsights = const HomeMatchingInsights();
    }
    notifyListeners();
  }

  Future<void> refreshRequests() async {
    try {
      _requests = await _homeRepository.listRequests();
    } catch (_) {
      _requests = const [];
    }
    notifyListeners();
  }

  Future<HomeRequest> getRequest(String requestId) {
    return _homeRepository.getRequest(requestId);
  }

  Future<void> deleteRequest(String requestId) async {
    await _homeRepository.deleteRequest(requestId);
    await refreshRequests();
    await refreshMatchingInsights();
  }

  Future<List<NearbyWorker>> listNearbyWorkers({String sort = 'ETA'}) {
    return _homeRepository.listNearbyWorkers(sort: sort);
  }

  Future<({String shiftId, String message})> inviteNearbyWorker({
    required String workerId,
    required HomeServiceType serviceType,
    required int payInr,
    required DateTime shiftDate,
    required DateTime startTime,
    required DateTime endTime,
    String? notes,
  }) async {
    final result = await _homeRepository.inviteWorker(
      workerId: workerId,
      serviceType: serviceType,
      payInr: payInr,
      shiftDate: shiftDate,
      startTime: startTime,
      endTime: endTime,
      notes: notes,
    );
    await refreshMatchingInsights();
    await refreshRequests();
    return result;
  }

  Future<void> cancelNearbyInvite(String shiftId) async {
    await _homeRepository.cancelInvite(shiftId);
    await refreshMatchingInsights();
    await refreshRequests();
  }

  Future<void> cancelEntireNearbyRequest() async {
    await _homeRepository.cancelEntireInviteRequest();
    await refreshMatchingInsights();
    await refreshRequests();
  }

  Future<void> signOut() async {
    await _push.unregisterOnLogout();
    await _authRepository.signOut();
    _loggedIn = false;
    _onboardingComplete = false;
    _profile = null;
    _matchingInsights = null;
    _requests = [];
    _pendingOwnerName = null;
    _phone = null;
    notifyListeners();
  }
}
