/// Read-only operational dose row stored in `scheduled_doses`.
///
/// Raw permission/block values are preserved so the domain's storage mappers
/// can reject unrecognized values as unavailable schedule data.
class ScheduledDose {
  const ScheduledDose({
    required this.id,
    required this.scheduleVersionId,
    required this.sourceTableRowId,
    required this.vaccineId,
    required this.displayGroupEs,
    required this.displayOrder,
    required this.recommendedAgeStartMonths,
    required this.recommendedAgeEndMonths,
    required this.upperBoundTextSource,
    required this.upperBoundCalculation,
    required this.upperBoundReviewTriggerMonths,
    required this.ageRuleStatus,
    required this.intervalRuleStatus,
    required this.requiresPreviousDose,
    required this.calculationPermission,
    required this.calculationBlockReason,
    required this.catchUpSupported,
    required this.overdueSupported,
    required this.interpretationNotes,
  });

  factory ScheduledDose.fromMap(Map<String, Object?> map) {
    return ScheduledDose(
      id: map['id']! as String,
      scheduleVersionId: map['schedule_version_id']! as String,
      sourceTableRowId: map['source_table_row_id']! as String,
      vaccineId: map['vaccine_id']! as String,
      displayGroupEs: map['display_group_es']! as String,
      displayOrder: map['display_order']! as int,
      recommendedAgeStartMonths:
          map['recommended_age_start_months']! as int,
      recommendedAgeEndMonths: map['recommended_age_end_months'] as int?,
      upperBoundTextSource: map['upper_bound_text_source'] as String?,
      upperBoundCalculation: map['upper_bound_calculation']! as String,
      upperBoundReviewTriggerMonths:
          map['upper_bound_review_trigger_months'] as int?,
      ageRuleStatus: map['age_rule_status']! as String,
      intervalRuleStatus: map['interval_rule_status']! as String,
      requiresPreviousDose: (map['requires_previous_dose']! as int) == 1,
      calculationPermission: map['calculation_permission']! as String,
      calculationBlockReason: map['calculation_block_reason']! as String,
      catchUpSupported: (map['catch_up_supported']! as int) == 1,
      overdueSupported: (map['overdue_supported']! as int) == 1,
      interpretationNotes: map['interpretation_notes'] as String?,
    );
  }

  final String id;
  final String scheduleVersionId;
  final String sourceTableRowId;
  final String vaccineId;
  final String displayGroupEs;
  final int displayOrder;
  final int recommendedAgeStartMonths;
  final int? recommendedAgeEndMonths;
  final String? upperBoundTextSource;
  final String upperBoundCalculation;
  final int? upperBoundReviewTriggerMonths;
  final String ageRuleStatus;
  final String intervalRuleStatus;
  final bool requiresPreviousDose;
  final String calculationPermission;
  final String calculationBlockReason;
  final bool catchUpSupported;
  final bool overdueSupported;
  final String? interpretationNotes;
}
