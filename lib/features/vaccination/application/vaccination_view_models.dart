import 'package:flutter/foundation.dart';

import '../data/models/child_vaccination_record.dart';
import '../data/models/dose_dependency.dart';
import '../data/models/schedule_version.dart';
import '../data/models/scheduled_dose.dart';
import '../data/models/source_table_row.dart';
import '../data/models/vaccine.dart';
import '../domain/calendar_date.dart';
import '../domain/review_reason.dart';
import '../domain/sequence_inputs.dart';
import '../domain/vaccination_dose_rule.dart';
import '../domain/vaccination_progress.dart';
import '../domain/vaccination_status.dart';
import '../domain/vaccination_status_engine.dart';

/// Immutable schedule snapshot loaded for the active version.
class VaccinationScheduleData {
  VaccinationScheduleData({
    required List<ScheduleVersion> versions,
    required this.activeVersion,
    required List<Vaccine> vaccines,
    required List<SourceTableRow> sourceRows,
    required List<ScheduledDose> doses,
    required List<DoseDependency> dependencies,
  }) : versions = List<ScheduleVersion>.unmodifiable(versions),
       vaccines = List<Vaccine>.unmodifiable(vaccines),
       sourceRows = List<SourceTableRow>.unmodifiable(sourceRows),
       doses = List<ScheduledDose>.unmodifiable(doses),
       dependencies = List<DoseDependency>.unmodifiable(dependencies),
       vaccinesById = Map<String, Vaccine>.unmodifiable(
         <String, Vaccine>{
           for (final Vaccine vaccine in vaccines) vaccine.id: vaccine,
         },
       ),
       sourceRowsById = Map<String, SourceTableRow>.unmodifiable(
         <String, SourceTableRow>{
           for (final SourceTableRow row in sourceRows) row.id: row,
         },
       ),
       dosesById = Map<String, ScheduledDose>.unmodifiable(
         <String, ScheduledDose>{
           for (final ScheduledDose dose in doses) dose.id: dose,
         },
       ),
       dosesBySourceRowId = Map<String, ScheduledDose>.unmodifiable(
         <String, ScheduledDose>{
           for (final ScheduledDose dose in doses)
             dose.sourceTableRowId: dose,
         },
       ),
       dependenciesByDoseId = Map<String, DoseDependency>.unmodifiable(
         <String, DoseDependency>{
           for (final DoseDependency dependency in dependencies)
             dependency.doseId: dependency,
         },
       );

  final List<ScheduleVersion> versions;
  final ScheduleVersion activeVersion;
  final List<Vaccine> vaccines;
  final List<SourceTableRow> sourceRows;
  final List<ScheduledDose> doses;
  final List<DoseDependency> dependencies;
  final Map<String, Vaccine> vaccinesById;
  final Map<String, SourceTableRow> sourceRowsById;
  final Map<String, ScheduledDose> dosesById;
  final Map<String, ScheduledDose> dosesBySourceRowId;
  final Map<String, DoseDependency> dependenciesByDoseId;

  /// All source rows grouped by vaccine in catalog order, preserving the
  /// printed source-row order inside each group.
  List<VaccinationSourceGroup> get sourceGroups {
    final List<VaccinationSourceGroup> groups = <VaccinationSourceGroup>[];
    final Set<String> grouped = <String>{};

    for (final Vaccine vaccine in vaccines) {
      final List<SourceTableRow> rows =
          sourceRows
              .where((SourceTableRow row) => row.vaccineId == vaccine.id)
              .toList(growable: false)
            ..sort(
              (SourceTableRow a, SourceTableRow b) =>
                  a.sourceRowIndex.compareTo(b.sourceRowIndex),
            );
      if (rows.isEmpty) {
        continue;
      }
      grouped.add(vaccine.id);
      groups.add(
        VaccinationSourceGroup(
          vaccine: vaccine,
          vaccineId: vaccine.id,
          vaccineName: vaccine.nameSource,
          rows: rows,
        ),
      );
    }

    for (final SourceTableRow row in sourceRows) {
      if (grouped.contains(row.vaccineId)) {
        continue;
      }
      grouped.add(row.vaccineId);
      final List<SourceTableRow> rows =
          sourceRows
              .where((SourceTableRow item) => item.vaccineId == row.vaccineId)
              .toList(growable: false)
            ..sort(
              (SourceTableRow a, SourceTableRow b) =>
                  a.sourceRowIndex.compareTo(b.sourceRowIndex),
            );
      groups.add(
        VaccinationSourceGroup(
          vaccine: vaccinesById[row.vaccineId],
          vaccineId: row.vaccineId,
          vaccineName: row.vaccineNameSource,
          rows: rows,
        ),
      );
    }

    return List<VaccinationSourceGroup>.unmodifiable(groups);
  }

  /// Builds the domain sequence rules from stored dependencies and canonical
  /// sequence-level block reasons. No clinical inference is added here.
  SequenceRuleSet toSequenceRuleSet() {
    final Map<String, ReviewReason> sequenceReviewReasons =
        <String, ReviewReason>{};
    for (final ScheduledDose dose in doses) {
      final DoseBlockReason? blockReason = DoseBlockReason.fromStorage(
        dose.calculationBlockReason,
      );
      final ReviewReason? reviewReason = blockReason?.reviewReason;
      if (reviewReason == ReviewReason.missingDoseSequence ||
          reviewReason == ReviewReason.intervalAssignmentUnconfirmed) {
        sequenceReviewReasons[dose.id] = reviewReason!;
      }
    }
    return SequenceRuleSet(
      dependencies: dependencies.map(
        (DoseDependency dependency) => SequenceDependency(
          doseId: dependency.doseId,
          dependsOnDoseId: dependency.dependsOnDoseId,
          intervalMonths: dependency.intervalMonths,
        ),
      ),
      sequenceReviewReasons: sequenceReviewReasons,
    );
  }
}

class VaccinationSourceGroup {
  const VaccinationSourceGroup({
    required this.vaccine,
    required this.vaccineId,
    required this.vaccineName,
    required this.rows,
  });

  final Vaccine? vaccine;
  final String vaccineId;
  final String vaccineName;
  final List<SourceTableRow> rows;
}

/// Calendar status filters approved for CP5.
enum VaccinationCalendarFilter { all, upcoming, registered, needsReview }

/// Read model for one operational dose joined with its source row, rule,
/// dependency and any documented record.
class VaccinationDoseView {
  const VaccinationDoseView({
    required this.dose,
    required this.sourceRow,
    required this.vaccine,
    required this.dependency,
    required this.previousDose,
    required this.previousSourceRow,
    required this.previousVaccine,
    required this.result,
    required this.record,
  });

  final ScheduledDose dose;
  final SourceTableRow? sourceRow;
  final Vaccine? vaccine;
  final DoseDependency? dependency;
  final ScheduledDose? previousDose;
  final SourceTableRow? previousSourceRow;
  final Vaccine? previousVaccine;
  final VaccinationDoseResult result;
  final ChildVaccinationRecord? record;

  String get id => dose.id;
  int get displayOrder => dose.displayOrder;

  String get vaccineName =>
      sourceRow?.vaccineNameSource ??
      vaccine?.nameSource ??
      dose.vaccineId;

  String get doseLabel => sourceRow?.doseLabelSource ?? dose.displayGroupEs;

  String get ageTextSource =>
      sourceRow?.ageTextSource ?? '${dose.recommendedAgeStartMonths} meses';

  String? get intervalTextSource => sourceRow?.intervalTextSource;

  String? get considerationsTextSource =>
      sourceRow?.considerationsTextSource;

  int? get sourcePage => sourceRow?.sourcePage;

  bool get hasReviewReason => result.reasons.isNotEmpty;

  DoseBlockReason? get blockReason =>
      DoseBlockReason.fromStorage(dose.calculationBlockReason);

  ReviewReason? get blockReasonReviewReason => blockReason?.reviewReason;

  bool get isRestricted {
    final DoseBlockReason? reason = blockReason;
    return reason != null && reason != DoseBlockReason.none;
  }

  String get previousVaccineName =>
      previousSourceRow?.vaccineNameSource ??
      previousVaccine?.nameSource ??
      previousDose?.vaccineId ??
      '';

  String get previousDoseLabel =>
      previousSourceRow?.doseLabelSource ?? previousDose?.displayGroupEs ?? '';
}

/// Child-specific read model joining profile date of birth, active schedule,
/// documented records, derived statuses and the five-bucket progress summary.
class VaccinationChildOverview {
  VaccinationChildOverview({
    required this.childId,
    required this.dateOfBirth,
    required this.evaluation,
    required List<VaccinationDoseView> doses,
    required this.progress,
    required List<VaccinationDoseView> overviewItems,
    required Map<String, ChildVaccinationRecord> recordsByDoseId,
  }) : doses = List<VaccinationDoseView>.unmodifiable(doses),
       overviewItems = List<VaccinationDoseView>.unmodifiable(overviewItems),
       recordsByDoseId = Map<String, ChildVaccinationRecord>.unmodifiable(
         recordsByDoseId,
       ),
       dosesById = Map<String, VaccinationDoseView>.unmodifiable(
         <String, VaccinationDoseView>{
           for (final VaccinationDoseView dose in doses) dose.id: dose,
         },
       );

  final int childId;
  final CalendarDate dateOfBirth;
  final VaccinationEvaluation evaluation;

  /// All 22 operational doses in source display order.
  final List<VaccinationDoseView> doses;
  final Map<String, VaccinationDoseView> dosesById;

  /// `null` for children aged 60 months or older (D18 scope notice).
  final VaccinationProgressSummary? progress;

  /// Up to three non-completed operational rows in display order. Always
  /// empty for children aged 60 months or older.
  final List<VaccinationDoseView> overviewItems;

  final Map<String, ChildVaccinationRecord> recordsByDoseId;

  bool get isOutsideChildCalendarScope =>
      evaluation.isOutsideChildCalendarScope;

  String? get scopeNoticeEs => evaluation.scopeNoticeEs;

  VaccinationDoseView? doseById(String doseId) => dosesById[doseId];

  List<VaccinationDoseView> dosesForFilter(VaccinationCalendarFilter filter) {
    return doses
        .where((VaccinationDoseView dose) => switch (filter) {
          VaccinationCalendarFilter.all => true,
          VaccinationCalendarFilter.upcoming =>
            dose.result.status == VaccinationStatus.upcoming,
          VaccinationCalendarFilter.registered =>
            dose.result.status == VaccinationStatus.completed,
          VaccinationCalendarFilter.needsReview =>
            dose.result.status == VaccinationStatus.completedNeedsReview ||
                dose.result.status ==
                    VaccinationStatus.requiresProfessionalReview ||
                dose.result.status == VaccinationStatus.insufficientInformation,
        })
        .toList(growable: false);
  }
}

/// Family key for the child-specific overview provider.
@immutable
class VaccinationChildQuery {
  const VaccinationChildQuery({
    required this.childId,
    required this.dateOfBirth,
  });

  final int childId;
  final DateTime dateOfBirth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VaccinationChildQuery &&
          childId == other.childId &&
          dateOfBirth == other.dateOfBirth;

  @override
  int get hashCode => Object.hash(childId, dateOfBirth);
}

/// Builds the deterministic child overview from DB-loaded data.
VaccinationChildOverview buildVaccinationChildOverview({
  required int childId,
  required DateTime dateOfBirth,
  required VaccinationScheduleData schedule,
  required List<ChildVaccinationRecord> records,
  required CalendarDate today,
}) {
  final CalendarDate birthDate = CalendarDate.fromDateTime(dateOfBirth);
  final VaccinationStatusEngine engine = VaccinationStatusEngine(
    schedule.toSequenceRuleSet(),
  );
  final VaccinationEvaluation evaluation = engine.evaluate(
    today: today,
    dateOfBirth: birthDate,
    doseRules: schedule.doses.map(_ruleForDose),
    records: records.map(_documentedDoseFrom),
  );

  final Map<String, ChildVaccinationRecord> recordsByDoseId =
      <String, ChildVaccinationRecord>{
        for (final ChildVaccinationRecord record in records)
          record.scheduledDoseId: record,
      };

  final List<VaccinationDoseView> doses = <VaccinationDoseView>[];
  for (final VaccinationDoseResult result in evaluation.doses) {
    final ScheduledDose? dose = schedule.dosesById[result.doseId];
    if (dose == null) {
      continue;
    }
    final SourceTableRow? sourceRow =
        schedule.sourceRowsById[dose.sourceTableRowId];
    final DoseDependency? dependency =
        schedule.dependenciesByDoseId[dose.id];
    final ScheduledDose? previousDose = dependency == null
        ? null
        : schedule.dosesById[dependency.dependsOnDoseId];
    final SourceTableRow? previousSourceRow = previousDose == null
        ? null
        : schedule.sourceRowsById[previousDose.sourceTableRowId];
    doses.add(
      VaccinationDoseView(
        dose: dose,
        sourceRow: sourceRow,
        vaccine: schedule.vaccinesById[dose.vaccineId],
        dependency: dependency,
        previousDose: previousDose,
        previousSourceRow: previousSourceRow,
        previousVaccine: previousDose == null
            ? null
            : schedule.vaccinesById[previousDose.vaccineId],
        result: result,
        record: recordsByDoseId[dose.id],
      ),
    );
  }

  final VaccinationProgressSummary? progress =
      VaccinationProgressSummary.fromEvaluation(evaluation);
  final List<VaccinationDoseView> overviewItems = evaluation
      .isOutsideChildCalendarScope
      ? const <VaccinationDoseView>[]
      : doses
            .where(
              (VaccinationDoseView dose) =>
                  dose.result.status != VaccinationStatus.completed,
            )
            .take(3)
            .toList(growable: false);

  return VaccinationChildOverview(
    childId: childId,
    dateOfBirth: birthDate,
    evaluation: evaluation,
    doses: doses,
    progress: progress,
    overviewItems: overviewItems,
    recordsByDoseId: recordsByDoseId,
  );
}

VaccinationDoseRule _ruleForDose(ScheduledDose dose) {
  return VaccinationDoseRule.fromStorage(
    id: dose.id,
    vaccineId: dose.vaccineId,
    displayOrder: dose.displayOrder,
    calculationPermission: dose.calculationPermission,
    calculationBlockReason: dose.calculationBlockReason,
    recommendedAgeStartMonths: dose.recommendedAgeStartMonths,
  );
}

DocumentedDose _documentedDoseFrom(ChildVaccinationRecord record) {
  final DoseDatePrecision precision = switch (record.datePrecision) {
    'exact' => DoseDatePrecision.exact,
    'estimated' => DoseDatePrecision.estimated,
    _ => DoseDatePrecision.unknown,
  };
  if (precision == DoseDatePrecision.unknown) {
    return DocumentedDose(
      scheduledDoseId: record.scheduledDoseId,
      datePrecision: DoseDatePrecision.unknown,
    );
  }
  final String? rawDate = record.administeredOn;
  final CalendarDate? parsedDate = rawDate == null
      ? null
      : CalendarDate.tryParse(rawDate);
  if (parsedDate == null) {
    // A malformed stored date never anchors an interval; the record stays
    // documented and surfaces as an unknown-date review item.
    return DocumentedDose(
      scheduledDoseId: record.scheduledDoseId,
      datePrecision: DoseDatePrecision.unknown,
    );
  }
  return DocumentedDose(
    scheduledDoseId: record.scheduledDoseId,
    datePrecision: precision,
    administeredOn: parsedDate,
  );
}
