import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('learn and family tabs render their previews', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester, onboardingCompleted: true);

    await tester.tap(find.text('Aprender'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Escuela para padres'), findsOneWidget);
    expect(find.text('Estamos preparando la biblioteca'), findsOneWidget);

    await tester.tap(find.text('Familia'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Tu familia'), findsOneWidget);
    expect(find.text('Perfiles en preparación'), findsOneWidget);
  });

  testWidgets('settings switches to dark mode', (WidgetTester tester) async {
    await pumpSemaforoApp(tester, onboardingCompleted: true);

    await tester.tap(find.byTooltip('Abrir ajustes'));
    await tester.pumpAndSettle();

    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Apariencia'), findsOneWidget);

    await tester.tap(find.text('Oscuro'));
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(find.text('Oscuro'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('module tile opens the preview screen', (
    WidgetTester tester,
  ) async {
    await pumpSemaforoApp(tester, onboardingCompleted: true);

    await tester.scrollUntilVisible(find.text('Vacunas'), 300);
    await tester.tap(find.text('Vacunas'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('En preparación'), findsWidgets);
    expect(find.text('Vacunas'), findsWidgets);
  });
}
