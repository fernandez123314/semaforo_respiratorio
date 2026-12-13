import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  late AppDatabase appDatabase;
  late GuardianRepository guardianRepository;
  late ChildRepository childRepository;

  setUp(() async {
    appDatabase = await openTestDatabase();
    guardianRepository = GuardianRepository(appDatabase);
    childRepository = ChildRepository(appDatabase);
  });

  tearDown(() async {
    await appDatabase.close();
  });

  Future<Guardian> createGuardian({
    String firstName = 'María',
    String lastName = 'Quispe',
  }) {
    return guardianRepository.createGuardian(
      GuardianDraft(firstName: firstName, lastName: lastName),
    );
  }

  Future<ChildProfile> createChild(
    Guardian guardian, {
    String firstName = 'Ana',
    String lastName = 'Quispe',
    ChildSex sex = ChildSex.female,
  }) {
    return childRepository.createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: firstName,
        lastName: lastName,
        dateOfBirth: DateTime(2022, 5, 10),
        sex: sex,
        birthWeight: 3.25,
        birthHeight: 49,
        notes: 'Sin alergias conocidas.',
      ),
    );
  }

  test('database initialization creates the versioned schema', () async {
    expect(await appDatabase.userVersion(), AppDatabase.schemaVersion);
    expect(await appDatabase.foreignKeysEnabled(), isTrue);

    final List<Map<String, Object?>> objects = await appDatabase.database
        .rawQuery(
          "SELECT name FROM sqlite_master WHERE type IN ('table', 'index')",
        );
    final Set<Object?> names = objects
        .map((Map<String, Object?> row) => row['name'])
        .toSet();

    expect(names, contains('guardians'));
    expect(names, contains('children'));
    expect(names, contains('idx_children_guardian_id'));
    expect(names, contains('idx_children_name'));
  });

  test('guardian insertion and retrieval', () async {
    expect(await guardianRepository.getGuardian(), isNull);

    final Guardian guardian = await createGuardian();

    expect(guardian.id, greaterThan(0));
    expect(guardian.fullName, 'María Quispe');

    final Guardian? stored = await guardianRepository.getGuardian();
    expect(stored, isNotNull);
    expect(stored!.firstName, 'María');
    expect(stored.lastName, 'Quispe');
  });

  test('the local installation supports a single guardian', () async {
    await createGuardian();

    await expectLater(
      guardianRepository.createGuardian(
        const GuardianDraft(firstName: 'Otro', lastName: 'Perfil'),
      ),
      throwsStateError,
    );
  });

  test('child insertion, retrieval, and guardian relationship', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile ana = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    final ChildProfile luis = await createChild(
      guardian,
      firstName: 'Luis',
      lastName: 'Mamani',
      sex: ChildSex.male,
    );

    expect(ana.guardianId, guardian.id);
    expect(luis.guardianId, guardian.id);

    final ChildProfile? stored = await childRepository.getChild(ana.id);
    expect(stored, isNotNull);
    expect(stored!.fullName, 'Ana Quispe');
    expect(stored.dateOfBirth, DateTime(2022, 5, 10));
    expect(stored.birthWeight, 3.25);
    expect(stored.birthHeight, 49);
    expect(stored.notes, 'Sin alergias conocidas.');

    final List<ChildProfile> children = await childRepository.listChildren(
      guardian.id,
    );
    expect(children, hasLength(2));
    expect(
      children.map((ChildProfile child) => child.firstName),
      <String>['Luis', 'Ana'],
    );
  });

  test('child updates are persisted', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile child = await createChild(guardian);

    final ChildProfile updated = await childRepository.updateChild(
      child.copyWith(
        firstName: 'Ana María',
        birthWeight: 3.4,
        notes: 'Control pediátrico al mes.',
      ),
    );

    expect(updated.firstName, 'Ana María');

    final ChildProfile? stored = await childRepository.getChild(child.id);
    expect(stored!.firstName, 'Ana María');
    expect(stored.birthWeight, 3.4);
    expect(stored.notes, 'Control pediátrico al mes.');
    expect(stored.updatedAt.isBefore(child.updatedAt), isFalse);
  });

  test('child deletion removes only the child profile', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile child = await createChild(guardian);

    await childRepository.deleteChild(child.id);

    expect(await childRepository.getChild(child.id), isNull);
    expect(await childRepository.listChildren(guardian.id), isEmpty);
    expect(await guardianRepository.getGuardian(), isNotNull);
  });

  test('foreign key integrity rejects orphan and destructive deletes', () async {
    final Guardian guardian = await createGuardian();
    await createChild(guardian);

    await expectLater(
      childRepository.createChild(
        ChildProfileDraft(
          guardianId: 9999,
          firstName: 'Sin',
          lastName: 'Cuidador',
          dateOfBirth: DateTime(2023, 1, 1),
          sex: ChildSex.unspecified,
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );

    await expectLater(
      appDatabase.database.delete(
        'guardians',
        where: 'id = ?',
        whereArgs: <Object?>[guardian.id],
      ),
      throwsA(isA<DatabaseException>()),
    );

    await appDatabase.database.delete('children');
    final int deleted = await appDatabase.database.delete(
      'guardians',
      where: 'id = ?',
      whereArgs: <Object?>[guardian.id],
    );
    expect(deleted, 1);
  });

  test('data persists after closing and reopening the database', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_reopen_',
    );
    final String path = p.join(directory.path, 'family.db');
    final AppDatabase first = await openTestDatabase(path: path);
    final Guardian guardian = await GuardianRepository(first).createGuardian(
      const GuardianDraft(firstName: 'Rosa', lastName: 'Choque'),
    );
    final ChildProfile child = await ChildRepository(first).createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: 'Diego',
        lastName: 'Choque',
        dateOfBirth: DateTime(2021, 8, 3),
        sex: ChildSex.male,
      ),
    );
    await first.close();

    final AppDatabase reopened = await openTestDatabase(path: path);
    expect(await reopened.foreignKeysEnabled(), isTrue);
    final Guardian? storedGuardian = await GuardianRepository(
      reopened,
    ).getGuardian();
    final ChildProfile? storedChild = await ChildRepository(
      reopened,
    ).getChild(child.id);

    expect(storedGuardian!.fullName, 'Rosa Choque');
    expect(storedChild!.fullName, 'Diego Choque');
    await reopened.close();
    await directory.delete(recursive: true);
  });

  test('version 1 databases migrate without losing family data', () async {
    final Directory directory = await Directory.systemTemp.createTemp(
      'semaforo_migration_',
    );
    final String path = p.join(directory.path, 'legacy.db');

    final Database legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (Database db, int version) async {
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
        },
      ),
    );

    final int guardianId = await legacy.insert('guardians', <String, Object?>{
      'first_name': 'Elena',
      'last_name': 'Vargas',
      'created_at': DateTime(2024, 1, 1).toIso8601String(),
      'updated_at': DateTime(2024, 1, 1).toIso8601String(),
    });
    await legacy.insert('children', <String, Object?>{
      'guardian_id': guardianId,
      'first_name': 'Mateo',
      'last_name': 'Vargas',
      'date_of_birth': DateTime(2023, 2, 2).toIso8601String(),
      'sex': 'male',
      'created_at': DateTime(2024, 1, 1).toIso8601String(),
      'updated_at': DateTime(2024, 1, 1).toIso8601String(),
    });
    await legacy.close();

    final AppDatabase migrated = await openTestDatabase(path: path);
    expect(await migrated.userVersion(), AppDatabase.schemaVersion);

    final List<Map<String, Object?>> indexes = await migrated.database
        .rawQuery(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'idx_children_name'",
        );
    expect(indexes, hasLength(1));

    final Guardian? guardian = await GuardianRepository(
      migrated,
    ).getGuardian();
    final List<ChildProfile> children = await ChildRepository(
      migrated,
    ).listChildren(guardian!.id);
    expect(guardian.fullName, 'Elena Vargas');
    expect(children, hasLength(1));
    expect(children.single.fullName, 'Mateo Vargas');

    await migrated.close();
    await directory.delete(recursive: true);
  });
}
