import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/pump_app.dart';

const List<String> _vaccinationTables = <String>[
  'schedule_versions',
  'vaccines',
  'source_table_rows',
  'scheduled_doses',
  'dose_dependencies',
  'child_vaccination_records',
  'vaccination_card_attachments',
  'vaccination_record_events',
  'vaccination_card_attachment_events',
];

const List<String> _vaccinationIndexes = <String>[
  'idx_schedule_versions_one_active',
  'idx_source_rows_version',
  'idx_source_rows_vaccine',
  'idx_scheduled_doses_version',
  'idx_dose_dependencies_depends_on',
  'idx_vaccination_records_child',
  'idx_vaccination_records_dose',
  'idx_card_attachments_child',
  'idx_vaccination_events_child',
  'idx_card_attachment_events_child',
];

const String _timestamp = '2026-01-01T00:00:00.000';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  test('fresh database opens at v4 with all vaccination objects', () async {
    final AppDatabase appDatabase = await openTestDatabase();
    addTearDown(appDatabase.close);

    expect(AppDatabase.schemaVersion, 4);
    expect(await appDatabase.userVersion(), 4);
    expect(await appDatabase.foreignKeysEnabled(), isTrue);

    final Set<Object?> tables = await _objectNames(appDatabase, 'table');
    expect(tables, containsAll(_vaccinationTables));
    expect(tables, containsAll(<String>['guardians', 'children']));

    final Set<Object?> indexes = await _objectNames(appDatabase, 'index');
    expect(indexes, containsAll(_vaccinationIndexes));
    expect(indexes, containsAll(<String>['idx_children_guardian_id']));
    expect(indexes, containsAll(<String>['idx_children_name']));

    final List<Map<String, Object?>> violations = await appDatabase.database
        .rawQuery('PRAGMA foreign_key_check');
    expect(violations, isEmpty);

    for (final String table in _vaccinationTables) {
      final List<Map<String, Object?>> rows = await appDatabase.database
          .rawQuery('SELECT COUNT(*) AS count FROM $table');
      expect(
        rows.single['count'],
        0,
        reason: '$table must not be seeded in Checkpoint 1',
      );
    }
  });

  test('a v2 database migrates to v4 and preserves Phase 2 data', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_v2_v4_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final String path = p.join(directory.path, 'phase2.db');
    final Database legacy = await _createLegacyDatabase(path, version: 2);
    final int childId = await _insertLegacyFamily(legacy);
    await legacy.close();

    final AppDatabase migrated = await openTestDatabase(path: path);

    expect(await migrated.userVersion(), 4);
    expect(await migrated.foreignKeysEnabled(), isTrue);
    expect(
      await _objectNames(migrated, 'table'),
      containsAll(_vaccinationTables),
    );

    final GuardianRepository guardianRepository = GuardianRepository(migrated);
    final ChildRepository childRepository = ChildRepository(migrated);
    final guardian = await guardianRepository.getGuardian();
    final List<ChildProfile> children = await childRepository.listChildren(
      guardian!.id,
    );

    expect(guardian.fullName, 'Elena Vargas');
    expect(children, hasLength(1));
    expect(children.single.id, childId);
    expect(children.single.fullName, 'Mateo Vargas');
    expect(children.single.dateOfBirth, DateTime(2023, 2, 2));
    expect(children.single.photoPath, '/data/photos/mateo.jpg');
    expect(children.single.birthWeight, 3.1);
    expect(children.single.notes, 'Sin alergias.');

    await migrated.close();

    final AppDatabase reopened = await openTestDatabase(path: path);
    expect(await reopened.userVersion(), 4);
    final ChildProfile? persisted = await ChildRepository(reopened)
        .getChild(childId);
    expect(persisted!.fullName, 'Mateo Vargas');
    expect(persisted.photoPath, '/data/photos/mateo.jpg');
    await reopened.close();
  });

  test('a v1 database migrates through v2 to v4 without data loss', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_v1_v4_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final String path = p.join(directory.path, 'legacy.db');
    final Database legacy = await _createLegacyDatabase(path, version: 1);
    await _insertLegacyFamily(legacy);
    await legacy.close();

    final AppDatabase migrated = await openTestDatabase(path: path);

    expect(await migrated.userVersion(), 4);
    expect(await migrated.foreignKeysEnabled(), isTrue);

    final Set<Object?> indexes = await _objectNames(migrated, 'index');
    expect(indexes, contains('idx_children_name'));
    expect(
      await _objectNames(migrated, 'table'),
      containsAll(_vaccinationTables),
    );

    final guardian = await GuardianRepository(migrated).getGuardian();
    final List<ChildProfile> children = await ChildRepository(migrated)
        .listChildren(guardian!.id);
    expect(guardian.fullName, 'Elena Vargas');
    expect(children.single.fullName, 'Mateo Vargas');
    expect(children.single.photoPath, '/data/photos/mateo.jpg');

    await migrated.close();
  });

  test('a v3 database migrates to v4 and preserves attachments', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_v3_v4_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final String path = p.join(directory.path, 'v3.db');
    final AppDatabase current = await openTestDatabase(path: path);
    final Database db = current.database;

    final int guardianId = await db.insert('guardians', <String, Object?>{
      'first_name': 'Elena',
      'last_name': 'Vargas',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    final int childId = await db.insert('children', <String, Object?>{
      'guardian_id': guardianId,
      'first_name': 'Mateo',
      'last_name': 'Vargas',
      'date_of_birth': '2023-02-02',
      'sex': 'male',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    final int attachmentId = await db.insert(
      'vaccination_card_attachments',
      <String, Object?>{
        'child_id': childId,
        'file_path': '/cards/mateo.jpg',
        'sort_order': 0,
        'created_at': _timestamp,
      },
    );
    await _insertScheduleParents(db);
    await db.insert(
      'scheduled_doses',
      _doseMap(id: 'sd-ok', sourceRowId: 'src-1', displayOrder: 1),
    );
    final int recordId = await db.insert(
      'child_vaccination_records',
      <String, Object?>{
        'child_id': childId,
        'schedule_version_id': 'sv-test',
        'scheduled_dose_id': 'sd-ok',
        'vaccine_id': 'vaccine-test',
        'administered_on': '2023-06-01',
        'date_precision': 'exact',
        'origin': 'caregiver',
        'verification_status': 'unverified',
        'created_at': _timestamp,
        'updated_at': _timestamp,
      },
    );
    await db.insert('vaccination_record_events', <String, Object?>{
      'child_id': childId,
      'record_id': recordId,
      'event_type': 'created',
      'snapshot_json': '{}',
      'created_at': _timestamp,
    });

    // Simulate a v3 database: the CP6 schema is present but the additive v4
    // audit objects are not.
    await db.execute('DROP TABLE vaccination_card_attachment_events');
    await db.execute('PRAGMA user_version = 3');
    await current.close();

    final AppDatabase migrated = await openTestDatabase(path: path);
    expect(await migrated.userVersion(), 4);
    expect(await migrated.foreignKeysEnabled(), isTrue);
    expect(
      await _objectNames(migrated, 'table'),
      contains('vaccination_card_attachment_events'),
    );
    expect(
      await _objectNames(migrated, 'index'),
      contains('idx_card_attachment_events_child'),
    );

    final List<Map<String, Object?>> attachments = await migrated.database
        .query('vaccination_card_attachments');
    expect(attachments, hasLength(1));
    expect(attachments.single['id'], attachmentId);
    expect(attachments.single['child_id'], childId);
    expect(attachments.single['file_path'], '/cards/mateo.jpg');
    expect(attachments.single['sort_order'], 0);

    final List<Map<String, Object?>> records = await migrated.database.query(
      'child_vaccination_records',
    );
    expect(records, hasLength(1));
    expect(records.single['id'], recordId);
    expect(records.single['administered_on'], '2023-06-01');
    expect(
      await migrated.database.query('vaccination_record_events'),
      hasLength(1),
    );

    await migrated.close();
  });

  test('a failed v4 migration rolls back and keeps v3 intact', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_v4_rollback_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final String path = p.join(directory.path, 'v4_rollback.db');
    final AppDatabase current = await openTestDatabase(path: path);
    final Database db = current.database;

    final int guardianId = await db.insert('guardians', <String, Object?>{
      'first_name': 'Elena',
      'last_name': 'Vargas',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    final int childId = await db.insert('children', <String, Object?>{
      'guardian_id': guardianId,
      'first_name': 'Mateo',
      'last_name': 'Vargas',
      'date_of_birth': '2023-02-02',
      'sex': 'male',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    await db.insert('vaccination_card_attachments', <String, Object?>{
      'child_id': childId,
      'file_path': '/cards/mateo.jpg',
      'sort_order': 0,
      'created_at': _timestamp,
    });

    await db.execute('DROP TABLE vaccination_card_attachment_events');
    await db.execute('PRAGMA user_version = 3');
    // Simulates a conflicting object that makes the v4 migration fail.
    await db.execute(
      'CREATE TABLE vaccination_card_attachment_events (id TEXT PRIMARY KEY)',
    );
    await current.close();

    await expectLater(
      openTestDatabase(path: path),
      throwsA(isA<DatabaseException>()),
    );

    final Database raw = await databaseFactoryFfiNoIsolate.openDatabase(path);
    final List<Map<String, Object?>> versionRows = await raw.rawQuery(
      'PRAGMA user_version',
    );
    expect(versionRows.single.values.first, 3);

    expect(await raw.query('vaccination_card_attachments'), hasLength(1));
    expect(await raw.query('children'), hasLength(1));
    final Set<Object?> indexes = (await raw.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    )).map((Map<String, Object?> row) => row['name']).toSet();
    expect(indexes, isNot(contains('idx_card_attachment_events_child')));

    await raw.close();
  });

  test('a failed v3 migration rolls back and keeps v2 intact', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_rollback_',
    );
    addTearDown(() async {
      if (directory.existsSync()) {
        await directory.delete(recursive: true);
      }
    });

    final String path = p.join(directory.path, 'rollback.db');
    final Database legacy = await _createLegacyDatabase(path, version: 2);
    await _insertLegacyFamily(legacy);
    // Simulates a conflicting object that makes the v3 migration fail after
    // the first vaccination tables were created.
    await legacy.execute('CREATE TABLE scheduled_doses (id TEXT PRIMARY KEY)');
    await legacy.close();

    await expectLater(
      openTestDatabase(path: path),
      throwsA(isA<DatabaseException>()),
    );

    final Database raw = await databaseFactoryFfiNoIsolate.openDatabase(path);
    final List<Map<String, Object?>> versionRows = await raw.rawQuery(
      'PRAGMA user_version',
    );
    expect(versionRows.single.values.first, 2);

    final Set<Object?> tables = (await raw.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    )).map((Map<String, Object?> row) => row['name']).toSet();
    expect(tables, isNot(contains('schedule_versions')));
    expect(tables, isNot(contains('vaccines')));
    expect(tables, isNot(contains('source_table_rows')));

    final List<Map<String, Object?>> children = await raw.query('children');
    expect(children, hasLength(1));
    expect(children.single['first_name'], 'Mateo');
    expect(children.single['photo_path'], '/data/photos/mateo.jpg');
    expect(await raw.query('guardians'), hasLength(1));

    await raw.close();
  });

  test('upper-bound trigger is NULL-only and safety flags are fixed', () async {
    final AppDatabase appDatabase = await openTestDatabase();
    addTearDown(appDatabase.close);
    final Database db = appDatabase.database;

    await _insertScheduleParents(db);

    await expectLater(
      db.insert(
        'scheduled_doses',
        _doseMap(
          id: 'sd-trigger',
          sourceRowId: 'src-1',
          displayOrder: 1,
          triggerMonths: 12,
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await db.insert(
      'scheduled_doses',
      _doseMap(
        id: 'sd-ok',
        sourceRowId: 'src-1',
        displayOrder: 1,
        triggerMonths: null,
      ),
    );

    await _insertSourceRow(db, id: 'src-2', rowIndex: 2);

    await expectLater(
      db.insert(
        'scheduled_doses',
        _doseMap(
          id: 'sd-bad-block',
          sourceRowId: 'src-2',
          displayOrder: 2,
          blockReason: 'clinical_review',
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await _insertSourceRow(db, id: 'src-3', rowIndex: 3);

    await expectLater(
      db.insert(
        'scheduled_doses',
        _doseMap(
          id: 'sd-catch-up',
          sourceRowId: 'src-3',
          displayOrder: 3,
          catchUpSupported: 1,
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await _insertSourceRow(db, id: 'src-4', rowIndex: 4);

    await expectLater(
      db.insert(
        'scheduled_doses',
        _doseMap(
          id: 'sd-overdue',
          sourceRowId: 'src-4',
          displayOrder: 4,
          overdueSupported: 1,
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    final Map<String, Object?> stored = (await db.query(
      'scheduled_doses',
      where: 'id = ?',
      whereArgs: <Object?>['sd-ok'],
    )).single;
    expect(stored['upper_bound_review_trigger_months'], isNull);
    expect(stored['catch_up_supported'], 0);
    expect(stored['overdue_supported'], 0);
  });

  test('record constraints and child cascade deletion are enforced', () async {
    final AppDatabase appDatabase = await openTestDatabase();
    addTearDown(appDatabase.close);
    final Database db = appDatabase.database;

    await _insertScheduleParents(db);
    await db.insert(
      'scheduled_doses',
      _doseMap(id: 'sd-ok', sourceRowId: 'src-1', displayOrder: 1),
    );

    final int guardianId = await db.insert('guardians', <String, Object?>{
      'first_name': 'Elena',
      'last_name': 'Vargas',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });
    final int childId = await db.insert('children', <String, Object?>{
      'guardian_id': guardianId,
      'first_name': 'Mateo',
      'last_name': 'Vargas',
      'date_of_birth': '2023-02-02',
      'sex': 'male',
      'photo_path': '/data/photos/mateo.jpg',
      'created_at': _timestamp,
      'updated_at': _timestamp,
    });

    Future<int> insertRecord({
      required String precision,
      String? administeredOn,
      int? childOverride,
    }) {
      return db.insert('child_vaccination_records', <String, Object?>{
        'child_id': childOverride ?? childId,
        'schedule_version_id': 'sv-test',
        'scheduled_dose_id': 'sd-ok',
        'vaccine_id': 'vaccine-test',
        'administered_on': administeredOn,
        'date_precision': precision,
        'origin': 'caregiver',
        'verification_status': 'unverified',
        'created_at': _timestamp,
        'updated_at': _timestamp,
      });
    }

    await expectLater(
      insertRecord(precision: 'unknown', administeredOn: '2023-06-01'),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      insertRecord(precision: 'exact'),
      throwsA(isA<DatabaseException>()),
    );
    await expectLater(
      insertRecord(precision: 'exact', administeredOn: '02/02/2023'),
      throwsA(isA<DatabaseException>()),
    );

    final int recordId = await insertRecord(
      precision: 'exact',
      administeredOn: '2023-06-01',
    );
    expect(recordId, greaterThan(0));

    await expectLater(
      insertRecord(precision: 'exact', administeredOn: '2023-07-01'),
      throwsA(isA<DatabaseException>()),
      reason: 'duplicate child/dose must be rejected',
    );
    await expectLater(
      insertRecord(
        precision: 'exact',
        administeredOn: '2023-06-01',
        childOverride: 9999,
      ),
      throwsA(isA<DatabaseException>()),
      reason: 'foreign key must reject an orphan record',
    );

    final int attachmentId = await db.insert(
      'vaccination_card_attachments',
      <String, Object?>{
        'child_id': childId,
        'file_path': '/cards/mateo.jpg',
        'sort_order': 0,
        'created_at': _timestamp,
      },
    );
    await expectLater(
      db.insert('vaccination_card_attachment_events', <String, Object?>{
        'child_id': childId,
        'attachment_id': attachmentId,
        'event_type': 'updated',
        'snapshot_json': '{}',
        'created_at': _timestamp,
      }),
      throwsA(isA<DatabaseException>()),
      reason: 'only created and deleted attachment events are allowed',
    );
    await db.insert('vaccination_card_attachment_events', <String, Object?>{
      'child_id': childId,
      'attachment_id': attachmentId,
      'event_type': 'created',
      'snapshot_json': '{}',
      'created_at': _timestamp,
    });
    await db.insert('vaccination_record_events', <String, Object?>{
      'child_id': childId,
      'record_id': recordId,
      'event_type': 'created',
      'snapshot_json': '{}',
      'created_at': _timestamp,
    });

    await db.delete('children', where: 'id = ?', whereArgs: <Object?>[childId]);

    expect(await db.query('child_vaccination_records'), isEmpty);
    expect(await db.query('vaccination_card_attachments'), isEmpty);
    expect(await db.query('vaccination_record_events'), isEmpty);
    expect(await db.query('vaccination_card_attachment_events'), isEmpty);
    expect(await db.query('guardians'), hasLength(1));
  });

  test(
    'attachment audit requires attachment_id and has no attachment FK',
    () async {
      final AppDatabase appDatabase = await openTestDatabase();
      addTearDown(appDatabase.close);
      final Database db = appDatabase.database;

      final List<Map<String, Object?>> columns = await db.rawQuery(
        'PRAGMA table_info(vaccination_card_attachment_events)',
      );
      final Map<String, Object?> attachmentColumn = columns.singleWhere(
        (Map<String, Object?> row) => row['name'] == 'attachment_id',
      );
      expect(attachmentColumn['notnull'], 1);
      expect(attachmentColumn['pk'], 0);

      final List<Map<String, Object?>> foreignKeys = await db.rawQuery(
        'PRAGMA foreign_key_list(vaccination_card_attachment_events)',
      );
      expect(foreignKeys, hasLength(1));
      expect(foreignKeys.single['table'], 'children');
      expect(foreignKeys.single['from'], 'child_id');
      expect(foreignKeys.single['on_delete'], 'CASCADE');
      expect(
        foreignKeys.map((Map<String, Object?> row) => row['table']),
        isNot(contains('vaccination_card_attachments')),
      );

      final int guardianId = await db.insert('guardians', <String, Object?>{
        'first_name': 'Elena',
        'last_name': 'Vargas',
        'created_at': _timestamp,
        'updated_at': _timestamp,
      });
      final int childId = await db.insert('children', <String, Object?>{
        'guardian_id': guardianId,
        'first_name': 'Mateo',
        'last_name': 'Vargas',
        'date_of_birth': '2023-02-02',
        'sex': 'male',
        'created_at': _timestamp,
        'updated_at': _timestamp,
      });
      final int attachmentId = await db.insert(
        'vaccination_card_attachments',
        <String, Object?>{
          'child_id': childId,
          'file_path': '/cards/mateo.jpg',
          'sort_order': 0,
          'created_at': _timestamp,
        },
      );

      await expectLater(
        db.insert('vaccination_card_attachment_events', <String, Object?>{
          'child_id': childId,
          'attachment_id': null,
          'event_type': 'created',
          'snapshot_json': '{}',
          'created_at': _timestamp,
        }),
        throwsA(isA<DatabaseException>()),
        reason: 'attachment_id must reject NULL',
      );

      final String snapshotJson = '{"schema":1,"before":{"id":$attachmentId}}';
      final int eventId = await db.insert(
        'vaccination_card_attachment_events',
        <String, Object?>{
          'child_id': childId,
          'attachment_id': attachmentId,
          'event_type': 'deleted',
          'snapshot_json': snapshotJson,
          'created_at': _timestamp,
        },
      );

      await db.delete(
        'vaccination_card_attachments',
        where: 'id = ?',
        whereArgs: <Object?>[attachmentId],
      );
      final List<Map<String, Object?>> survivingEvents = await db.query(
        'vaccination_card_attachment_events',
        where: 'id = ?',
        whereArgs: <Object?>[eventId],
      );
      expect(survivingEvents, hasLength(1));
      expect(survivingEvents.single['attachment_id'], attachmentId);
      expect(survivingEvents.single['snapshot_json'], snapshotJson);

      await db.delete(
        'children',
        where: 'id = ?',
        whereArgs: <Object?>[childId],
      );
      expect(await db.query('vaccination_card_attachment_events'), isEmpty);
    },
  );
}

Future<Set<Object?>> _objectNames(AppDatabase appDatabase, String type) async {
  final List<Map<String, Object?>> rows = await appDatabase.database.rawQuery(
    'SELECT name FROM sqlite_master WHERE type = ?',
    <Object?>[type],
  );
  return rows.map((Map<String, Object?> row) => row['name']).toSet();
}

Future<Database> _createLegacyDatabase(String path, {required int version}) {
  return databaseFactoryFfiNoIsolate.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: version,
      onCreate: (Database db, int createdVersion) async {
        await db.execute('''
          CREATE TABLE guardians (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE children (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            guardian_id INTEGER NOT NULL,
            first_name TEXT NOT NULL,
            last_name TEXT NOT NULL,
            date_of_birth TEXT NOT NULL,
            sex TEXT NOT NULL,
            photo_path TEXT,
            birth_weight REAL,
            birth_height REAL,
            notes TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            FOREIGN KEY (guardian_id) REFERENCES guardians (id)
              ON DELETE RESTRICT ON UPDATE CASCADE
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_children_guardian_id '
          'ON children (guardian_id)',
        );
        if (createdVersion >= 2) {
          await db.execute(
            'CREATE INDEX idx_children_name '
            'ON children (last_name, first_name)',
          );
        }
      },
    ),
  );
}

Future<int> _insertLegacyFamily(Database db) async {
  final int guardianId = await db.insert('guardians', <String, Object?>{
    'first_name': 'Elena',
    'last_name': 'Vargas',
    'created_at': DateTime(2024, 1, 1).toIso8601String(),
    'updated_at': DateTime(2024, 1, 1).toIso8601String(),
  });
  await db.insert('children', <String, Object?>{
    'guardian_id': guardianId,
    'first_name': 'Mateo',
    'last_name': 'Vargas',
    'date_of_birth': DateTime(2023, 2, 2).toIso8601String(),
    'sex': 'male',
    'photo_path': '/data/photos/mateo.jpg',
    'birth_weight': 3.1,
    'birth_height': 49.5,
    'notes': 'Sin alergias.',
    'created_at': DateTime(2024, 1, 1).toIso8601String(),
    'updated_at': DateTime(2024, 1, 1).toIso8601String(),
  });
  return guardianId;
}

Future<void> _insertScheduleParents(Database db) async {
  await db.insert('schedule_versions', <String, Object?>{
    'id': 'sv-test',
    'country_code': 'BO',
    'issuer': 'Test issuer',
    'title': 'Test schedule',
    'verification_status': 'verified_transcription',
    'is_active': 0,
    'created_at': _timestamp,
    'updated_at': _timestamp,
  });
  await db.insert('vaccines', <String, Object?>{
    'id': 'vaccine-test',
    'name_source': 'Vacuna de prueba',
    'in_child_catalog': 1,
  });
  await _insertSourceRow(db, id: 'src-1', rowIndex: 1);
}

Future<void> _insertSourceRow(
  Database db, {
  required String id,
  required int rowIndex,
}) {
  return db.insert('source_table_rows', <String, Object?>{
    'id': id,
    'schedule_version_id': 'sv-test',
    'source_row_index': rowIndex,
    'source_page': 53,
    'vaccine_id': 'vaccine-test',
    'vaccine_name_source': 'Vacuna de prueba',
    'dose_label_source': 'Primera',
    'age_text_source': '2 meses',
    'in_child_calendar': 1,
    'transcription_status': 'verified_against_pdf',
  });
}

Map<String, Object?> _doseMap({
  required String id,
  required String sourceRowId,
  required int displayOrder,
  int? triggerMonths,
  String blockReason = 'none',
  int catchUpSupported = 0,
  int overdueSupported = 0,
}) {
  return <String, Object?>{
    'id': id,
    'schedule_version_id': 'sv-test',
    'source_table_row_id': sourceRowId,
    'vaccine_id': 'vaccine-test',
    'display_group_es': 'Vacuna de prueba',
    'display_order': displayOrder,
    'recommended_age_start_months': 2,
    'upper_bound_review_trigger_months': triggerMonths,
    'age_rule_status': 'verified',
    'interval_rule_status': 'not_applicable',
    'calculation_permission': 'age_only',
    'calculation_block_reason': blockReason,
    'catch_up_supported': catchUpSupported,
    'overdue_supported': overdueSupported,
  };
}
