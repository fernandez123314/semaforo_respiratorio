import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/child_vaccination_record.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_record_mutation.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_record_rules.dart';

ChildVaccinationRecord _record({
  required int id,
  required String datePrecision,
  required String? administeredOn,
  required DateTime createdAt,
}) {
  return ChildVaccinationRecord(
    id: id,
    childId: 1,
    scheduleVersionId: 'bo-pai-2022',
    scheduledDoseId: 'sd-bcg-unica',
    vaccineId: 'bcg',
    administeredOn: administeredOn,
    datePrecision: datePrecision,
    healthFacility: 'Centro de Salud',
    notes: 'Nota',
    origin: 'caregiver',
    verificationStatus: 'unverified',
    createdAt: createdAt,
    updatedAt: createdAt,
  );
}

void main() {
  test('storage enums and derived verification follow approved values', () {
    expect(
      VaccinationRecordDatePrecision.tryFromStorage('exact'),
      VaccinationRecordDatePrecision.exact,
    );
    expect(
      VaccinationRecordDatePrecision.tryFromStorage('estimated'),
      VaccinationRecordDatePrecision.estimated,
    );
    expect(
      VaccinationRecordDatePrecision.tryFromStorage('unknown'),
      VaccinationRecordDatePrecision.unknown,
    );
    expect(VaccinationRecordDatePrecision.tryFromStorage('other'), isNull);
    expect(
      VaccinationRecordDatePrecision.tryFromStorage(null),
      isNull,
    );

    expect(
      VaccinationRecordOrigin.tryFromStorage('caregiver'),
      VaccinationRecordOrigin.caregiver,
    );
    expect(
      VaccinationRecordOrigin.tryFromStorage('physical_card'),
      VaccinationRecordOrigin.physicalCard,
    );
    expect(VaccinationRecordOrigin.tryFromStorage('other'), isNull);

    expect(
      verificationStatusForRecordOrigin(VaccinationRecordOrigin.caregiver),
      'unverified',
    );
    expect(
      verificationStatusForRecordOrigin(VaccinationRecordOrigin.physicalCard),
      'transcribed',
    );
  });

  test('text normalization trims blanks and enforces the 500-char note limit', () {
    expect(normalizeVaccinationRecordText(null), isNull);
    expect(normalizeVaccinationRecordText('   '), isNull);
    expect(normalizeVaccinationRecordText('  Centro Norte  '), 'Centro Norte');

    final String exactlyLimit = 'a' * 500;
    final String overLimit = 'a' * 501;
    expect(exceedsVaccinationRecordNotesLimit(exactlyLimit), isFalse);
    expect(exceedsVaccinationRecordNotesLimit(' $exactlyLimit '), isFalse);
    expect(exceedsVaccinationRecordNotesLimit(overLimit), isTrue);
    expect(exceedsVaccinationRecordNotesLimit(null), isFalse);
  });

  test('record date validation respects precision, birth date and today', () {
    final CalendarDate birth = CalendarDate(2026, 1, 15);
    final CalendarDate today = CalendarDate(2026, 12, 16);

    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.unknown,
        date: null,
        dateOfBirth: birth,
        today: today,
      ),
      isNull,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.unknown,
        date: CalendarDate(2026, 2, 1),
        dateOfBirth: birth,
        today: today,
      ),
      isNull,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.exact,
        date: null,
        dateOfBirth: birth,
        today: today,
      ),
      VaccinationRecordDateIssue.required,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.estimated,
        date: null,
        dateOfBirth: birth,
        today: today,
      ),
      VaccinationRecordDateIssue.required,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.exact,
        date: CalendarDate(2026, 1, 14),
        dateOfBirth: birth,
        today: today,
      ),
      VaccinationRecordDateIssue.beforeDateOfBirth,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.exact,
        date: CalendarDate(2026, 12, 17),
        dateOfBirth: birth,
        today: today,
      ),
      VaccinationRecordDateIssue.afterToday,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.exact,
        date: birth,
        dateOfBirth: birth,
        today: today,
      ),
      isNull,
    );
    expect(
      validateVaccinationRecordDate(
        precision: VaccinationRecordDatePrecision.estimated,
        date: today,
        dateOfBirth: birth,
        today: today,
      ),
      isNull,
    );
  });

  test('60-month restriction applies only to new records from that age', () {
    final CalendarDate today = CalendarDate(2026, 12, 16);

    expect(
      isNewVaccinationRecordRestricted(
        dateOfBirth: DateTime(2021, 12, 17),
        today: today,
      ),
      isFalse,
    );
    expect(
      isNewVaccinationRecordRestricted(
        dateOfBirth: DateTime(2021, 12, 16),
        today: today,
      ),
      isTrue,
    );
    expect(
      isNewVaccinationRecordRestricted(
        dateOfBirth: DateTime(2020, 1, 1),
        today: today,
      ),
      isTrue,
    );
    expect(
      isNewVaccinationRecordRestricted(
        dateOfBirth: DateTime(2024, 2, 29),
        today: CalendarDate(2029, 2, 27),
      ),
      isFalse,
    );
    expect(
      isNewVaccinationRecordRestricted(
        dateOfBirth: DateTime(2024, 2, 29),
        today: CalendarDate(2029, 2, 28),
      ),
      isTrue,
    );
  });

  test('history sorts known dates descending, unknown last, deterministic ties', () {
    final DateTime base = DateTime.utc(2026, 12, 15, 12);
    final List<ChildVaccinationRecord> records = <ChildVaccinationRecord>[
      _record(
        id: 1,
        datePrecision: 'exact',
        administeredOn: '2026-03-01',
        createdAt: base,
      ),
      _record(
        id: 2,
        datePrecision: 'exact',
        administeredOn: '2026-03-01',
        createdAt: base.add(const Duration(hours: 1)),
      ),
      _record(
        id: 3,
        datePrecision: 'exact',
        administeredOn: '2026-05-01',
        createdAt: base.add(const Duration(hours: 2)),
      ),
      _record(
        id: 4,
        datePrecision: 'estimated',
        administeredOn: '2026-04-01',
        createdAt: base.add(const Duration(hours: 3)),
      ),
      _record(
        id: 5,
        datePrecision: 'unknown',
        administeredOn: null,
        createdAt: base.add(const Duration(hours: 4)),
      ),
      _record(
        id: 6,
        datePrecision: 'unknown',
        administeredOn: null,
        createdAt: base.add(const Duration(hours: 4)),
      ),
      _record(
        id: 7,
        datePrecision: 'exact',
        administeredOn: '2026-02-31',
        createdAt: base.add(const Duration(hours: 5)),
      ),
    ];

    final List<ChildVaccinationRecord> sorted =
        sortVaccinationRecordsForHistory(records);

    expect(
      sorted.map((ChildVaccinationRecord record) => record.id).toList(),
      <int>[3, 4, 2, 1, 7, 6, 5],
    );
  });

  test('record date helper never invents a date for unknown or malformed data', () {
    final ChildVaccinationRecord unknown = _record(
      id: 1,
      datePrecision: 'unknown',
      administeredOn: null,
      createdAt: DateTime.utc(2026, 12, 15),
    );
    expect(recordCalendarDate(unknown), isNull);

    final ChildVaccinationRecord malformed = _record(
      id: 2,
      datePrecision: 'exact',
      administeredOn: '2026-02-31',
      createdAt: DateTime.utc(2026, 12, 15),
    );
    expect(recordCalendarDate(malformed), isNull);

    final ChildVaccinationRecord valid = _record(
      id: 3,
      datePrecision: 'estimated',
      administeredOn: '2026-03-01',
      createdAt: DateTime.utc(2026, 12, 15),
    );
    expect(recordCalendarDate(valid), CalendarDate(2026, 3, 1));
  });

  test('audit snapshot codec is deterministic and excludes derived status', () {
    final ChildVaccinationRecord record = _record(
      id: 9,
      datePrecision: 'exact',
      administeredOn: '2026-01-20',
      createdAt: DateTime(2026, 12, 15, 12),
    );

    final String createdA = VaccinationRecordSnapshotCodec.encodeCreated(
      record,
    );
    final String createdB = VaccinationRecordSnapshotCodec.encodeCreated(
      record,
    );
    expect(createdA, createdB);

    final Map<String, dynamic> created = VaccinationRecordSnapshotCodec.decode(
      createdA,
    );
    expect(created.keys.toList(), <String>['schema', 'after']);
    expect(created['schema'], 1);
    expect(created.containsKey('before'), isFalse);
    final Map<String, dynamic> after =
        created['after'] as Map<String, dynamic>;
    expect(
      after.keys.toList(),
      <String>[
        'id',
        'childId',
        'scheduleVersionId',
        'scheduledDoseId',
        'vaccineId',
        'administeredOn',
        'datePrecision',
        'healthFacility',
        'notes',
        'origin',
        'verificationStatus',
        'createdAt',
        'updatedAt',
      ],
    );
    expect(after['id'], 9);
    expect(after['administeredOn'], '2026-01-20');
    expect(after['verificationStatus'], 'unverified');
    expect(after.containsKey('status'), isFalse);
    expect(after.containsKey('derivedStatus'), isFalse);
    expect(after.containsKey('clinicalStatus'), isFalse);

    final ChildVaccinationRecord updated = _record(
      id: 9,
      datePrecision: 'estimated',
      administeredOn: '2026-02-01',
      createdAt: DateTime(2026, 12, 15, 13),
    );
    final Map<String, dynamic> update = VaccinationRecordSnapshotCodec.decode(
      VaccinationRecordSnapshotCodec.encodeUpdated(record, updated),
    );
    expect(update.keys.toList(), <String>['schema', 'before', 'after']);
    expect(
      (update['before'] as Map<String, dynamic>)['datePrecision'],
      'exact',
    );
    expect(
      (update['after'] as Map<String, dynamic>)['datePrecision'],
      'estimated',
    );

    final Map<String, dynamic> deleted = VaccinationRecordSnapshotCodec.decode(
      VaccinationRecordSnapshotCodec.encodeDeleted(record),
    );
    expect(deleted.keys.toList(), <String>['schema', 'before']);
    expect(deleted.containsKey('after'), isFalse);
    expect(
      (deleted['before'] as Map<String, dynamic>)['id'],
      record.id,
    );
  });
}
