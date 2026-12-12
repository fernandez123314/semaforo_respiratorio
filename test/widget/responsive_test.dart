import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('wide screens use a navigation rail', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      size: const Size(1024, 900),
    );

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Escuela para padres'), findsOneWidget);
  });

  testWidgets('onboarding scrolls on short screens without overflow', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester, size: const Size(360, 640));

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Privacidad desde el primer paso'), findsOneWidget);
  });

  testWidgets('onboarding tolerates large accessibility text', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(
      tester,
      size: const Size(360, 740),
      textScaleFactor: 2,
    );

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Aprende a reconocer las señales'), findsOneWidget);
  });
}
