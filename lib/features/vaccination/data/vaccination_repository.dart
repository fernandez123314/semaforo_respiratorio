import 'package:sqflite/sqflite.dart';

import '../../../core/database/app_database.dart';
import '../domain/calendar_date.dart';
import '../domain/vaccination_record_rules.dart';
import 'models/child_vaccination_record.dart';
import 'models/vaccination_record_mutation.dart';

/// Local persistence for documented vaccination records and their internal
/// audit events.
///
/// Record mutations and their audit-event inserts share one SQLite transaction
/// so both commit together or neither does.
class VaccinationRepository {
  VaccinationRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.database;

  Future<List<ChildVaccinationRecord>> listRecordsForChild(int childId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'child_vaccination_records',
      where: 'child_id = ?',
      whereArgs: <Object?>[childId],
      orderBy: 'id ASC',
    );
    return rows.map(ChildVaccinationRecord.fromMap).toList(growable: false);
  }

  Future<ChildVaccinationRecord?> getRecordForDose(
    int childId,
    String scheduledDoseId,
  ) async {
    final List<Map<String, Object?>> rows = await _queryRecordForDose(
      _db,
      childId,
      scheduledDoseId,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ChildVaccinationRecord.fromMap(rows.first);
  }

  Future<ChildVaccinationRecord?> getRecordById(int recordId) async {
    final List<Map<String, Object?>> rows = await _queryRecordById(
      _db,
      recordId,
    );
    if (rows.isEmpty) {
      return null;
    }
    return ChildVaccinationRecord.fromMap(rows.first);
  }

  /// Creates one record and its `created` audit event atomically.
  ///
  /// Duplicate detection is exact `child_id + scheduled_dose_id`, matching
  /// the database unique constraint.
  Future<ChildVaccinationRecord> createRecord(
    VaccinationRecordDraft draft,
  ) async {
    _validateValues(
      precision: draft.datePrecision,
      administeredOn: draft.administeredOn,
      notes: draft.notes,
    );

    final DateTime now = DateTime.now();
    final String timestamp = now.toIso8601String();
    final String? administeredOn = draft.administeredOnIso;
    final String? healthFacility = draft.normalizedHealthFacility;
    final String? notes = draft.normalizedNotes;

    return _db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> existingRows =
          await _queryRecordForDose(
            txn,
            draft.childId,
            draft.scheduledDoseId,
          );
      if (existingRows.isNotEmpty) {
        throw DuplicateVaccinationRecordException(
          ChildVaccinationRecord.fromMap(existingRows.first),
        );
      }

      final int id = await txn.insert(
        'child_vaccination_records',
        <String, Object?>{
          'child_id': draft.childId,
          'schedule_version_id': draft.scheduleVersionId,
          'scheduled_dose_id': draft.scheduledDoseId,
          'vaccine_id': draft.vaccineId,
          'administered_on': administeredOn,
          'date_precision': draft.datePrecision.storageValue,
          'health_facility': healthFacility,
          'notes': notes,
          'origin': draft.origin.storageValue,
          'verification_status': draft.verificationStatus,
          'created_at': timestamp,
          'updated_at': timestamp,
        },
      );

      final ChildVaccinationRecord created = ChildVaccinationRecord(
        id: id,
        childId: draft.childId,
        scheduleVersionId: draft.scheduleVersionId,
        scheduledDoseId: draft.scheduledDoseId,
        vaccineId: draft.vaccineId,
        administeredOn: administeredOn,
        datePrecision: draft.datePrecision.storageValue,
        healthFacility: healthFacility,
        notes: notes,
        origin: draft.origin.storageValue,
        verificationStatus: draft.verificationStatus,
        createdAt: now,
        updatedAt: now,
      );

      await _insertEvent(
        txn,
        childId: created.childId,
        recordId: created.id,
        eventType: VaccinationRecordEventType.created,
        snapshotJson: VaccinationRecordSnapshotCodec.encodeCreated(created),
        createdAt: now,
      );
      return created;
    });
  }

  /// Updates one record and its `updated` audit event atomically.
  ///
  /// A no-op update leaves `updated_at` untouched and writes no audit event.
  Future<ChildVaccinationRecord> updateRecord(
    int recordId,
    VaccinationRecordUpdate update,
  ) async {
    _validateValues(
      precision: update.datePrecision,
      administeredOn: update.administeredOn,
      notes: update.notes,
    );

    final DateTime now = DateTime.now();
    final String timestamp = now.toIso8601String();
    final String? administeredOn = update.administeredOnIso;
    final String? healthFacility = update.normalizedHealthFacility;
    final String? notes = update.normalizedNotes;
    final String verificationStatus = update.verificationStatus;

    return _db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await _queryRecordById(
        txn,
        recordId,
      );
      if (rows.isEmpty) {
        throw VaccinationRecordNotFoundException(recordId);
      }
      final ChildVaccinationRecord before = ChildVaccinationRecord.fromMap(
        rows.first,
      );

      final bool unchanged =
          before.administeredOn == administeredOn &&
          before.datePrecision == update.datePrecision.storageValue &&
          before.healthFacility == healthFacility &&
          before.notes == notes &&
          before.origin == update.origin.storageValue &&
          before.verificationStatus == verificationStatus;
      if (unchanged) {
        return before;
      }

      final ChildVaccinationRecord after = ChildVaccinationRecord(
        id: before.id,
        childId: before.childId,
        scheduleVersionId: before.scheduleVersionId,
        scheduledDoseId: before.scheduledDoseId,
        vaccineId: before.vaccineId,
        administeredOn: administeredOn,
        datePrecision: update.datePrecision.storageValue,
        healthFacility: healthFacility,
        notes: notes,
        origin: update.origin.storageValue,
        verificationStatus: verificationStatus,
        createdAt: before.createdAt,
        updatedAt: now,
      );

      final int count = await txn.update(
        'child_vaccination_records',
        <String, Object?>{
          'administered_on': administeredOn,
          'date_precision': update.datePrecision.storageValue,
          'health_facility': healthFacility,
          'notes': notes,
          'origin': update.origin.storageValue,
          'verification_status': verificationStatus,
          'updated_at': timestamp,
        },
        where: 'id = ?',
        whereArgs: <Object?>[before.id],
      );
      if (count == 0) {
        throw VaccinationRecordNotFoundException(recordId);
      }

      await _insertEvent(
        txn,
        childId: after.childId,
        recordId: after.id,
        eventType: VaccinationRecordEventType.updated,
        snapshotJson: VaccinationRecordSnapshotCodec.encodeUpdated(
          before,
          after,
        ),
        createdAt: now,
      );
      return after;
    });
  }

  /// Hard-deletes one record and writes a `deleted` audit snapshot atomically.
  Future<void> deleteRecord(int recordId) async {
    final DateTime now = DateTime.now();

    await _db.transaction((Transaction txn) async {
      final List<Map<String, Object?>> rows = await _queryRecordById(
        txn,
        recordId,
      );
      if (rows.isEmpty) {
        throw VaccinationRecordNotFoundException(recordId);
      }
      final ChildVaccinationRecord before = ChildVaccinationRecord.fromMap(
        rows.first,
      );

      final int count = await txn.delete(
        'child_vaccination_records',
        where: 'id = ?',
        whereArgs: <Object?>[recordId],
      );
      if (count == 0) {
        throw VaccinationRecordNotFoundException(recordId);
      }

      await _insertEvent(
        txn,
        childId: before.childId,
        recordId: before.id,
        eventType: VaccinationRecordEventType.deleted,
        snapshotJson: VaccinationRecordSnapshotCodec.encodeDeleted(before),
        createdAt: now,
      );
    });
  }

  Future<List<VaccinationRecordEvent>> listEventsForChild(int childId) async {
    final List<Map<String, Object?>> rows = await _db.query(
      'vaccination_record_events',
      where: 'child_id = ?',
      whereArgs: <Object?>[childId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(VaccinationRecordEvent.fromMap).toList(growable: false);
  }

  void _validateValues({
    required VaccinationRecordDatePrecision precision,
    required CalendarDate? administeredOn,
    required String? notes,
  }) {
    if (precision == VaccinationRecordDatePrecision.unknown) {
      if (administeredOn != null) {
        throw ArgumentError(
          'Unknown date precision cannot carry an administered date.',
        );
      }
    } else if (administeredOn == null) {
      throw ArgumentError(
        'Exact or estimated date precision requires an administered date.',
      );
    }
    if (exceedsVaccinationRecordNotesLimit(notes)) {
      throw ArgumentError('Vaccination record notes exceed the maximum length.');
    }
  }

  Future<List<Map<String, Object?>>> _queryRecordForDose(
    DatabaseExecutor executor,
    int childId,
    String scheduledDoseId,
  ) {
    return executor.query(
      'child_vaccination_records',
      where: 'child_id = ? AND scheduled_dose_id = ?',
      whereArgs: <Object?>[childId, scheduledDoseId],
      limit: 1,
    );
  }

  Future<List<Map<String, Object?>>> _queryRecordById(
    DatabaseExecutor executor,
    int recordId,
  ) {
    return executor.query(
      'child_vaccination_records',
      where: 'id = ?',
      whereArgs: <Object?>[recordId],
      limit: 1,
    );
  }

  Future<void> _insertEvent(
    Transaction txn, {
    required int childId,
    required int recordId,
    required VaccinationRecordEventType eventType,
    required String snapshotJson,
    required DateTime createdAt,
  }) {
    return txn.insert('vaccination_record_events', <String, Object?>{
      'child_id': childId,
      'record_id': recordId,
      'event_type': eventType.storageValue,
      'snapshot_json': snapshotJson,
      'created_at': createdAt.toIso8601String(),
    });
  }
}
