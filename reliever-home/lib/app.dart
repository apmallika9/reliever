import 'package:flutter/material.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'widgets/atmosphere.dart';

final rootScaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

class RelieverHomeApp extends StatefulWidget {
  const RelieverHomeApp({super.key});

  @override
  State<RelieverHomeApp> createState() => _RelieverHomeAppState();
}

class _RelieverHomeAppState extends State<RelieverHomeApp> {
  late final _router = createRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Reliever Home',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      routerConfig: _router,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: AppAtmosphere(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
