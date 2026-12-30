import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:semaforo_respiratorio/core/constants/app_routes.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _pump(WidgetTester tester, AppDatabase database) async {
  await seedVaccinationSchedule(database);
  await createFamilyWithChild(database, dateOfBirth: DateTime(2026, 1, 15));
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    size: const Size(320, 568),
    textScaleFactor: 2,
    overrides: [
      todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
    ],
  );
}

Future<void> _pushAndScan(
  WidgetTester tester,
  String location,
  String expectedText,
) async {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).push(location);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);

  if (find.text(expectedText).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(expectedText),
      100,
      maxScrolls: 200,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await Scrollable.ensureVisible(
      tester.element(find.text(expectedText)),
      alignment: 0.5,
    );
  }
  await tester.pumpAndSettle();
  expect(find.text(expectedText), findsWidgets);
  expect(tester.takeException(), isNull);

  for (int i = 0; i < 80; i++) {
    final Finder scrollableFinder = find.byType(Scrollable).first;
    final ScrollableState state = tester.state<ScrollableState>(
      scrollableFinder,
    );
    if (state.position.pixels >= state.position.maxScrollExtent) {
      break;
    }
    await tester.drag(scrollableFinder, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  expect(tester.takeException(), isNull);

  final BuildContext innerContext = tester.element(
    find.byType(Scaffold).last,
  );
  GoRouter.of(innerContext).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('CP5 vaccination screens tolerate small screens and large text', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await _pump(tester, database);

    await _pushAndScan(
      tester,
      AppRoutes.vaccination,
      'Resumen de registros',
    );
    await _pushAndScan(
      tester,
      AppRoutes.vaccinationCalendar,
      'Calendario de vacunas',
    );
    await _pushAndScan(
      tester,
      AppRoutes.vaccinationDose('sd-penta-tercera'),
      'Detalle de la dosis',
    );
    await _pushAndScan(
      tester,
      AppRoutes.vaccinationSources,
      'Tabla N.º 3: 35 filas por vacuna',
    );
    await _pushAndScan(
      tester,
      AppRoutes.vaccinationReview,
      'Revisión profesional',
    );

    expect(tester.takeException(), isNull);
  });
}
