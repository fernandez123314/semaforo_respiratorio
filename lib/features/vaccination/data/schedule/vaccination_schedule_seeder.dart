import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';
import 'bo_pai_2022_table3.dart';
import 'bo_pai_2027_announced.dart';
import 'vaccination_seed_models.dart';

/// Raised when existing schedule data does not match the official seed.
///
/// The seeder never deletes, overwrites or replaces conflicting rows. The
/// surrounding transaction is rolled back by sqflite and the conflict is
/// reported to the caller.
class VaccinationSeedConflict implements Exception {
  const VaccinationSeedConflict(this.message);

  final String message;

  @override
  String toString() => 'VaccinationSeedConflict: $message';
}

/// Number of rows inserted by one seeding run.
class VaccinationSeedSummary {
  const VaccinationSeedSummary({
    required this.versionsInserted,
    required this.vaccinesInserted,
    required this.sourceRowsInserted,
    required this.dosesInserted,
    required this.dependenciesInserted,
  });

  final int versionsInserted;
  final int vaccinesInserted;
  final int sourceRowsInserted;
  final int dosesInserted;
  final int dependenciesInserted;

  int get totalInserted =>
      versionsInserted +
      vaccinesInserted +
      sourceRowsInserted +
      dosesInserted +
      dependenciesInserted;
}

/// Idempotent, transactional seeder for the official PAI 2022 schedule.
///
/// It only writes to schedule tables. Child vaccination records, attachments,
/// events and all Phase 2 tables are never modified.
class VaccinationScheduleSeeder {
  VaccinationScheduleSeeder(this._appDatabase, {DateTime? now})
    : _now = (now ?? DateTime.now()).toUtc();

  final AppDatabase _appDatabase;
  final DateTime _now;

  Future<VaccinationSeedSummary> seed() {
    return _appDatabase.database.transaction((Transaction txn) async {
      await _ensureNoForeignActiveVersion(txn);

      int versions = await _ensureRow(
        txn,
        table: 'schedule_versions',
        keyColumn: 'id',
        key: boPai2022ScheduleVersion.id,
        values: boPai2022ScheduleVersion.toMap(_now),
        ignoreColumns: const <String>{'created_at', 'updated_at'},
      );
      versions += await _ensureRow(
        txn,
        table: 'schedule_versions',
        keyColumn: 'id',
        key: boPai2027AnnouncedVersion.id,
        values: boPai2027AnnouncedVersion.toMap(_now),
        ignoreColumns: const <String>{'created_at', 'updated_at'},
      );

      int vaccines = 0;
      for (final VaccineSeed vaccine in boPai2022Vaccines) {
        vaccines += await _ensureRow(
          txn,
          table: 'vaccines',
          keyColumn: 'id',
          key: vaccine.id,
          values: vaccine.toMap(),
        );
      }

      int sourceRows = 0;
      for (final SourceRowSeed row in boPai2022SourceRows) {
        sourceRows += await _ensureRow(
          txn,
          table: 'source_table_rows',
          keyColumn: 'id',
          key: row.id,
          values: row.toMap(boPai2022ScheduleVersionId),
        );
      }

      int doses = 0;
      for (final ScheduledDoseSeed dose in boPai2022ScheduledDoses) {
        doses += await _ensureRow(
          txn,
          table: 'scheduled_doses',
          keyColumn: 'id',
          key: dose.id,
          values: dose.toMap(boPai2022ScheduleVersionId),
        );
      }

      int dependencies = 0;
      for (final DoseDependencySeed dependency in boPai2022DoseDependencies) {
        dependencies += await _ensureRow(
          txn,
          table: 'dose_dependencies',
          keyColumn: 'dose_id',
          key: dependency.doseId,
          values: dependency.toMap(),
        );
      }

      return VaccinationSeedSummary(
        versionsInserted: versions,
        vaccinesInserted: vaccines,
        sourceRowsInserted: sourceRows,
        dosesInserted: doses,
        dependenciesInserted: dependencies,
      );
    });
  }

  Future<void> _ensureNoForeignActiveVersion(Transaction txn) async {
    final List<Map<String, Object?>> active = await txn.query(
      'schedule_versions',
      columns: <String>['id'],
      where: 'is_active = 1',
    );
    for (final Map<String, Object?> row in active) {
      if (row['id'] != boPai2022ScheduleVersionId) {
        throw VaccinationSeedConflict(
          'An active schedule already exists with id "${row['id']}". '
          'The official 2022 seed will not replace it.',
        );
      }
    }
  }

  /// Inserts [values] when [key] is absent; otherwise verifies every expected
  /// value and throws [VaccinationSeedConflict] on any difference.
  Future<int> _ensureRow(
    Transaction txn, {
    required String table,
    required String keyColumn,
    required Object key,
    required Map<String, Object?> values,
    Set<String> ignoreColumns = const <String>{},
  }) async {
    final List<Map<String, Object?>> existing = await txn.query(
      table,
      columns: values.keys.toList(),
      where: '$keyColumn = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );

    if (existing.isEmpty) {
      await txn.insert(table, values);
      return 1;
    }

    final Map<String, Object?> stored = existing.single;
    for (final MapEntry<String, Object?> entry in values.entries) {
      if (ignoreColumns.contains(entry.key)) {
        continue;
      }
      if (stored[entry.key] != entry.value) {
        throw VaccinationSeedConflict(
          'Schedule seed conflict in $table ($keyColumn=$key): '
          'column "${entry.key}" expected ${entry.value} but found '
          '${stored[entry.key]}. No data was modified.',
        );
      }
    }
    return 0;
  }
}
