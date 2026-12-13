import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the local SQLite connection and the versioned schema.
///
/// The database is opened once at startup and injected through Riverpod. It is
/// intentionally not exposed as a global singleton so tests can open isolated
/// databases.
class AppDatabase {
  AppDatabase._(this._database);

  final Database _database;

  static const String fileName = 'semaforo_respiratorio.db';
  static const int schemaVersion = 2;

  Database get database => _database;

  /// Opens the application database, applying the schema and migrations.
  ///
  /// [factory] and [path] are injectable for tests. Production callers use the
  /// default sqflite factory and the platform database directory.
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final DatabaseFactory factoryToUse = factory ?? databaseFactory;
    final String databasePath =
        path ??
        p.join(await factoryToUse.getDatabasesPath(), AppDatabase.fileName);

    final Database database = await factoryToUse.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (Database db) async {
          // SQLite disables foreign keys per connection by default.
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (Database db, int version) async {
          await _createBaseSchema(db);
          await _applyMigrations(db, fromVersion: 1, toVersion: version);
        },
        onUpgrade: (Database db, int oldVersion, int newVersion) async {
          await _applyMigrations(
            db,
            fromVersion: oldVersion,
            toVersion: newVersion,
          );
        },
      ),
    );

    return AppDatabase._(database);
  }

  static Future<void> _createBaseSchema(Database db) async {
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
        sex TEXT NOT NULL CHECK (sex IN ('female', 'male', 'unspecified')),
        photo_path TEXT,
        birth_weight REAL,
        birth_height REAL,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (guardian_id) REFERENCES guardians (id)
          ON DELETE RESTRICT
          ON UPDATE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_children_guardian_id ON children (guardian_id)',
    );
  }

  static Future<void> _applyMigrations(
    Database db, {
    required int fromVersion,
    required int toVersion,
  }) async {
    for (int version = fromVersion + 1; version <= toVersion; version++) {
      switch (version) {
        case 2:
          // Supports deterministic alphabetical ordering in the family list.
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_children_name '
            'ON children (last_name, first_name)',
          );
      }
    }
  }

  Future<bool> foreignKeysEnabled() async {
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'PRAGMA foreign_keys',
    );
    return (rows.first.values.first as int? ?? 0) == 1;
  }

  Future<int> userVersion() async {
    final List<Map<String, Object?>> rows = await _database.rawQuery(
      'PRAGMA user_version',
    );
    return rows.first.values.first as int? ?? 0;
  }

  Future<void> close() => _database.close();
}
