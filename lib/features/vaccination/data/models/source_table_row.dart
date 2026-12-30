/// Read-only verbatim row from the official source table.
class SourceTableRow {
  const SourceTableRow({
    required this.id,
    required this.scheduleVersionId,
    required this.sourceRowIndex,
    required this.sourcePage,
    required this.sourceSpanNote,
    required this.vaccineId,
    required this.vaccineNameSource,
    required this.doseLabelSource,
    required this.doseOrdinalSource,
    required this.ageTextSource,
    required this.intervalTextSource,
    required this.considerationsTextSource,
    required this.inChildCalendar,
    required this.transcriptionStatus,
    required this.notes,
  });

  factory SourceTableRow.fromMap(Map<String, Object?> map) {
    return SourceTableRow(
      id: map['id']! as String,
      scheduleVersionId: map['schedule_version_id']! as String,
      sourceRowIndex: map['source_row_index']! as int,
      sourcePage: map['source_page']! as int,
      sourceSpanNote: map['source_span_note'] as String?,
      vaccineId: map['vaccine_id']! as String,
      vaccineNameSource: map['vaccine_name_source']! as String,
      doseLabelSource: map['dose_label_source']! as String,
      doseOrdinalSource: map['dose_ordinal_source'] as int?,
      ageTextSource: map['age_text_source']! as String,
      intervalTextSource: map['interval_text_source'] as String?,
      considerationsTextSource: map['considerations_text_source'] as String?,
      inChildCalendar: (map['in_child_calendar']! as int) == 1,
      transcriptionStatus: map['transcription_status']! as String,
      notes: map['notes'] as String?,
    );
  }

  final String id;
  final String scheduleVersionId;
  final int sourceRowIndex;
  final int sourcePage;
  final String? sourceSpanNote;
  final String vaccineId;
  final String vaccineNameSource;
  final String doseLabelSource;
  final int? doseOrdinalSource;
  final String ageTextSource;
  final String? intervalTextSource;
  final String? considerationsTextSource;
  final bool inChildCalendar;
  final String transcriptionStatus;
  final String? notes;
}
