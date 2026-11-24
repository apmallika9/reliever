import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/matching/candidates_screen.dart';
import '../../features/matching/nearby_workers_screen.dart';
import '../../features/matching/search_progress_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/shifts/post_shift_screen.dart';
import '../../features/shifts/shift_detail_screen.dart';
import 'app_routes.dart';

export 'app_routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.welcome,
    refreshListenable: appState,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final loggedIn = appState.isAuthenticated;
      final onboarded = appState.onboardingComplete;
      final isAuthEntry = location == AppRoutes.welcome ||
          location == AppRoutes.login ||
          location == AppRoutes.signup;

      if (appState.isBootstrapping) {
        return null;
      }

      if (!loggedIn && !isAuthEntry) {
        return AppRoutes.welcome;
      }

      if (loggedIn && !onboarded) {
        final onShopSetup = location == AppRoutes.signup ||
            location == AppRoutes.onboarding;
        if (!onShopSetup) {
          return '${AppRoutes.signup}?step=business';
        }
        return null;
      }

      if (loggedIn && onboarded && isAuthEntry) {
        return AppRoutes.home;
      }

      if (loggedIn && onboarded && location == AppRoutes.onboarding) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) {
          final stepParam = state.uri.queryParameters['step'];
          final initialStep = stepParam == 'business' ? 2 : 0;
          return SignupScreen(initialStep: initialStep);
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        redirect: (context, state) => '${AppRoutes.signup}?step=business',
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.postShift,
        builder: (context, state) => const PostShiftScreen(),
      ),
      GoRoute(
        path: AppRoutes.editShift,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return PostShiftScreen(shiftId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.searchProgress,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return SearchProgressScreen(shiftId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.candidates,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return CandidatesScreen(shiftId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.nearbyWorkers,
        builder: (context, state) => const NearbyWorkersScreen(),
      ),
      GoRoute(
        path: AppRoutes.shiftDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ShiftDetailScreen(shiftId: id);
        },
      ),
    ],
  );
}
