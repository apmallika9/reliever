import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/auth/welcome_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/jobs/incoming_job_screen.dart';
import '../../features/jobs/job_detail_screen.dart';
import '../../features/jobs/jobs_browse_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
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
        if (location != AppRoutes.onboarding) {
          return AppRoutes.onboarding;
        }
        return null;
      }

      if (loggedIn &&
          onboarded &&
          (isAuthEntry || location == AppRoutes.onboarding)) {
        return AppRoutes.home;
      }

      if (location == AppRoutes.myShifts) {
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
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.jobs,
        builder: (context, state) => const JobsBrowseScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.incomingJob,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return IncomingJobScreen(shiftId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.editProfile,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.jobDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return JobDetailScreen(shiftId: id);
        },
      ),
    ],
  );
}
