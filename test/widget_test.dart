import 'package:flutter_test/flutter_test.dart';
import 'package:chat_crms_app/main.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('Smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MyApp(),
      ),
    );

    expect(find.text('Chat CRM App Initialized'), findsOneWidget);
  });
}
