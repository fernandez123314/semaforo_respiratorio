import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('dashboard renders the Phase 1 foundation', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester, onboardingCompleted: true);

    expect(find.text('Semáforo Respiratorio'), findsOneWidget);
    expect(find.text('Aprende a reconocer las señales'), findsOneWidget);
    expect(find.text('Tu familia, en un solo lugar'), findsOneWidget);
    expect(find.text('Conocer el semáforo'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Vacunas'), 300);
    expect(find.text('Vacunas'), findsOneWidget);
    expect(find.text('Crecimiento'), findsOneWidget);
  });

  testWidgets('dashboard tolerates large accessibility text', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      textScaleFactor: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Aprende a reconocer las señales'), findsOneWidget);
  });
}
