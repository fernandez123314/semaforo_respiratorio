/// Read-only documented vaccination record stored for one child.
///
/// Raw storage values for date precision and origin are preserved. Derived
/// statuses are never stored or exposed by this model.
class ChildVaccinationRecord {
  const ChildVaccinationRecord({
    required this.id,
    required this.childId,
    required this.scheduleVersionId,
    required this.scheduledDoseId,
    required this.vaccineId,
    required this.administeredOn,
    required this.datePrecision,
    required this.healthFacility,
    required this.notes,
    required this.origin,
    required this.verificationStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ChildVaccinationRecord.fromMap(Map<String, Object?> map) {
    return ChildVaccinationRecord(
      id: map['id']! as int,
      childId: map['child_id']! as int,
      scheduleVersionId: map['schedule_version_id']! as String,
      scheduledDoseId: map['scheduled_dose_id']! as String,
      vaccineId: map['vaccine_id']! as String,
      administeredOn: map['administered_on'] as String?,
      datePrecision: map['date_precision']! as String,
      healthFacility: map['health_facility'] as String?,
      notes: map['notes'] as String?,
      origin: map['origin']! as String,
      verificationStatus: map['verification_status']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }

  final int id;
  final int childId;
  final String scheduleVersionId;
  final String scheduledDoseId;
  final String vaccineId;
  final String? administeredOn;
  final String datePrecision;
  final String? healthFacility;
  final String? notes;
  final String origin;
  final String verificationStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
}
