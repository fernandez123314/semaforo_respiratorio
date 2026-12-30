import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/utils/app_date_utils.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/child_vaccination_record.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_record_mutation.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_record_rules.dart';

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
  String? healthFacility = 'Centro de Salud Norte',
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
    healthFacility: healthFacility,
    notes: notes,
    origin: origin,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late VaccinationRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    repository = VaccinationRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('create persists normalized values, derives verification, writes event', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );

    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(
        childId: fixture.child.id,
        healthFacility: '  Centro de Salud Norte  ',
        notes: '  Nota inicial  ',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );

    expect(created.id, greaterThan(0));
    expect(created.childId, fixture.child.id);
    expect(created.scheduleVersionId, 'bo-pai-2022');
    expect(created.scheduledDoseId, 'sd-bcg-unica');
    expect(created.vaccineId, 'bcg');
    expect(created.administeredOn, '2026-01-20');
    expect(created.datePrecision, 'exact');
    expect(created.healthFacility, 'Centro de Salud Norte');
    expect(created.notes, 'Nota inicial');
    expect(created.origin, 'physical_card');
    expect(created.verificationStatus, 'transcribed');
    expect(created.createdAt, created.updatedAt);

    final ChildVaccinationRecord? lookedUp = await repository.getRecordForDose(
      fixture.child.id,
      'sd-bcg-unica',
    );
    expect(lookedUp, isNotNull);
    expect(lookedUp!.id, created.id);
    expect(lookedUp.notes, 'Nota inicial');
    expect(lookedUp.verificationStatus, 'transcribed');

    final List<VaccinationRecordEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(1));
    final VaccinationRecordEvent event = events.single;
    expect(event.eventType, VaccinationRecordEventType.created);
    expect(event.recordId, created.id);
    expect(event.childId, fixture.child.id);
    expect(event.createdAt, created.createdAt);

    final Map<String, dynamic> snapshot =
        VaccinationRecordSnapshotCodec.decode(event.snapshotJson);
    expect(snapshot.keys.toList(), <String>['schema', 'after']);
    expect(snapshot['schema'], VaccinationRecordSnapshotCodec.schemaVersion);
    final Map<String, dynamic> after =
        snapshot['after'] as Map<String, dynamic>;
    expect(after['id'], created.id);
    expect(after['notes'], 'Nota inicial');
    expect(after['origin'], 'physical_card');
    expect(after['verificationStatus'], 'transcribed');
    expect(after.containsKey('status'), isFalse);
    expect(after.containsKey('derivedStatus'), isFalse);
  });

  test('create supports unknown precision and rejects incoherent drafts', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );

    final ChildVaccinationRecord unknown = await repository.createRecord(
      _draft(
        childId: fixture.child.id,
        includeDate: false,
        administeredOn: null,
        precision: VaccinationRecordDatePrecision.unknown,
        healthFacility: '   ',
        notes: '   ',
        origin: VaccinationRecordOrigin.caregiver,
      ),
    );
    expect(unknown.administeredOn, isNull);
    expect(unknown.datePrecision, 'unknown');
    expect(unknown.healthFacility, isNull);
    expect(unknown.notes, isNull);
    expect(unknown.verificationStatus, 'unverified');

    await expectLater(
      repository.createRecord(
        _draft(
          childId: fixture.child.id,
          scheduledDoseId: 'sd-penta-primera',
          vaccineId: 'pentavalente',
          includeDate: false,
          administeredOn: null,
          precision: VaccinationRecordDatePrecision.exact,
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      repository.createRecord(
        _draft(
          childId: fixture.child.id,
          scheduledDoseId: 'sd-penta-primera',
          vaccineId: 'pentavalente',
          administeredOn: CalendarDate(2026, 1, 20),
          precision: VaccinationRecordDatePrecision.unknown,
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );
    await expectLater(
      repository.createRecord(
        _draft(
          childId: fixture.child.id,
          scheduledDoseId: 'sd-penta-primera',
          vaccineId: 'pentavalente',
          notes: 'x' * 501,
        ),
      ),
      throwsA(isA<ArgumentError>()),
    );

    final List<ChildVaccinationRecord> records = await repository
        .listRecordsForChild(fixture.child.id);
    expect(records, hasLength(1));
    final List<VaccinationRecordEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(1));
  });

  test('duplicate detection is exact child and scheduled dose only', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final otherChild = await createFixtureChild(
      database,
      guardian: fixture.guardian,
      firstName: 'Luis',
      dateOfBirth: DateTime(2026, 2, 1),
    );
    final ChildVaccinationRecord first = await repository.createRecord(
      _draft(childId: fixture.child.id),
    );

    await expectLater(
      repository.createRecord(
        _draft(
          childId: fixture.child.id,
          healthFacility: 'Otro centro',
          notes: 'Intento duplicado',
        ),
      ),
      throwsA(
        isA<DuplicateVaccinationRecordException>().having(
          (DuplicateVaccinationRecordException error) => error.existing.id,
          'existing.id',
          first.id,
        ),
      ),
    );

    final ChildVaccinationRecord otherDose = await repository.createRecord(
      _draft(
        childId: fixture.child.id,
        scheduledDoseId: 'sd-penta-primera',
        vaccineId: 'pentavalente',
      ),
    );
    final ChildVaccinationRecord otherChildRecord = await repository
        .createRecord(_draft(childId: otherChild.id));

    expect(otherDose.id, isNot(first.id));
    expect(otherChildRecord.id, isNot(first.id));
    expect(await repository.listRecordsForChild(fixture.child.id), hasLength(2));
    expect(
      await repository.listEventsForChild(fixture.child.id),
      hasLength(2),
      reason: 'A rejected duplicate must not write an audit event.',
    );
  });

  test('update changes values, derives verification and snapshots before/after', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(childId: fixture.child.id),
    );
    final DateTime createdUpdatedAt = created.updatedAt;
    await Future<void>.delayed(const Duration(milliseconds: 5));

    final ChildVaccinationRecord updated = await repository.updateRecord(
      created.id,
      VaccinationRecordUpdate(
        administeredOn: CalendarDate(2026, 2, 1),
        datePrecision: VaccinationRecordDatePrecision.estimated,
        healthFacility: '  Centro Sur  ',
        notes: '  Nota actualizada  ',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );

    expect(updated.id, created.id);
    expect(updated.childId, created.childId);
    expect(updated.scheduleVersionId, created.scheduleVersionId);
    expect(updated.scheduledDoseId, created.scheduledDoseId);
    expect(updated.vaccineId, created.vaccineId);
    expect(updated.administeredOn, '2026-02-01');
    expect(updated.datePrecision, 'estimated');
    expect(updated.healthFacility, 'Centro Sur');
    expect(updated.notes, 'Nota actualizada');
    expect(updated.origin, 'physical_card');
    expect(updated.verificationStatus, 'transcribed');
    expect(updated.createdAt, created.createdAt);
    expect(updated.updatedAt.isAfter(createdUpdatedAt), isTrue);

    final ChildVaccinationRecord? reloaded = await repository.getRecordById(
      created.id,
    );
    expect(reloaded, isNotNull);
    expect(reloaded!.notes, 'Nota actualizada');
    expect(reloaded.updatedAt, updated.updatedAt);

    final List<VaccinationRecordEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(2));
    final VaccinationRecordEvent event = events.last;
    expect(event.eventType, VaccinationRecordEventType.updated);
    expect(event.recordId, created.id);
    final Map<String, dynamic> snapshot =
        VaccinationRecordSnapshotCodec.decode(event.snapshotJson);
    expect(snapshot.keys.toList(), <String>['schema', 'before', 'after']);
    final Map<String, dynamic> before =
        snapshot['before'] as Map<String, dynamic>;
    final Map<String, dynamic> after =
        snapshot['after'] as Map<String, dynamic>;
    expect(before['datePrecision'], 'exact');
    expect(before['administeredOn'], '2026-01-20');
    expect(before['healthFacility'], 'Centro de Salud Norte');
    expect(before['notes'], 'Nota inicial');
    expect(before['origin'], 'caregiver');
    expect(before['verificationStatus'], 'unverified');
    expect(after['datePrecision'], 'estimated');
    expect(after['administeredOn'], '2026-02-01');
    expect(after['notes'], 'Nota actualizada');
    expect(after['verificationStatus'], 'transcribed');
  });

  test('no-op update keeps updated_at and writes no event', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(
        childId: fixture.child.id,
        administeredOn: CalendarDate(2026, 1, 20),
        precision: VaccinationRecordDatePrecision.exact,
        healthFacility: 'Centro de Salud Norte',
        notes: 'Nota inicial',
        origin: VaccinationRecordOrigin.caregiver,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));

    final ChildVaccinationRecord unchanged = await repository.updateRecord(
      created.id,
      VaccinationRecordUpdate(
        administeredOn: CalendarDate(2026, 1, 20),
        datePrecision: VaccinationRecordDatePrecision.exact,
        healthFacility: '  Centro de Salud Norte  ',
        notes: '  Nota inicial  ',
        origin: VaccinationRecordOrigin.caregiver,
      ),
    );

    expect(unchanged.updatedAt, created.updatedAt);
    final ChildVaccinationRecord? reloaded = await repository.getRecordById(
      created.id,
    );
    expect(reloaded!.updatedAt, created.updatedAt);
    expect(
      await repository.listEventsForChild(fixture.child.id),
      hasLength(1),
    );
  });

  test('missing record raises not-found without writing events', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );

    await expectLater(
      repository.updateRecord(
        9999,
        VaccinationRecordUpdate(
          administeredOn: CalendarDate(2026, 1, 20),
          datePrecision: VaccinationRecordDatePrecision.exact,
          origin: VaccinationRecordOrigin.caregiver,
        ),
      ),
      throwsA(isA<VaccinationRecordNotFoundException>()),
    );
    await expectLater(
      repository.deleteRecord(9999),
      throwsA(isA<VaccinationRecordNotFoundException>()),
    );
    expect(
      await repository.listEventsForChild(fixture.child.id),
      isEmpty,
    );
  });

  test('delete hard-deletes while retaining the audit snapshot', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(
        childId: fixture.child.id,
        notes: 'Se conserva en auditoria',
        origin: VaccinationRecordOrigin.physicalCard,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));

    await repository.deleteRecord(created.id);

    expect(await repository.getRecordById(created.id), isNull);
    expect(
      await repository.getRecordForDose(fixture.child.id, 'sd-bcg-unica'),
      isNull,
    );
    expect(await repository.listRecordsForChild(fixture.child.id), isEmpty);

    final List<VaccinationRecordEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(2));
    expect(events.first.eventType, VaccinationRecordEventType.created);
    final VaccinationRecordEvent deleted = events.last;
    expect(deleted.eventType, VaccinationRecordEventType.deleted);
    expect(deleted.recordId, created.id);
    expect(deleted.childId, fixture.child.id);

    final Map<String, dynamic> snapshot =
        VaccinationRecordSnapshotCodec.decode(deleted.snapshotJson);
    expect(snapshot.keys.toList(), <String>['schema', 'before']);
    expect(snapshot.containsKey('after'), isFalse);
    final Map<String, dynamic> before =
        snapshot['before'] as Map<String, dynamic>;
    expect(before['id'], created.id);
    expect(before['notes'], 'Se conserva en auditoria');
    expect(before['origin'], 'physical_card');
    expect(before['verificationStatus'], 'transcribed');

    await expectLater(
      repository.deleteRecord(created.id),
      throwsA(isA<VaccinationRecordNotFoundException>()),
    );
    expect(
      await repository.listEventsForChild(fixture.child.id),
      hasLength(2),
    );
  });

  test('create and delete roll back when the audit event cannot be written', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(childId: fixture.child.id),
    );

    await database.database.execute('DROP TABLE vaccination_record_events');

    await expectLater(
      repository.createRecord(
        _draft(
          childId: fixture.child.id,
          scheduledDoseId: 'sd-penta-primera',
          vaccineId: 'pentavalente',
        ),
      ),
      throwsA(anything),
    );
    final List<Map<String, Object?>> afterFailedCreate = await database
        .database
        .query(
          'child_vaccination_records',
          where: 'scheduled_dose_id = ?',
          whereArgs: <Object?>['sd-penta-primera'],
        );
    expect(afterFailedCreate, isEmpty);

    await expectLater(
      repository.deleteRecord(created.id),
      throwsA(anything),
    );
    expect(await repository.getRecordById(created.id), isNotNull);
  });

  test('records and audit events persist after closing and reopening', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_records_persist_',
    );
    await database.close();

    final String path = p.join(directory.path, 'records.db');
    database = await openTestDatabase(path: path);
    await seedVaccinationSchedule(database);
    repository = VaccinationRepository(database);
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ChildVaccinationRecord created = await repository.createRecord(
      _draft(childId: fixture.child.id, notes: 'Persistente'),
    );
    await database.close();

    database = await openTestDatabase(path: path);
    repository = VaccinationRepository(database);

    final ChildVaccinationRecord? reloaded = await repository.getRecordById(
      created.id,
    );
    expect(reloaded, isNotNull);
    expect(reloaded!.notes, 'Persistente');
    expect(reloaded.administeredOn, '2026-01-20');
    final List<VaccinationRecordEvent> events = await repository
        .listEventsForChild(fixture.child.id);
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationRecordEventType.created);
    expect(
      AppDateUtils.serializeDate(reloaded.createdAt),
      isNotEmpty,
    );

    await database.close();
    if (directory.existsSync()) {
      await directory.delete(recursive: true);
    }
    database = await openTestDatabase();
  });
}
