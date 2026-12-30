/// Data-transfer objects for the official vaccination schedule seed.
///
/// These objects describe source data and normalized interpretation separately.
/// They never contain child records or derived statuses.
class ScheduleVersionSeed {
  const ScheduleVersionSeed({
    required this.id,
    required this.countryCode,
    required this.issuer,
    required this.title,
    required this.edition,
    required this.publicationYear,
    required this.regulatoryReference,
    required this.sourceDocumentPath,
    required this.sourceUrl,
    required this.publicationDate,
    required this.effectiveFrom,
    required this.effectiveTo,
    required this.verificationStatus,
    required this.notes,
    required this.isActive,
  });

  final String id;
  final String countryCode;
  final String issuer;
  final String title;
  final String? edition;
  final int? publicationYear;
  final String? regulatoryReference;
  final String? sourceDocumentPath;
  final String? sourceUrl;
  final String? publicationDate;
  final String? effectiveFrom;
  final String? effectiveTo;
  final String verificationStatus;
  final String? notes;
  final bool isActive;

  Map<String, Object?> toMap(DateTime timestamp) {
    final String iso = timestamp.toUtc().toIso8601String();
    return <String, Object?>{
      'id': id,
      'country_code': countryCode,
      'issuer': issuer,
      'title': title,
      'edition': edition,
      'publication_year': publicationYear,
      'regulatory_reference': regulatoryReference,
      'source_document_path': sourceDocumentPath,
      'source_url': sourceUrl,
      'publication_date': publicationDate,
      'effective_from': effectiveFrom,
      'effective_to': effectiveTo,
      'verification_status': verificationStatus,
      'notes': notes,
      'is_active': isActive ? 1 : 0,
      'created_at': iso,
      'updated_at': iso,
    };
  }
}

class VaccineSeed {
  const VaccineSeed({
    required this.id,
    required this.nameSource,
    required this.inChildCatalog,
    required this.sortOrder,
    this.abbreviation,
    this.notes,
  });

  final String id;
  final String nameSource;
  final bool inChildCatalog;
  final int sortOrder;
  final String? abbreviation;
  final String? notes;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'id': id,
      'name_source': nameSource,
      'abbreviation': abbreviation,
      'in_child_catalog': inChildCatalog ? 1 : 0,
      'sort_order': sortOrder,
      'notes': notes,
    };
  }
}

class SourceRowSeed {
  const SourceRowSeed({
    required this.id,
    required this.sourceRowIndex,
    required this.sourcePage,
    required this.vaccineId,
    required this.vaccineNameSource,
    required this.doseLabelSource,
    required this.doseOrdinalSource,
    required this.ageTextSource,
    required this.intervalTextSource,
    required this.considerationsTextSource,
    required this.inChildCalendar,
    this.sourceSpanNote,
    this.notes,
  });

  final String id;
  final int sourceRowIndex;
  final int sourcePage;
  final String vaccineId;
  final String vaccineNameSource;
  final String doseLabelSource;
  final int? doseOrdinalSource;
  final String ageTextSource;
  final String? intervalTextSource;
  final String? considerationsTextSource;
  final bool inChildCalendar;
  final String? sourceSpanNote;
  final String? notes;

  Map<String, Object?> toMap(String scheduleVersionId) {
    return <String, Object?>{
      'id': id,
      'schedule_version_id': scheduleVersionId,
      'source_row_index': sourceRowIndex,
      'source_page': sourcePage,
      'source_span_note': sourceSpanNote,
      'vaccine_id': vaccineId,
      'vaccine_name_source': vaccineNameSource,
      'dose_label_source': doseLabelSource,
      'dose_ordinal_source': doseOrdinalSource,
      'age_text_source': ageTextSource,
      'interval_text_source': intervalTextSource,
      'considerations_text_source': considerationsTextSource,
      'in_child_calendar': inChildCalendar ? 1 : 0,
      'transcription_status': 'verified_against_pdf',
      'notes': notes,
    };
  }
}

class ScheduledDoseSeed {
  const ScheduledDoseSeed({
    required this.id,
    required this.sourceTableRowId,
    required this.vaccineId,
    required this.displayGroupEs,
    required this.displayOrder,
    required this.recommendedAgeStartMonths,
    required this.recommendedAgeEndMonths,
    required this.upperBoundTextSource,
    required this.upperBoundCalculation,
    required this.ageRuleStatus,
    required this.intervalRuleStatus,
    required this.requiresPreviousDose,
    required this.calculationPermission,
    required this.calculationBlockReason,
    required this.interpretationNotes,
  });

  final String id;
  final String sourceTableRowId;
  final String vaccineId;
  final String displayGroupEs;
  final int displayOrder;
  final int recommendedAgeStartMonths;
  final int? recommendedAgeEndMonths;
  final String? upperBoundTextSource;
  final String upperBoundCalculation;
  final String ageRuleStatus;
  final String intervalRuleStatus;
  final bool requiresPreviousDose;
  final String calculationPermission;
  final String calculationBlockReason;
  final String? interpretationNotes;

  Map<String, Object?> toMap(String scheduleVersionId) {
    return <String, Object?>{
      'id': id,
      'schedule_version_id': scheduleVersionId,
      'source_table_row_id': sourceTableRowId,
      'vaccine_id': vaccineId,
      'display_group_es': displayGroupEs,
      'display_order': displayOrder,
      'recommended_age_start_months': recommendedAgeStartMonths,
      'recommended_age_end_months': recommendedAgeEndMonths,
      'upper_bound_text_source': upperBoundTextSource,
      'upper_bound_calculation': upperBoundCalculation,
      // D6: boundary review triggers are never populated.
      'upper_bound_review_trigger_months': null,
      'age_rule_status': ageRuleStatus,
      'interval_rule_status': intervalRuleStatus,
      'requires_previous_dose': requiresPreviousDose ? 1 : 0,
      'calculation_permission': calculationPermission,
      'calculation_block_reason': calculationBlockReason,
      'catch_up_supported': 0,
      'overdue_supported': 0,
      'interpretation_notes': interpretationNotes,
    };
  }
}

class DoseDependencySeed {
  const DoseDependencySeed({
    required this.doseId,
    required this.dependsOnDoseId,
    required this.intervalMonths,
    required this.intervalTextSource,
    required this.intervalAssignment,
    this.intervalDays,
    this.interpretationNote,
  });

  final String doseId;
  final String dependsOnDoseId;
  final int intervalMonths;
  final int? intervalDays;
  final String intervalTextSource;
  final String intervalAssignment;
  final String? interpretationNote;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      'dose_id': doseId,
      'depends_on_dose_id': dependsOnDoseId,
      'interval_months': intervalMonths,
      'interval_days': intervalDays,
      'interval_text_source': intervalTextSource,
      'interval_assignment': intervalAssignment,
      'interpretation_note': interpretationNote,
    };
  }
}
