import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:semaforo_respiratorio/core/constants/app_routes.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_status_badge.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _pumpWithDatabase(
  WidgetTester tester,
  AppDatabase database,
) async {
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    overrides: [
      todayProvider.overrideWithValue(CalendarDate(2026, 12, 16)),
    ],
  );
}

Future<void> _pushDose(WidgetTester tester, String doseId) async {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).push(AppRoutes.vaccinationDose(doseId));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dose detail shows source fields, record, reasons and review link', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-penta-tercera',
      datePrecision: 'exact',
      administeredOn: '2026-07-20',
      healthFacility: 'Centro de salud Norte',
      notes: 'Registro de prueba',
    );
    await _pumpWithDatabase(tester, database);
    await _pushDose(tester, 'sd-penta-tercera');

    expect(find.text('Detalle de la dosis'), findsOneWidget);
    expect(find.text('Pentavalente'), findsWidgets);
    expect(find.text('Tercera'), findsWidgets);
    expect(find.text('Registrada · datos por revisar'), findsOneWidget);
    expect(
      find.text('Estado organizativo, no indicación clínica'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Hay un registro de esta dosis, pero sus datos o la secuencia no permiten confirmarlo. El registro no se elimina ni se invalida; consulte si necesita aclararlo.',
      ),
      findsOneWidget,
    );
    expect(find.text('Registrar'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Historial'), findsNothing);

    await tester.scrollUntilVisible(find.text('A los 2 meses de la 2da.'), 100);
    expect(find.text('A los 2 meses de la 2da.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Manual Técnico del PAI 2022 · Tabla N.º 3, p. 53'),
      100,
    );
    expect(
      find.text('Manual Técnico del PAI 2022 · Tabla N.º 3, p. 53'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Límite de edad (texto de la fuente)'),
      100,
    );
    expect(find.text('Límite de edad (texto de la fuente)'), findsOneWidget);
    expect(
      find.textContaining('Texto reproducido del Manual Técnico PAI 2022'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('La aplicación no calcula esta fecha'),
      100,
    );
    expect(
      find.textContaining('La aplicación no calcula esta fecha'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text(
        'Depende de Pentavalente · Segunda. Intervalo óptimo indicado en la fuente: A los 2 meses de la 2da.',
      ),
      100,
    );
    expect(
      find.text(
        'Depende de Pentavalente · Segunda. Intervalo óptimo indicado en la fuente: A los 2 meses de la 2da.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Datos registrados'), 100);
    expect(find.text('Datos registrados'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sin verificación oficial'),
      100,
    );
    expect(find.text('Sin verificación oficial'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Información ingresada por ti, sin verificación oficial.'),
      100,
    );
    expect(
      find.text('Información ingresada por ti, sin verificación oficial.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Fecha exacta: 20/07/2026'),
      100,
    );
    expect(find.text('Fecha exacta: 20/07/2026'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Centro de salud Norte'),
      100,
    );
    expect(find.text('Centro de salud Norte'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Registro de prueba'),
      100,
    );
    expect(find.text('Registro de prueba'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ingresado por el cuidador'),
      100,
    );
    expect(find.text('Ingresado por el cuidador'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Motivos de revisión de esta dosis'),
      100,
    );
    expect(
      find.text(
        'No hay registro de la dosis previa en la aplicación. Esto no significa que no se haya administrado.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Revisión profesional'),
      100,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisión profesional'));
    await tester.pumpAndSettle();

    expect(find.text('Revisión profesional'), findsOneWidget);
    expect(
      find.textContaining('La aplicación organiza la información de la fuente'),
      findsOneWidget,
    );
    expect(find.text('Qué llevar'), findsOneWidget);
    expect(find.text('Dónde consultar'), findsOneWidget);
    expect(find.text('Qué no hace la aplicación'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('display-only dose detail shows organizational restriction', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await _pumpWithDatabase(tester, database);
    await _pushDose(tester, 'sd-srp-segunda');

    expect(find.text('Detalle de la dosis'), findsOneWidget);
    expect(
      find.text('Solo informativa; no se evalúa automáticamente.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Asignación del intervalo a esta dosis no confirmada en la fuente',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Esta dosis no se evalúa automáticamente porque la fuente no permite establecer una regla segura. La aplicación no determina si existe contraindicación, prohibición o indicación.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text(
        'La relación del intervalo con esta dosis es una interpretación de formato no confirmada.',
      ),
      100,
    );
    expect(
      find.text(
        'La relación del intervalo con esta dosis es una interpretación de formato no confirmada.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('no vacune'), findsNothing);
    expect(find.textContaining('puede vacun'), findsNothing);
  });

  testWidgets('invalid dose id shows the error state', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await _pumpWithDatabase(tester, database);
    await _pushDose(tester, 'sd-does-not-exist');

    expect(find.text('Dosis no encontrada'), findsOneWidget);
    expect(
      find.text('La dosis solicitada no existe en el esquema activo.'),
      findsOneWidget,
    );
    expect(find.text('Ver calendario'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('60+ months dose detail stays informational and keeps records', (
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
    await _pushDose(tester, 'sd-bcg-unica');

    expect(
      find.text(
        'Este calendario cubre de 0 a 59 meses. La información de la fuente sigue disponible.',
      ),
      findsOneWidget,
    );
    expect(find.byType(VaccinationStatusBadge), findsNothing);
    expect(find.text('Resumen de registros'), findsNothing);
    await tester.scrollUntilVisible(find.text('Datos registrados'), 100);
    expect(find.text('Datos registrados'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fecha exacta: 20/01/2021'),
      100,
    );
    expect(find.text('Fecha exacta: 20/01/2021'), findsOneWidget);
    expect(find.text('Registrar'), findsNothing);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);

    final List<Map<String, Object?>> records = await database.database
        .query('child_vaccination_records');
    expect(records, hasLength(1));
    expect(records.single['administered_on'], '2021-01-20');
  });
}
