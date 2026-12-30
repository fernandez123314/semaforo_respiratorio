import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import 'models/dose_dependency.dart';
import 'models/schedule_version.dart';
import 'models/scheduled_dose.dart';
import 'models/source_table_row.dart';
import 'models/vaccine.dart';

/// Read-only access to the seeded official schedule tables.
///
/// This repository never writes to schema tables and never derives clinical
/// status; it only maps stored schedule and source metadata.
class VaccinationScheduleRepository {
  VaccinationScheduleRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  Future<List<ScheduleVersion>> listVersions() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'schedule_versions',
      orderBy: 'is_active DESC, id ASC',
    );
    return rows.map(ScheduleVersion.fromMap).toList(growable: false);
  }

  Future<ScheduleVersion?> getVersion(String id) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'schedule_versions',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ScheduleVersion.fromMap(rows.first);
  }

  Future<ScheduleVersion?> getActiveVersion() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'schedule_versions',
      where: 'is_active = 1',
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ScheduleVersion.fromMap(rows.first);
  }

  Future<List<Vaccine>> listVaccines() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccines',
      orderBy: 'sort_order ASC, id ASC',
    );
    return rows.map(Vaccine.fromMap).toList(growable: false);
  }

  Future<List<SourceTableRow>> listSourceRows(String scheduleVersionId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'source_table_rows',
      where: 'schedule_version_id = ?',
      whereArgs: <Object?>[scheduleVersionId],
      orderBy: 'source_row_index ASC, id ASC',
    );
    return rows.map(SourceTableRow.fromMap).toList(growable: false);
  }

  Future<List<ScheduledDose>> listScheduledDoses(
    String scheduleVersionId,
  ) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'scheduled_doses',
      where: 'schedule_version_id = ?',
      whereArgs: <Object?>[scheduleVersionId],
      orderBy: 'display_order ASC, id ASC',
    );
    return rows.map(ScheduledDose.fromMap).toList(growable: false);
  }

  Future<List<DoseDependency>> listDoseDependencies() async {
    final List<Map<String, Object?>> rows = await _db.query(
      'dose_dependencies',
      orderBy: 'dose_id ASC',
    );
    return rows.map(DoseDependency.fromMap).toList(growable: false);
  }

  Future<List<DoseDependency>> listDoseDependenciesForVersion(
    String scheduleVersionId,
  ) async {
    final List<Map<String, Object?>> rows = await _db.rawQuery(
      '''
      SELECT d.dose_id,
             d.depends_on_dose_id,
             d.interval_months,
             d.interval_days,
             d.interval_text_source,
             d.interval_assignment,
             d.interpretation_note
      FROM dose_dependencies d
      INNER JOIN scheduled_doses s ON s.id = d.dose_id
      WHERE s.schedule_version_id = ?
      ORDER BY d.dose_id ASC
      ''',
      <Object?>[scheduleVersionId],
    );
    return rows.map(DoseDependency.fromMap).toList(growable: false);
  }
}
