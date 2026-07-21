import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app_state.dart';
import '../../core/router/app_routes.dart';
import 'welcome_looks.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (appState.isBootstrapping) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: WelcomeLookBody(
            onSignIn: () => context.go(AppRoutes.login),
            onCreateAccount: () => context.go(AppRoutes.signup),
          ),
        );
      },
    );
  }
}
