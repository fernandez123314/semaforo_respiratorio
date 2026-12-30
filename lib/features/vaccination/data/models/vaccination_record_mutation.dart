import 'dart:convert';

import '../../domain/calendar_date.dart';
import '../../domain/vaccination_record_rules.dart';
import 'child_vaccination_record.dart';

/// Input values for creating one documented vaccination record.
///
/// Schedule/dose/vaccine identity is captured once on create. Verification
/// status is always derived from [origin].
class VaccinationRecordDraft {
  const VaccinationRecordDraft({
    required this.childId,
    required this.scheduleVersionId,
    required this.scheduledDoseId,
    required this.vaccineId,
    required this.datePrecision,
    required this.origin,
    this.administeredOn,
    this.healthFacility,
    this.notes,
  });

  final int childId;
  final String scheduleVersionId;
  final String scheduledDoseId;
  final String vaccineId;
  final CalendarDate? administeredOn;
  final VaccinationRecordDatePrecision datePrecision;
  final String? healthFacility;
  final String? notes;
  final VaccinationRecordOrigin origin;

  String? get administeredOnIso => datePrecision ==
          VaccinationRecordDatePrecision.unknown
      ? null
      : administeredOn?.toString();

  String? get normalizedHealthFacility =>
      normalizeVaccinationRecordText(healthFacility);

  String? get normalizedNotes => normalizeVaccinationRecordText(notes);

  String get verificationStatus =>
      verificationStatusForRecordOrigin(origin);
}

/// Editable values for an existing documented vaccination record.
class VaccinationRecordUpdate {
  VaccinationRecordUpdate({
    required this.datePrecision,
    required this.origin,
    this.administeredOn,
    this.healthFacility,
    this.notes,
  });

  final CalendarDate? administeredOn;
  final VaccinationRecordDatePrecision datePrecision;
  final String? healthFacility;
  final String? notes;
  final VaccinationRecordOrigin origin;

  String? get administeredOnIso => datePrecision ==
          VaccinationRecordDatePrecision.unknown
      ? null
      : administeredOn?.toString();

  String? get normalizedHealthFacility =>
      normalizeVaccinationRecordText(healthFacility);

  String? get normalizedNotes => normalizeVaccinationRecordText(notes);

  String get verificationStatus =>
      verificationStatusForRecordOrigin(origin);
}

enum VaccinationRecordEventType {
  created('created'),
  updated('updated'),
  deleted('deleted');

  const VaccinationRecordEventType(this.storageValue);

  final String storageValue;

  static VaccinationRecordEventType fromStorage(String value) {
    for (final VaccinationRecordEventType type in values) {
      if (type.storageValue == value) {
        return type;
      }
    }
    throw ArgumentError.value(value, 'value', 'Unknown record event type.');
  }
}

/// Internal audit event stored in `vaccination_record_events`.
///
/// The model is intentionally internal: CP6 exposes no audit screen.
class VaccinationRecordEvent {
  const VaccinationRecordEvent({
    required this.id,
    required this.childId,
    required this.recordId,
    required this.eventType,
    required this.snapshotJson,
    required this.createdAt,
  });

  factory VaccinationRecordEvent.fromMap(Map<String, Object?> map) {
    return VaccinationRecordEvent(
      id: map['id']! as int,
      childId: map['child_id']! as int,
      recordId: map['record_id'] as int?,
      eventType: VaccinationRecordEventType.fromStorage(
        map['event_type']! as String,
      ),
      snapshotJson: map['snapshot_json']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }

  final int id;
  final int childId;
  final int? recordId;
  final VaccinationRecordEventType eventType;
  final String snapshotJson;
  final DateTime createdAt;
}

/// Deterministic JSON snapshots for internal audit events.
///
/// Envelope keys are always written in a fixed order:
/// * created: `{schema, after}`
/// * updated: `{schema, before, after}`
/// * deleted: `{schema, before}`
///
/// Snapshots contain only stored record fields; derived statuses are never
/// included.
abstract final class VaccinationRecordSnapshotCodec {
  static const int schemaVersion = 1;

  static Map<String, Object?> snapshotOf(ChildVaccinationRecord record) {
    return <String, Object?>{
      'id': record.id,
      'childId': record.childId,
      'scheduleVersionId': record.scheduleVersionId,
      'scheduledDoseId': record.scheduledDoseId,
      'vaccineId': record.vaccineId,
      'administeredOn': record.administeredOn,
      'datePrecision': record.datePrecision,
      'healthFacility': record.healthFacility,
      'notes': record.notes,
      'origin': record.origin,
      'verificationStatus': record.verificationStatus,
      'createdAt': record.createdAt.toIso8601String(),
      'updatedAt': record.updatedAt.toIso8601String(),
    };
  }

  static String encodeCreated(ChildVaccinationRecord after) {
    return jsonEncode(<String, Object?>{
      'schema': schemaVersion,
      'after': snapshotOf(after),
    });
  }

  static String encodeUpdated(
    ChildVaccinationRecord before,
    ChildVaccinationRecord after,
  ) {
    return jsonEncode(<String, Object?>{
      'schema': schemaVersion,
      'before': snapshotOf(before),
      'after': snapshotOf(after),
    });
  }

  static String encodeDeleted(ChildVaccinationRecord before) {
    return jsonEncode(<String, Object?>{
      'schema': schemaVersion,
      'before': snapshotOf(before),
    });
  }

  static Map<String, dynamic> decode(String snapshotJson) {
    return jsonDecode(snapshotJson) as Map<String, dynamic>;
  }
}

/// The child/dose slot already has a documented record.
class DuplicateVaccinationRecordException implements Exception {
  const DuplicateVaccinationRecordException(this.existing);

  final ChildVaccinationRecord existing;

  @override
  String toString() =>
      'DuplicateVaccinationRecordException(recordId: ${existing.id})';
}

/// The requested record id does not exist.
class VaccinationRecordNotFoundException implements Exception {
  const VaccinationRecordNotFoundException(this.recordId);

  final int recordId;

  @override
  String toString() =>
      'VaccinationRecordNotFoundException(recordId: $recordId)';
}

/// New-record creation is restricted for children aged 60+ months.
class VaccinationRecordCreationRestrictedException implements Exception {
  const VaccinationRecordCreationRestrictedException();
}
