import 'package:flutter_test/flutter_test.dart';
import 'package:reliever_business/app.dart';
import 'package:reliever_business/app_state.dart';
import 'package:reliever_business/core/network/api_client.dart';
import 'package:reliever_business/core/storage/token_storage.dart';

void main() {
  setUp(() {
    initAppState(apiClient: ApiClient(tokenStorage: TokenStorage.memory()));
  });

  testWidgets('App loads welcome screen', (tester) async {
    await appState.bootstrap();
    await tester.pumpWidget(const RelieverBusinessApp());
    await tester.pump();

    expect(find.text('Reliever Business'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
