import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:semaforo_respiratorio/core/constants/app_routes.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/child_vaccination_record.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_record_mutation.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_record_rules.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_status_badge.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

Future<void> _pumpWithDatabase(
  WidgetTester tester,
  AppDatabase database, {
  CalendarDate? today,
}) async {
  await pumpSemaforoApp(
    tester,
    onboardingCompleted: true,
    database: database,
    overrides: [
      todayProvider.overrideWithValue(today ?? CalendarDate(2026, 12, 16)),
    ],
  );
}

Future<void> _push(WidgetTester tester, String location) async {
  final BuildContext context = tester.element(find.byType(Scaffold).first);
  GoRouter.of(context).push(location);
  await tester.pumpAndSettle();
}

Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    250,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

Future<void> _dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'register, edit and delete a dose from the dose detail flow with audit events',
    (WidgetTester tester) async {
      final AppDatabase database = await openTestDatabase();
      await seedVaccinationSchedule(database);
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
        dateOfBirth: DateTime(2026, 1, 15),
      );
      await _pumpWithDatabase(tester, database);

      await _push(tester, AppRoutes.vaccinationDose('sd-bcg-unica'));
      expect(find.text('Detalle de la dosis'), findsOneWidget);
      await _reveal(tester, find.text('Registrar dosis'));
      expect(find.text('Sin registro documentado'), findsOneWidget);
      expect(find.text('Registrar dosis'), findsOneWidget);

      await tester.tap(find.text('Registrar dosis'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar dosis'), findsOneWidget);
      expect(find.text('Sin verificación oficial'), findsOneWidget);

      await _reveal(tester, find.text('Guardar registro'));
      await tester.tap(find.text('Guardar registro'));
      await tester.pumpAndSettle();
      expect(
        find.text('Selecciona una fecha o elige «No recuerdo».'),
        findsOneWidget,
      );

      await _reveal(tester, find.text('Selecciona una fecha'));
      await tester.tap(find.text('Selecciona una fecha'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Aceptar'));
      await tester.pumpAndSettle();
      expect(find.text('16/12/2026'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Centro de Salud Norte',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Dosis registrada en el control',
      );
      await _reveal(tester, find.widgetWithText(ChoiceChip, 'Transcrito del carné físico'));
      await tester.tap(
        find.widgetWithText(ChoiceChip, 'Transcrito del carné físico'),
      );
      await tester.pumpAndSettle();
      await _reveal(tester, find.text('Guardar registro'));
      await tester.tap(find.text('Guardar registro'));
      await tester.pumpAndSettle();

      expect(find.text('Registro guardado.'), findsOneWidget);
      await _dismissSnackBar(tester);
      expect(find.text('Detalle de la dosis'), findsOneWidget);
      await _reveal(tester, find.text('Datos registrados'));
      expect(find.text('Datos registrados'), findsOneWidget);
      expect(find.text('Sin verificación oficial'), findsWidgets);
      expect(find.text('Dosis registrada en el control'), findsOneWidget);
      expect(find.text('Centro de Salud Norte'), findsOneWidget);
      expect(find.text('Fecha exacta: 16/12/2026'), findsOneWidget);
      expect(find.text('Transcrito del carné físico'), findsOneWidget);
      await _reveal(tester, find.text('Editar registro'));
      expect(find.text('Editar registro'), findsOneWidget);

      final VaccinationRepository repository = VaccinationRepository(database);
      ChildVaccinationRecord saved = (await repository.getRecordForDose(
        fixture.child.id,
        'sd-bcg-unica',
      ))!;
      expect(saved.origin, 'physical_card');
      expect(saved.verificationStatus, 'transcribed');
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(1),
      );

      await tester.tap(find.text('Editar registro'));
      await tester.pumpAndSettle();
      expect(find.text('Editar registro'), findsOneWidget);
      expect(find.text('Guardar cambios'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Nota editada',
      );
      await _reveal(tester, find.text('Guardar cambios'));
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.text('Registro actualizado.'), findsOneWidget);
      await _dismissSnackBar(tester);
      await _reveal(tester, find.text('Nota editada'));
      expect(find.text('Nota editada'), findsOneWidget);

      saved = (await repository.getRecordById(saved.id))!;
      expect(saved.notes, 'Nota editada');
      final DateTime updatedAt = saved.updatedAt;
      final List<VaccinationRecordEvent> eventsAfterUpdate = await repository
          .listEventsForChild(fixture.child.id);
      expect(eventsAfterUpdate, hasLength(2));
      expect(
        eventsAfterUpdate.last.eventType,
        VaccinationRecordEventType.updated,
      );

      await tester.tap(find.text('Editar registro'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 5));
      await _reveal(tester, find.text('Guardar cambios'));
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.text('Registro actualizado.'), findsOneWidget);
      await _dismissSnackBar(tester);
      saved = (await repository.getRecordById(saved.id))!;
      expect(saved.updatedAt, updatedAt);
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(2),
      );

      await tester.tap(find.text('Editar registro'));
      await tester.pumpAndSettle();
      await _reveal(tester, find.text('Eliminar registro'));
      await tester.tap(find.text('Eliminar registro'));
      await tester.pumpAndSettle();
      expect(find.text('Eliminar registro'), findsWidgets);
      expect(
        find.text(
          'El registro se eliminará de este dispositivo y dejará de aparecer en el historial. Esta acción no se puede deshacer.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();

      expect(find.text('Registro eliminado.'), findsOneWidget);
      await _dismissSnackBar(tester);
      expect(find.text('Detalle de la dosis'), findsOneWidget);
      expect(await repository.getRecordById(saved.id), isNull);
      expect(
        await repository.getRecordForDose(fixture.child.id, 'sd-bcg-unica'),
        isNull,
      );
      final List<VaccinationRecordEvent> eventsAfterDelete = await repository
          .listEventsForChild(fixture.child.id);
      expect(eventsAfterDelete, hasLength(3));
      expect(
        eventsAfterDelete.last.eventType,
        VaccinationRecordEventType.deleted,
      );
      await _reveal(tester, find.text('Sin registro documentado'));
      expect(find.text('Sin registro documentado'), findsOneWidget);
      expect(find.text('Registrar dosis'), findsOneWidget);
    },
  );

  testWidgets('history lists recorded doses newest first and allows delete', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final VaccinationRepository repository = VaccinationRepository(database);
    await repository.createRecord(
      VaccinationRecordDraft(
        childId: fixture.child.id,
        scheduleVersionId: 'bo-pai-2022',
        scheduledDoseId: 'sd-bcg-unica',
        vaccineId: 'bcg',
        administeredOn: CalendarDate(2026, 1, 20),
        datePrecision: VaccinationRecordDatePrecision.exact,
        healthFacility: 'Centro Norte',
        notes: 'Primera dosis',
        origin: VaccinationRecordOrigin.caregiver,
      ),
    );
    await repository.createRecord(
      VaccinationRecordDraft(
        childId: fixture.child.id,
        scheduleVersionId: 'bo-pai-2022',
        scheduledDoseId: 'sd-penta-primera',
        vaccineId: 'pentavalente',
        administeredOn: null,
        datePrecision: VaccinationRecordDatePrecision.unknown,
        notes: 'Sin fecha recordada',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );
    await _pumpWithDatabase(tester, database);

    await _push(tester, AppRoutes.vaccinationHistory);
    expect(find.text('Historial de registros'), findsOneWidget);
    expect(find.text('Editar registro'), findsWidgets);
    expect(find.text('Eliminar registro'), findsWidgets);
    await _reveal(tester, find.text('Fecha exacta: 20/01/2026'));
    expect(find.text('Fecha exacta: 20/01/2026'), findsOneWidget);
    expect(find.text('Sin verificación oficial'), findsWidgets);
    await _reveal(tester, find.text('Sin fecha recordada'));
    expect(find.text('Sin fecha recordada'), findsOneWidget);
    expect(find.text('Fecha desconocida'), findsOneWidget);
    expect(find.text('Sin verificación oficial'), findsWidgets);
    expect(find.byType(VaccinationStatusBadge), findsNothing);
    await _reveal(tester, find.text('Eliminar registro').last);
    await tester.tap(find.text('Eliminar registro').last);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'El registro se eliminará de este dispositivo y dejará de aparecer en el historial. Esta acción no se puede deshacer.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await repository.listRecordsForChild(fixture.child.id), hasLength(2));

    await _reveal(tester, find.text('Eliminar registro').last);
    await tester.tap(find.text('Eliminar registro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Registro eliminado.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Fecha exacta: 20/01/2026'),
      -250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Fecha exacta: 20/01/2026'), findsOneWidget);
    expect(find.text('Fecha desconocida'), findsNothing);
    expect(
      await repository.listRecordsForChild(fixture.child.id),
      hasLength(1),
    );
    expect(
      await repository.listEventsForChild(fixture.child.id),
      hasLength(3),
    );
  });

  testWidgets('duplicate dose route offers editing the existing record', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final int recordId = await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2026-02-01',
      notes: 'Existente',
    );
    await _pumpWithDatabase(tester, database);

    await _push(
      tester,
      AppRoutes.vaccinationRecordNewForDose('sd-bcg-unica'),
    );
    expect(find.text('Esta dosis ya tiene un registro'), findsOneWidget);
    expect(
      find.text(
        'Solo puede existir un registro por dosis y niño o niña. Puedes editar el registro existente.',
      ),
      findsOneWidget,
    );
    expect(find.text('Guardar registro'), findsNothing);

    await tester.tap(find.text('Editar registro'));
    await tester.pumpAndSettle();
    expect(find.text('Editar registro'), findsWidgets);
    expect(find.text('Existente'), findsOneWidget);
    expect(
      await VaccinationRepository(database).getRecordById(recordId),
      isNotNull,
    );
  });

  testWidgets(
    '60+ months blocks new registration but preserves history and editing',
    (WidgetTester tester) async {
      final AppDatabase database = await openTestDatabase();
      await seedVaccinationSchedule(database);
      final VaccinationFamilyFixture fixture = await createFamilyWithChild(
        database,
        dateOfBirth: DateTime(2021, 1, 15),
      );
      final int recordId = await insertChildVaccinationRecord(
        database,
        childId: fixture.child.id,
        scheduledDoseId: 'sd-bcg-unica',
        datePrecision: 'exact',
        administeredOn: '2021-01-20',
        notes: 'Registro previo',
      );
      await _pumpWithDatabase(tester, database);

      await _push(tester, AppRoutes.vaccinationDose('sd-penta-primera'));
      await _reveal(tester, find.text('Sin registro documentado'));
      expect(find.text('Registrar dosis'), findsNothing);
      expect(
        find.text(
          'El registro de nuevas dosis está disponible para niños y niñas de 0 a 59 meses. Los registros existentes se conservan y pueden editarse o eliminarse.',
        ),
        findsOneWidget,
      );

      await _push(
        tester,
        AppRoutes.vaccinationRecordNewForDose('sd-penta-primera'),
      );
      expect(find.text('Registro nuevo no disponible'), findsOneWidget);
      expect(find.text('Guardar registro'), findsNothing);

      await _push(tester, AppRoutes.vaccinationHistory);
      expect(find.text('Historial de registros'), findsOneWidget);
      expect(find.text('Registro previo'), findsOneWidget);
      expect(find.text('Sin verificación oficial'), findsOneWidget);
      expect(find.byType(VaccinationStatusBadge), findsNothing);

      await _reveal(tester, find.text('Editar registro'));
      await tester.tap(find.text('Editar registro'));
      await tester.pumpAndSettle();
      expect(find.text('Editar registro'), findsWidgets);
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'Editado después de los 60 meses',
      );
      await _reveal(tester, find.text('Guardar cambios'));
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.text('Registro actualizado.'), findsOneWidget);
      await _dismissSnackBar(tester);
      expect(find.text('Editado después de los 60 meses'), findsOneWidget);

      final VaccinationRepository repository = VaccinationRepository(database);
      final ChildVaccinationRecord reloaded =
          (await repository.getRecordById(recordId))!;
      expect(reloaded.notes, 'Editado después de los 60 meses');
      expect(
        await repository.listEventsForChild(fixture.child.id),
        hasLength(1),
      );
    },
  );

  testWidgets('missing record edit route shows not found state', (
    WidgetTester tester,
  ) async {
    final AppDatabase database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await _pumpWithDatabase(tester, database);

    await _push(tester, AppRoutes.vaccinationRecordEdit(9999));
    expect(find.text('Registro no encontrado'), findsOneWidget);
    expect(find.text('Guardar cambios'), findsNothing);
  });
}
