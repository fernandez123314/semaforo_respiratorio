import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      100,
      maxScrolls: 100,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('child detail shows vaccination card and Ver vacunas switches active child', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final Guardian guardian = await createFixtureGuardian(database);
    final ChildProfile ana = await createFixtureChild(
      database,
      guardian: guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildProfile luis = await createFixtureChild(
      database,
      guardian: guardian,
      firstName: 'Luis',
      lastName: 'Quispe',
      dateOfBirth: DateTime(2024, 6, 10),
    );
    final TestAppHarness harness = await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      database: database,
      overrides: [
        todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
      ],
    );

    expect(harness.preferences.getInt('active_child_id'), ana.id);

    await tester.tap(find.text('Familia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luis Quispe'));
    await tester.pumpAndSettle();

    expect(find.text('Datos de nacimiento'), findsOneWidget);
    await _reveal(tester, find.text('Vacunas'));
    expect(find.text('Vacunas'), findsWidgets);
    await _reveal(
      tester,
      find.text('Resumen organizativo del calendario infantil 0–59 meses.'),
    );
    expect(
      find.text('Resumen organizativo del calendario infantil 0–59 meses.'),
      findsOneWidget,
    );
    await _reveal(
      tester,
      find.text(
        'Los datos de vacunas y registros se guardan localmente y no se envían a servidores.',
      ),
    );
    expect(
      find.text(
        'Los datos de vacunas y registros se guardan localmente y no se envían a servidores.',
      ),
      findsOneWidget,
    );
    await _reveal(tester, find.text('Ver vacunas'));
    expect(find.text('Ver vacunas'), findsOneWidget);

    await tester.tap(find.text('Ver vacunas'));
    await tester.pumpAndSettle();

    expect(find.text('Luis Quispe'), findsWidgets);
    expect(find.text('Resumen de registros'), findsOneWidget);
    expect(harness.preferences.getInt('active_child_id'), luis.id);
    expect(tester.takeException(), isNull);
  });
}
