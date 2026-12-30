import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_record_controller.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_view_models.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/child_vaccination_record.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_record_mutation.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_record_rules.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_status.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

VaccinationRecordDraft _draft({
  required int childId,
  String scheduledDoseId = 'sd-bcg-unica',
  String vaccineId = 'bcg',
  CalendarDate? administeredOn,
  bool includeDate = true,
  VaccinationRecordDatePrecision precision =
      VaccinationRecordDatePrecision.exact,
  String? notes = 'Nota inicial',
  VaccinationRecordOrigin origin = VaccinationRecordOrigin.caregiver,
}) {
  return VaccinationRecordDraft(
    childId: childId,
    scheduleVersionId: 'bo-pai-2022',
    scheduledDoseId: scheduledDoseId,
    vaccineId: vaccineId,
    administeredOn: includeDate
        ? (administeredOn ?? CalendarDate(2026, 1, 20))
        : null,
    datePrecision: precision,
    healthFacility: 'Centro de Salud Norte',
    notes: notes,
    origin: origin,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;

  setUp(() async {
    database = await openTestDatabase();
    await seedVaccinationSchedule(database);
  });

  tearDown(() async {
    await database.close();
  });

  ProviderContainer createContainer({CalendarDate? today}) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        todayProvider.overrideWithValue(today ?? CalendarDate(2026, 12, 16)),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<VaccinationChildOverview> loadOverview(
    ProviderContainer container,
    int childId,
    DateTime dateOfBirth,
  ) {
    return container.read(
      vaccinationChildOverviewProvider(
        VaccinationChildQuery(childId: childId, dateOfBirth: dateOfBirth),
      ).future,
    );
  }

  test('create invalidates records, events and overview providers', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ProviderContainer container = createContainer();

    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );
    final VaccinationChildOverview before = await loadOverview(
      container,
      fixture.child.id,
      fixture.child.dateOfBirth,
    );
    expect(before.progress!.registradas, 0);
    expect(before.doseById('sd-bcg-unica')!.record, isNull);

    final ChildVaccinationRecord created = await container
        .read(vaccinationRecordControllerProvider)
        .createRecord(_draft(childId: fixture.child.id));

    expect(created.notes, 'Nota inicial');
    final List<ChildVaccinationRecord> records = await container.read(
      childVaccinationRecordsProvider(fixture.child.id).future,
    );
    expect(records, hasLength(1));
    expect(records.single.id, created.id);

    final List<VaccinationRecordEvent> events = await container.read(
      vaccinationRecordEventsProvider(fixture.child.id).future,
    );
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationRecordEventType.created);

    final VaccinationChildOverview after = await loadOverview(
      container,
      fixture.child.id,
      fixture.child.dateOfBirth,
    );
    expect(after.progress!.registradas, 1);
    final dose = after.doseById('sd-bcg-unica')!;
    expect(dose.record?.id, created.id);
    expect(dose.result.status, VaccinationStatus.completed);
  });

  test('update and delete invalidate providers and keep audit events', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ProviderContainer container = createContainer();
    final controller = container.read(vaccinationRecordControllerProvider);

    final ChildVaccinationRecord created = await controller.createRecord(
      _draft(childId: fixture.child.id),
    );
    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      hasLength(1),
    );

    final ChildVaccinationRecord updated = await controller.updateRecord(
      existing: created,
      update: VaccinationRecordUpdate(
        administeredOn: CalendarDate(2026, 1, 20),
        datePrecision: VaccinationRecordDatePrecision.exact,
        healthFacility: 'Centro Sur',
        notes: 'Nota editada',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );
    expect(updated.notes, 'Nota editada');
    expect(updated.verificationStatus, 'transcribed');
    final List<ChildVaccinationRecord> afterUpdate = await container.read(
      childVaccinationRecordsProvider(fixture.child.id).future,
    );
    expect(afterUpdate.single.notes, 'Nota editada');
    expect(
      await container.read(
        vaccinationRecordEventsProvider(fixture.child.id).future,
      ),
      hasLength(2),
    );

    final ChildVaccinationRecord noOp = await controller.updateRecord(
      existing: updated,
      update: VaccinationRecordUpdate(
        administeredOn: CalendarDate(2026, 1, 20),
        datePrecision: VaccinationRecordDatePrecision.exact,
        healthFacility: 'Centro Sur',
        notes: 'Nota editada',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );
    expect(noOp.updatedAt, updated.updatedAt);
    expect(
      await container.read(
        vaccinationRecordEventsProvider(fixture.child.id).future,
      ),
      hasLength(2),
    );

    await controller.deleteRecord(noOp);
    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );
    final List<VaccinationRecordEvent> events = await container.read(
      vaccinationRecordEventsProvider(fixture.child.id).future,
    );
    expect(events, hasLength(3));
    expect(events.last.eventType, VaccinationRecordEventType.deleted);

    final VaccinationChildOverview overview = await loadOverview(
      container,
      fixture.child.id,
      fixture.child.dateOfBirth,
    );
    expect(overview.progress!.registradas, 0);
    expect(overview.doseById('sd-bcg-unica')!.record, isNull);
  });

  test('controller rejects incoherent dates and notes over the limit', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ProviderContainer container = createContainer();
    final controller = container.read(vaccinationRecordControllerProvider);

    await expectLater(
      controller.createRecord(
        _draft(
          childId: fixture.child.id,
          administeredOn: CalendarDate(2026, 1, 14),
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      controller.createRecord(
        _draft(
          childId: fixture.child.id,
          administeredOn: CalendarDate(2026, 12, 17),
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      controller.createRecord(
        _draft(childId: fixture.child.id, notes: 'x' * 501),
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );
    expect(
      await container.read(
        vaccinationRecordEventsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );
  });

  test('60+ children cannot create new records but existing records remain manageable', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2021, 1, 15),
    );
    final ProviderContainer container = createContainer();

    await expectLater(
      container
          .read(vaccinationRecordControllerProvider)
          .createRecord(_draft(childId: fixture.child.id)),
      throwsA(isA<VaccinationRecordCreationRestrictedException>()),
    );
    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );

    final int recordId = await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2021-01-20',
    );
    final ChildVaccinationRecord existing = (await VaccinationRepository(
      database,
    ).getRecordById(recordId))!;

    final ChildVaccinationRecord updated = await container
        .read(vaccinationRecordControllerProvider)
        .updateRecord(
          existing: existing,
          update: VaccinationRecordUpdate(
            administeredOn: CalendarDate(2021, 1, 20),
            datePrecision: VaccinationRecordDatePrecision.exact,
            healthFacility: 'Centro de Salud Norte',
            notes: 'Editado a los 60+ meses',
            origin: VaccinationRecordOrigin.caregiver,
          ),
        );
    expect(updated.notes, 'Editado a los 60+ meses');

    await container
        .read(vaccinationRecordControllerProvider)
        .deleteRecord(updated);
    expect(
      await container.read(
        childVaccinationRecordsProvider(fixture.child.id).future,
      ),
      isEmpty,
    );
  });
}
