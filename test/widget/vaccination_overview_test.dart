import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_dose_tile.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_status_badge.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _openVaccinationFromDashboard(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('Vacunas'), 300);
  await tester.tap(find.text('Vacunas'));
  await tester.pumpAndSettle();
}

Future<void> _pumpWithDatabase(
  WidgetTester tester,
  AppDatabase database, {
  Map<String, Object> initialPreferences = const <String, Object>{},
  CalendarDate? today,
}) async {
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    initialPreferences: initialPreferences,
    overrides: [
      todayProvider.overrideWithValue(today ?? CalendarDate(2026, 12, 16)),
    ],
  );
}

void main() {
  testWidgets('overview shows no-active-child neutral empty state', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    await _pumpWithDatabase(tester, database);

    await _openVaccinationFromDashboard(tester);

    expect(find.text('Primero elige un perfil'), findsOneWidget);
    expect(
      find.text(
        'Agrega o selecciona un niño o niña en Familia para ver su calendario de vacunas.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ir a Familia'), findsOneWidget);
    expect(find.byType(DropdownButton<Object?>), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ir a Familia'));
    await tester.pumpAndSettle();
    expect(find.text('Tu familia'), findsOneWidget);
  });

  testWidgets('overview shows summary, items and read-only actions', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await _pumpWithDatabase(tester, database);

    await _openVaccinationFromDashboard(tester);

    expect(find.text('Ana Quispe'), findsOneWidget);
    expect(find.text('PAI Bolivia 2022 · Tabla N.º 3'), findsOneWidget);
    expect(find.text('Resumen de registros'), findsOneWidget);
    expect(find.text('Dosis del calendario'), findsOneWidget);
    expect(
      find.textContaining('Este resumen organiza tus registros.'),
      findsOneWidget,
    );
    expect(find.byType(VaccinationDoseTile), findsWidgets);
    expect(find.text('Registrar'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Historial'), findsNothing);
    expect(find.text('Carné'), findsNothing);

    await tester.tap(find.byType(VaccinationDoseTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Detalle de la dosis'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Ver calendario'), 300);
    expect(find.text('Ver calendario'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Fuentes del esquema'), 300);
    expect(find.text('Fuentes del esquema'), findsOneWidget);
    expect(find.text('Registrar'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Historial'), findsNothing);
  });

  testWidgets('overview for 60+ months shows scope notice and no buckets', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2021, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2021-01-20',
    );
    await _pumpWithDatabase(tester, database);

    await _openVaccinationFromDashboard(tester);

    expect(
      find.text(
        'Este calendario cubre de 0 a 59 meses. La información de la fuente sigue disponible.',
      ),
      findsOneWidget,
    );
    expect(find.text('Resumen de registros'), findsNothing);
    expect(find.text('Dosis del calendario'), findsNothing);
    expect(find.byType(VaccinationStatusBadge), findsNothing);
    expect(find.byType(VaccinationDoseTile), findsNothing);
    expect(find.text('Ver calendario'), findsOneWidget);
    expect(find.text('Fuentes del esquema'), findsOneWidget);

    final List<Map<String, Object?>> records = await database.database
        .query('child_vaccination_records');
    expect(records, hasLength(1));
    expect(records.single['administered_on'], '2021-01-20');
    expect(tester.takeException(), isNull);
  });
}
