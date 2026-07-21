import 'package:flutter/material.dart';

import 'app.dart';
import 'app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initAppState();
  await appState.initializePush();
  runApp(const RelieverWorkerApp());
  await appState.bootstrap();
  await appState.consumePendingPushNavigation();
}
