import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initAppState();
  if (kIsWeb) {
    runApp(const RelieverBusinessApp());
    await appState.initializePush();
  } else {
    await appState.initializePush();
    runApp(const RelieverBusinessApp());
  }
  await appState.bootstrap();
  await appState.consumePendingPushNavigation();
}
