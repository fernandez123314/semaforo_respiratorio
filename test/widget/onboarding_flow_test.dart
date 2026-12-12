import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('onboarding leads to the dashboard after acknowledgment', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester);

    expect(find.text('Cada respiro cuenta'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Aprende a reconocer las señales'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Privacidad desde el primer paso'), findsOneWidget);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();

    expect(find.text('Tu familia, en un solo lugar'), findsOneWidget);
    expect(find.text('Aprende a reconocer las señales'), findsOneWidget);
  });

  testWidgets('acknowledgment is required before finishing onboarding', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();

    expect(find.text('Marca la casilla para continuar.'), findsOneWidget);
    expect(find.text('Tu familia, en un solo lugar'), findsNothing);
  });
}
