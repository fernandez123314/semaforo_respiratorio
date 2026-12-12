import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('navigating to the traffic light tab renders content', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester, onboardingCompleted: true);

    await tester.tap(find.text('Semáforo'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Semáforo respiratorio'), findsOneWidget);
  });
}
