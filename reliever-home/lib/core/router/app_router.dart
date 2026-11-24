import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/matching/nearby_workers_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../app_state.dart';
import 'app_routes.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.welcome,
    refreshListenable: appState,
    redirect: (context, state) {
      if (appState.isBootstrapping) return null;
      final location = state.matchedLocation;
      final loggedIn = appState.loggedIn;
      final onboarded = appState.onboardingComplete;

      final isAuthEntry = location == AppRoutes.welcome ||
          location == AppRoutes.login ||
          location == AppRoutes.signup;

      if (!loggedIn && !isAuthEntry) {
        return AppRoutes.welcome;
      }

      if (loggedIn && !onboarded) {
        final onHomeSetup = location == AppRoutes.signup ||
            location == AppRoutes.onboarding;
        if (!onHomeSetup) {
          return '${AppRoutes.signup}?step=home';
        }
        return null;
      }

      if (loggedIn && onboarded && isAuthEntry) {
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
          final step = state.uri.queryParameters['step'];
          return SignupScreen(initialStep: step == 'home' ? 2 : 0);
        },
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
        path: AppRoutes.nearbyWorkers,
        builder: (context, state) => const NearbyWorkersScreen(),
      ),
    ],
  );
}
