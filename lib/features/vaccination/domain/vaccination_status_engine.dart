import 'calendar_date.dart';
import 'review_reason.dart';
import 'sequence_inputs.dart';
import 'sequence_validation_result.dart';
import 'sequence_validator.dart';
import 'vaccination_dose_rule.dart';
import 'vaccination_status.dart';

/// Pure, deterministic vaccination status engine.
///
/// The engine derives informational statuses at query time from an injected
/// reference date (`today`), the child's date of birth, scheduled dose rules,
/// existing documented records and the approved sequence dependency rules.
/// It never reads the system clock, touches SQLite, writes derived statuses,
/// computes catch-up/restart/grace/minimum-interval rules, or emits `due` or
/// `overdue`.
///
/// Safety rules implemented:
/// * Missing records are "not documented", never proof of non-administration.
/// * Unknown, estimated and incoherent record dates are distinguishable and
///   never anchor an interval.
/// * Only an exact, coherent predecessor date inside `[dateOfBirth, today]`
///   can anchor an informational optimal-interval reference date.
/// * Sequence validation is delegated to [SequenceValidator]; no logic is
///   duplicated here.
/// * `display_only` rows preserve their classification and canonical block
///   reason while following the approved D4 age gate: `upcoming` with a
///   visible warning before the recommended age, `requiresProfessionalReview`
///   at/after it, and `completedNeedsReview` when a record exists. These are
///   organizational safety states, never clinical determinations.
/// * Children aged 60 months or older receive the approved neutral app-scope
///   notice and no calculated statuses or buckets. Age 60 months is app scope
///   only, never a clinical boundary or automatic review trigger.
/// * Upper-bound source text and triggers are not part of the rule model and
///   are never read.
class VaccinationStatusEngine {
  VaccinationStatusEngine(SequenceRuleSet sequenceRules)
    : _sequenceRules = sequenceRules,
      _sequenceValidator = SequenceValidator(sequenceRules);

  final SequenceRuleSet _sequenceRules;
  final SequenceValidator _sequenceValidator;

  /// Evaluates all supplied [doseRules] against [records].
  ///
  /// [today] and [dateOfBirth] are supplied by the caller. Results are
  /// returned in deterministic `displayOrder` then dose-id order. Input
  /// collections and records are never modified or persisted.
  VaccinationEvaluation evaluate({
    required CalendarDate today,
    CalendarDate? dateOfBirth,
    required Iterable<VaccinationDoseRule> doseRules,
    required Iterable<DocumentedDose> records,
  }) {
    final List<VaccinationDoseRule> rules =
        List<VaccinationDoseRule>.of(doseRules)
          ..sort((VaccinationDoseRule a, VaccinationDoseRule b) {
            final int byOrder = a.displayOrder.compareTo(b.displayOrder);
            if (byOrder != 0) {
              return byOrder;
            }
            return a.id.compareTo(b.id);
          });

    final Set<String> ruleIds = <String>{};
    for (final VaccinationDoseRule rule in rules) {
      if (!ruleIds.add(rule.id)) {
        throw ArgumentError.value(
          rule.id,
          'doseRules',
          'duplicate scheduled dose rule',
        );
      }
    }

    final Map<String, DocumentedDose> recordsByDose =
        <String, DocumentedDose>{};
    for (final DocumentedDose record in records) {
      if (recordsByDose.containsKey(record.scheduledDoseId)) {
        throw ArgumentError.value(
          record.scheduledDoseId,
          'records',
          'multiple records supplied for one scheduled dose',
        );
      }
      recordsByDose[record.scheduledDoseId] = record;
    }
    final List<DocumentedDose> recordList = List<DocumentedDose>.unmodifiable(
      recordsByDose.values,
    );

    final CalendarDate? validDateOfBirth =
        dateOfBirth != null && !dateOfBirth.isAfter(today) ? dateOfBirth : null;
    final bool dateOfBirthUnavailable = validDateOfBirth == null;
    final bool outsideChildCalendarScope =
        validDateOfBirth != null &&
        today.isSameOrAfter(
          validDateOfBirth.addMonths(childCalendarScopeThresholdMonths),
        );

    final List<VaccinationDoseResult> results = <VaccinationDoseResult>[];
    for (final VaccinationDoseRule rule in rules) {
      final DocumentedDose? record = recordsByDose[rule.id];
      if (dateOfBirthUnavailable) {
        results.add(
          _buildResult(
            rule: rule,
            record: record,
            status: VaccinationStatus.insufficientInformation,
            reasons: const <ReviewReason>[ReviewReason.dateOfBirthUnavailable],
            ageReferenceDate: null,
            intervalReferenceDate: null,
          ),
        );
      } else if (outsideChildCalendarScope) {
        results.add(
          _buildResult(
            rule: rule,
            record: record,
            status: null,
            reasons: const <ReviewReason>[],
            ageReferenceDate: null,
            intervalReferenceDate: null,
          ),
        );
      } else {
        results.add(
          _evaluateInScope(
            rule: rule,
            record: record,
            dateOfBirth: validDateOfBirth,
            today: today,
            allRecords: recordList,
          ),
        );
      }
    }

    return VaccinationEvaluation(
      evaluatedOn: today,
      dateOfBirth: dateOfBirth,
      isOutsideChildCalendarScope: outsideChildCalendarScope,
      scopeNoticeEs: outsideChildCalendarScope
          ? childCalendarScopeNoticeEs
          : null,
      doses: results,
    );
  }

  VaccinationDoseResult _evaluateInScope({
    required VaccinationDoseRule rule,
    required DocumentedDose? record,
    required CalendarDate dateOfBirth,
    required CalendarDate today,
    required List<DocumentedDose> allRecords,
  }) {
    final DoseCalculationPermission? permission = rule.permission;
    final int? startMonths = rule.recommendedAgeStartMonths;
    final DoseBlockReason? blockReason = rule.blockReason;

    bool ruleIsCoherent =
        rule.id.isNotEmpty &&
        permission != null &&
        startMonths != null &&
        startMonths >= 0 &&
        blockReason != null &&
        rule.vaccineId.isNotEmpty;

    if (ruleIsCoherent &&
        permission == DoseCalculationPermission.displayOnly &&
        blockReason == DoseBlockReason.none) {
      // Every display_only row must preserve an explicit blocking restriction.
      ruleIsCoherent = false;
    }
    if (ruleIsCoherent &&
        permission != DoseCalculationPermission.displayOnly &&
        blockReason != DoseBlockReason.none) {
      // Non-display rows must not carry a blocking restriction.
      ruleIsCoherent = false;
    }
    if (ruleIsCoherent &&
        permission == DoseCalculationPermission.ageAndInterval &&
        _sequenceRules.dependencyFor(rule.id) == null) {
      // An age_and_interval row without dependency data cannot be evaluated.
      ruleIsCoherent = false;
    }

    if (!ruleIsCoherent) {
      return _buildResult(
        rule: rule,
        record: record,
        status: VaccinationStatus.insufficientInformation,
        reasons: const <ReviewReason>[ReviewReason.scheduleDataUnavailable],
        ageReferenceDate: null,
        intervalReferenceDate: null,
      );
    }

    final DoseCalculationPermission resolvedPermission = permission!;
    final int resolvedStartMonths = startMonths!;
    final DoseBlockReason resolvedBlockReason = blockReason!;

    final CalendarDate ageReferenceDate = dateOfBirth.addMonths(
      resolvedStartMonths,
    );
    final ReviewReason? blockReasonCanonical = resolvedBlockReason.reviewReason;
    final List<ReviewReason> blockReasons = blockReasonCanonical == null
        ? const <ReviewReason>[]
        : <ReviewReason>[blockReasonCanonical];

    if (resolvedPermission == DoseCalculationPermission.displayOnly) {
      // Organizational safety restriction (D7) with the approved D4 age gate.
      // No interval calculation, eligibility decision or clinical inference is
      // performed; the row keeps its canonical block reason and existing
      // record information.
      if (record != null) {
        return _buildResult(
          rule: rule,
          record: record,
          status: VaccinationStatus.completedNeedsReview,
          reasons: blockReasons,
          ageReferenceDate: ageReferenceDate,
          intervalReferenceDate: null,
        );
      }
      final bool ageReached = !today.isBefore(ageReferenceDate);
      return _buildResult(
        rule: rule,
        record: null,
        status: ageReached
            ? VaccinationStatus.requiresProfessionalReview
            : VaccinationStatus.upcoming,
        reasons: blockReasons,
        ageReferenceDate: ageReferenceDate,
        intervalReferenceDate: null,
      );
    }

    if (resolvedPermission == DoseCalculationPermission.ageOnly) {
      if (record != null) {
        final List<ReviewReason> reasons = <ReviewReason>[
          ..._recordReasons(record, dateOfBirth, today),
          ...blockReasons,
        ];
        return _buildResult(
          rule: rule,
          record: record,
          status: reasons.isEmpty
              ? VaccinationStatus.completed
              : VaccinationStatus.completedNeedsReview,
          reasons: reasons,
          ageReferenceDate: ageReferenceDate,
          intervalReferenceDate: null,
        );
      }

      final bool ageReached = !today.isBefore(ageReferenceDate);
      if (!ageReached) {
        // An unresolved restriction stays upcoming with a visible warning.
        return _buildResult(
          rule: rule,
          record: null,
          status: VaccinationStatus.upcoming,
          reasons: blockReasons,
          ageReferenceDate: ageReferenceDate,
          intervalReferenceDate: null,
        );
      }
      if (blockReasons.isNotEmpty) {
        return _buildResult(
          rule: rule,
          record: null,
          status: VaccinationStatus.requiresProfessionalReview,
          reasons: blockReasons,
          ageReferenceDate: ageReferenceDate,
          intervalReferenceDate: null,
        );
      }
      return _buildResult(
        rule: rule,
        record: null,
        status: VaccinationStatus.ageReached,
        reasons: const <ReviewReason>[],
        ageReferenceDate: ageReferenceDate,
        intervalReferenceDate: null,
      );
    }

    // age_and_interval: full dependency chain is validated by SequenceValidator.
    final SequenceValidationResult sequence = _sequenceValidator.validate(
      doseId: rule.id,
      records: allRecords,
      dateOfBirth: dateOfBirth,
      today: today,
    );
    if (sequence.isNotApplicable) {
      // Defensive guard: a dependency edge exists for this dose, so the
      // validator must return a sequence verdict. Treat inconsistency as
      // unavailable schedule data rather than guessing.
      return _buildResult(
        rule: rule,
        record: record,
        status: VaccinationStatus.insufficientInformation,
        reasons: const <ReviewReason>[ReviewReason.scheduleDataUnavailable],
        ageReferenceDate: null,
        intervalReferenceDate: null,
      );
    }

    final List<ReviewReason> sequenceReasons =
        sequence.requiresProfessionalReview
        ? sequence.reasons
        : const <ReviewReason>[];
    final CalendarDate? intervalReferenceDate =
        sequence.isSufficientlyDocumented ? sequence.referenceDate : null;
    final List<ReviewReason> unresolvedReasons = <ReviewReason>[
      ...sequenceReasons,
      ...blockReasons,
    ];
    final bool unresolved = unresolvedReasons.isNotEmpty;
    final bool ageReached = !today.isBefore(ageReferenceDate);

    if (record != null) {
      final List<ReviewReason> recordReasons = _recordReasons(
        record,
        dateOfBirth,
        today,
      );
      final List<ReviewReason> reasons = <ReviewReason>[
        ...recordReasons,
        ...sequenceReasons,
        ...blockReasons,
      ];
      // The early-interval check compares the recorded date with the
      // informational optimal interval only when both the record date and the
      // full predecessor chain are valid enough to calculate it.
      if (recordReasons.isEmpty && sequence.isSufficientlyDocumented) {
        final CalendarDate? optimalReference = sequence.referenceDate;
        final CalendarDate? administeredOn = record.administeredOn;
        if (optimalReference != null &&
            administeredOn != null &&
            administeredOn.isBefore(optimalReference)) {
          reasons.add(ReviewReason.recordIntervalBeforeOptimal);
        }
      }
      return _buildResult(
        rule: rule,
        record: record,
        status: reasons.isEmpty
            ? VaccinationStatus.completed
            : VaccinationStatus.completedNeedsReview,
        reasons: reasons,
        ageReferenceDate: ageReferenceDate,
        intervalReferenceDate: intervalReferenceDate,
      );
    }

    if (!ageReached) {
      // Before the age reference, an unresolved rule stays upcoming while
      // exposing its persistent review warning.
      return _buildResult(
        rule: rule,
        record: null,
        status: VaccinationStatus.upcoming,
        reasons: unresolvedReasons,
        ageReferenceDate: ageReferenceDate,
        intervalReferenceDate: intervalReferenceDate,
      );
    }

    if (unresolved) {
      return _buildResult(
        rule: rule,
        record: null,
        status: VaccinationStatus.requiresProfessionalReview,
        reasons: unresolvedReasons,
        ageReferenceDate: ageReferenceDate,
        intervalReferenceDate: intervalReferenceDate,
      );
    }

    final CalendarDate optimalReference = sequence.referenceDate!;
    final bool intervalReached = !today.isBefore(optimalReference);
    return _buildResult(
      rule: rule,
      record: null,
      status: intervalReached
          ? VaccinationStatus.intervalValidated
          : VaccinationStatus.intervalPending,
      reasons: const <ReviewReason>[],
      ageReferenceDate: ageReferenceDate,
      intervalReferenceDate: optimalReference,
    );
  }

  List<ReviewReason> _recordReasons(
    DocumentedDose record,
    CalendarDate dateOfBirth,
    CalendarDate today,
  ) {
    switch (record.datePrecision) {
      case DoseDatePrecision.unknown:
        return <ReviewReason>[ReviewReason.recordDateUnknown];
      case DoseDatePrecision.estimated:
        return <ReviewReason>[ReviewReason.recordDateEstimated];
      case DoseDatePrecision.exact:
        final CalendarDate? administeredOn = record.administeredOn;
        if (administeredOn == null) {
          return <ReviewReason>[ReviewReason.recordDateUnknown];
        }
        if (administeredOn.isBefore(dateOfBirth) ||
            administeredOn.isAfter(today)) {
          return <ReviewReason>[ReviewReason.recordDateIncoherent];
        }
        return const <ReviewReason>[];
    }
  }

  VaccinationDoseResult _buildResult({
    required VaccinationDoseRule rule,
    required DocumentedDose? record,
    required VaccinationStatus? status,
    required Iterable<ReviewReason> reasons,
    required CalendarDate? ageReferenceDate,
    required CalendarDate? intervalReferenceDate,
  }) {
    return VaccinationDoseResult(
      doseId: rule.id,
      vaccineId: rule.vaccineId,
      displayOrder: rule.displayOrder,
      permission: rule.permission,
      status: status,
      reasons: _normalizeReasons(reasons),
      ageReferenceDate: ageReferenceDate,
      intervalReferenceDate: intervalReferenceDate,
      recordedDate: record?.administeredOn,
      recordedDatePrecision: record?.datePrecision,
      hasDocumentedRecord: record != null,
    );
  }
}

List<ReviewReason> _normalizeReasons(Iterable<ReviewReason> reasons) {
  final Set<ReviewReason> unique = reasons.toSet();
  if (unique.isEmpty) {
    return const <ReviewReason>[];
  }
  return unique.toList()
    ..sort((ReviewReason a, ReviewReason b) => a.index.compareTo(b.index));
}
