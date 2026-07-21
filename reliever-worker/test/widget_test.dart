import 'package:flutter_test/flutter_test.dart';

import 'package:reliever_worker/app.dart';
import 'package:reliever_worker/app_state.dart';
import 'package:reliever_worker/core/network/api_client.dart';
import 'package:reliever_worker/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Worker app builds welcome', (tester) async {
    initAppState(apiClient: ApiClient(tokenStorage: TokenStorage.memory()));
    await appState.bootstrap();
    await tester.pumpWidget(const RelieverWorkerApp());
    await tester.pumpAndSettle();
    expect(find.text('Reliever'), findsWidgets);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
