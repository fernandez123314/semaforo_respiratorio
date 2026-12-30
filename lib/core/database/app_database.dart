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
  static const int schemaVersion = 4;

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
        case 3:
          // Additive vaccination foundation. Phase 2 tables and rows are not
          // touched. sqflite runs schema callbacks inside a transaction, so a
          // failure leaves the database at its previous version.
          await _createVaccinationSchema(db);
        case 4:
          // Additive internal attachment audit. The existing attachment table
          // and all CP6 vaccination objects remain unchanged.
          await _createAttachmentAuditSchema(db);
      }
    }
  }

  static Future<void> _createVaccinationSchema(Database db) async {
    await db.execute('''
      CREATE TABLE schedule_versions (
        id TEXT PRIMARY KEY,
        country_code TEXT NOT NULL,
        issuer TEXT NOT NULL,
        title TEXT NOT NULL,
        edition TEXT,
        publication_year INTEGER,
        regulatory_reference TEXT,
        source_document_path TEXT,
        source_url TEXT,
        publication_date TEXT,
        effective_from TEXT,
        effective_to TEXT,
        verification_status TEXT NOT NULL CHECK (verification_status IN (
          'verified_transcription','partially_verified',
          'announced_not_effective','superseded'
        )),
        notes TEXT,
        is_active INTEGER NOT NULL DEFAULT 0 CHECK (is_active IN (0,1)),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE UNIQUE INDEX idx_schedule_versions_one_active '
      'ON schedule_versions (is_active) WHERE is_active = 1',
    );

    await db.execute('''
      CREATE TABLE vaccines (
        id TEXT PRIMARY KEY,
        name_source TEXT NOT NULL,
        abbreviation TEXT,
        in_child_catalog INTEGER NOT NULL DEFAULT 0
          CHECK (in_child_catalog IN (0,1)),
        sort_order INTEGER NOT NULL DEFAULT 0,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE source_table_rows (
        id TEXT PRIMARY KEY,
        schedule_version_id TEXT NOT NULL
          REFERENCES schedule_versions (id) ON DELETE RESTRICT,
        source_row_index INTEGER NOT NULL,
        source_page INTEGER NOT NULL,
        source_span_note TEXT,
        vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
        vaccine_name_source TEXT NOT NULL,
        dose_label_source TEXT NOT NULL,
        dose_ordinal_source INTEGER
          CHECK (dose_ordinal_source IS NULL
            OR dose_ordinal_source BETWEEN 1 AND 5),
        age_text_source TEXT NOT NULL,
        interval_text_source TEXT,
        considerations_text_source TEXT,
        in_child_calendar INTEGER NOT NULL
          CHECK (in_child_calendar IN (0,1)),
        transcription_status TEXT NOT NULL CHECK (transcription_status IN (
          'verified_against_pdf','needs_review'
        )),
        notes TEXT,
        UNIQUE (schedule_version_id, source_row_index)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_source_rows_version '
      'ON source_table_rows (schedule_version_id, source_row_index)',
    );
    await db.execute(
      'CREATE INDEX idx_source_rows_vaccine '
      'ON source_table_rows (schedule_version_id, vaccine_id)',
    );

    await db.execute('''
      CREATE TABLE scheduled_doses (
        id TEXT PRIMARY KEY,
        schedule_version_id TEXT NOT NULL
          REFERENCES schedule_versions (id) ON DELETE RESTRICT,
        source_table_row_id TEXT NOT NULL UNIQUE
          REFERENCES source_table_rows (id) ON DELETE RESTRICT,
        vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
        display_group_es TEXT NOT NULL,
        display_order INTEGER NOT NULL,
        recommended_age_start_months INTEGER NOT NULL,
        recommended_age_end_months INTEGER,
        upper_bound_text_source TEXT,
        upper_bound_calculation TEXT NOT NULL DEFAULT 'not_established'
          CHECK (upper_bound_calculation IN ('not_established','none')),
        upper_bound_review_trigger_months INTEGER
          CHECK (upper_bound_review_trigger_months IS NULL),
        age_rule_status TEXT NOT NULL
          CHECK (age_rule_status IN ('verified','needs_review')),
        interval_rule_status TEXT NOT NULL CHECK (interval_rule_status IN (
          'verified','needs_review','not_applicable'
        )),
        requires_previous_dose INTEGER NOT NULL DEFAULT 0
          CHECK (requires_previous_dose IN (0,1)),
        calculation_permission TEXT NOT NULL
          CHECK (calculation_permission IN (
            'age_only','age_and_interval','display_only'
          )),
        calculation_block_reason TEXT NOT NULL
          CHECK (calculation_block_reason IN (
            'none','missing_dose_sequence','product_limit_unverified',
            'campaign_relationship_unverified','interval_assignment_unconfirmed',
            'coadministration_guidance_unverified'
          )),
        catch_up_supported INTEGER NOT NULL DEFAULT 0
          CHECK (catch_up_supported = 0),
        overdue_supported INTEGER NOT NULL DEFAULT 0
          CHECK (overdue_supported = 0),
        interpretation_notes TEXT,
        UNIQUE (schedule_version_id, vaccine_id, display_order)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_scheduled_doses_version '
      'ON scheduled_doses (schedule_version_id, display_order)',
    );

    await db.execute('''
      CREATE TABLE dose_dependencies (
        dose_id TEXT PRIMARY KEY
          REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
        depends_on_dose_id TEXT NOT NULL
          REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
        interval_months INTEGER NOT NULL CHECK (interval_months > 0),
        interval_days INTEGER CHECK (interval_days IS NULL
          OR interval_days >= 0),
        interval_text_source TEXT NOT NULL,
        interval_assignment TEXT NOT NULL CHECK (interval_assignment IN (
          'literal_same_row','layout_interpretation'
        )),
        interpretation_note TEXT,
        CHECK (dose_id <> depends_on_dose_id)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_dose_dependencies_depends_on '
      'ON dose_dependencies (depends_on_dose_id)',
    );

    await db.execute('''
      CREATE TABLE child_vaccination_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL
          REFERENCES children (id) ON DELETE CASCADE,
        schedule_version_id TEXT NOT NULL
          REFERENCES schedule_versions (id) ON DELETE RESTRICT,
        scheduled_dose_id TEXT NOT NULL
          REFERENCES scheduled_doses (id) ON DELETE RESTRICT,
        vaccine_id TEXT NOT NULL REFERENCES vaccines (id) ON DELETE RESTRICT,
        administered_on TEXT,
        date_precision TEXT NOT NULL
          CHECK (date_precision IN ('exact','estimated','unknown')),
        health_facility TEXT,
        notes TEXT,
        origin TEXT NOT NULL CHECK (origin IN ('caregiver','physical_card')),
        verification_status TEXT NOT NULL
          CHECK (verification_status IN ('unverified','transcribed')),
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        UNIQUE (child_id, scheduled_dose_id),
        CHECK (
          (date_precision = 'unknown' AND administered_on IS NULL)
          OR (date_precision IN ('exact','estimated')
            AND administered_on IS NOT NULL)
        ),
        CHECK (
          administered_on IS NULL
          OR administered_on GLOB
            '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
        )
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_vaccination_records_child '
      'ON child_vaccination_records (child_id, administered_on)',
    );
    await db.execute(
      'CREATE INDEX idx_vaccination_records_dose '
      'ON child_vaccination_records (scheduled_dose_id)',
    );

    await db.execute('''
      CREATE TABLE vaccination_card_attachments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL
          REFERENCES children (id) ON DELETE CASCADE,
        file_path TEXT NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        UNIQUE (child_id, file_path)
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_card_attachments_child '
      'ON vaccination_card_attachments (child_id, sort_order, created_at)',
    );

    await db.execute('''
      CREATE TABLE vaccination_record_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL
          REFERENCES children (id) ON DELETE CASCADE,
        record_id INTEGER,
        event_type TEXT NOT NULL
          CHECK (event_type IN ('created','updated','deleted')),
        snapshot_json TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_vaccination_events_child '
      'ON vaccination_record_events (child_id, created_at)',
    );
  }

  static Future<void> _createAttachmentAuditSchema(Database db) async {
    // Audit rows intentionally do not reference vaccination_card_attachments:
    // a deleted attachment's snapshot must survive the hard delete. The
    // child_id foreign key still removes the history when the child is deleted.
    await db.execute('''
      CREATE TABLE vaccination_card_attachment_events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        child_id INTEGER NOT NULL
          REFERENCES children (id) ON DELETE CASCADE,
        attachment_id INTEGER NOT NULL,
        event_type TEXT NOT NULL
          CHECK (event_type IN ('created','deleted')),
        snapshot_json TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_card_attachment_events_child '
      'ON vaccination_card_attachment_events (child_id, created_at)',
    );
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
