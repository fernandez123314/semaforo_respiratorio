/// Read-only optimal-interval dependency edge between two scheduled doses.
class DoseDependency {
  const DoseDependency({
    required this.doseId,
    required this.dependsOnDoseId,
    required this.intervalMonths,
    required this.intervalDays,
    required this.intervalTextSource,
    required this.intervalAssignment,
    required this.interpretationNote,
  });

  factory DoseDependency.fromMap(Map<String, Object?> map) {
    return DoseDependency(
      doseId: map['dose_id']! as String,
      dependsOnDoseId: map['depends_on_dose_id']! as String,
      intervalMonths: map['interval_months']! as int,
      intervalDays: map['interval_days'] as int?,
      intervalTextSource: map['interval_text_source']! as String,
      intervalAssignment: map['interval_assignment']! as String,
      interpretationNote: map['interpretation_note'] as String?,
    );
  }

  final String doseId;
  final String dependsOnDoseId;
  final int intervalMonths;
  final int? intervalDays;
  final String intervalTextSource;
  final String intervalAssignment;
  final String? interpretationNote;
}
