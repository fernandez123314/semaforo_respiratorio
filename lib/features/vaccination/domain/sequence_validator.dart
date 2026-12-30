import 'calendar_date.dart';
import 'review_reason.dart';
import 'sequence_inputs.dart';
import 'sequence_validation_result.dart';

/// Pure, deterministic validator of documented predecessor sequences.
///
/// It answers one question: does the documented history contain enough
/// predecessor and date information to evaluate [validate]'s target dose?
///
/// Safety invariants:
/// * A dose without a record is "not documented", never "not administered".
/// * Missing predecessors and gaps are never filled or inferred.
/// * Only an exact date inside `[dateOfBirth, today]` can anchor an interval.
///   Unknown, estimated and incoherent dates never do.
/// * The complete predecessor chain is validated, not only the direct one.
/// * No clinical eligibility, protection, catch-up, grace period, minimum
///   interval or automatic repetition is determined.
/// * No clock, database, persistence or notifications are touched; both
///   [CalendarDate] bounds are injected by the caller.
class SequenceValidator {
  const SequenceValidator(this._rules);

  final SequenceRuleSet _rules;

  SequenceValidationResult validate({
    required String doseId,
    required List<DocumentedDose> records,
    required CalendarDate dateOfBirth,
    required CalendarDate today,
  }) {
    final SequenceDependency? firstDependency = _rules.dependencyFor(doseId);
    if (firstDependency == null) {
      final ReviewReason? sequenceReason = _rules.sequenceReviewReasonFor(
        doseId,
      );
      if (sequenceReason != null) {
        return SequenceValidationResult.requiresProfessionalReview(
          issues: <SequenceIssue>[
            SequenceIssue(
              doseId: doseId,
              reason: sequenceReason,
              defect: sequenceReason == ReviewReason.missingDoseSequence
                  ? SequenceDefect.missingDoseSequence
                  : SequenceDefect.intervalAssignmentUnconfirmed,
            ),
          ],
        );
      }
      return SequenceValidationResult.notApplicable();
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

    final List<SequenceIssue> issues = <SequenceIssue>[];
    final Set<String> visited = <String>{doseId};
    CalendarDate? anchorCandidate;
    bool direct = true;

    SequenceDependency? dependency = firstDependency;
    while (dependency != null) {
      final String predecessorId = dependency.dependsOnDoseId;
      if (!visited.add(predecessorId)) {
        throw StateError(
          'Dependency chain for $doseId is cyclic at $predecessorId.',
        );
      }

      final DocumentedDose? record = recordsByDose[predecessorId];
      final SequenceIssue? issue = _evaluatePredecessor(
        predecessorId: predecessorId,
        record: record,
        dateOfBirth: dateOfBirth,
        today: today,
        direct: direct,
      );
      if (issue != null) {
        issues.add(issue);
      } else if (direct) {
        // Only the direct predecessor can anchor the optimal interval, and
        // only when it is exact and coherent.
        anchorCandidate = record!.administeredOn!.addMonths(
          dependency.intervalMonths,
        );
      }

      direct = false;
      dependency = _rules.dependencyFor(predecessorId);
    }

    if (issues.isEmpty) {
      // Every predecessor was exact and coherent, so the direct predecessor
      // supplied the anchor candidate.
      return SequenceValidationResult.sufficientlyDocumented(
        referenceDate: anchorCandidate!,
      );
    }
    return SequenceValidationResult.requiresProfessionalReview(issues: issues);
  }

  SequenceIssue? _evaluatePredecessor({
    required String predecessorId,
    required DocumentedDose? record,
    required CalendarDate dateOfBirth,
    required CalendarDate today,
    required bool direct,
  }) {
    if (record == null) {
      return SequenceIssue(
        doseId: predecessorId,
        reason: direct
            ? ReviewReason.previousDoseNotDocumented
            : ReviewReason.previousDoseSequenceNotDocumented,
        defect: SequenceDefect.notDocumented,
      );
    }

    switch (record.datePrecision) {
      case DoseDatePrecision.unknown:
        return SequenceIssue(
          doseId: predecessorId,
          reason: direct
              ? ReviewReason.previousDoseDateUnknown
              : ReviewReason.previousDoseSequenceNotDocumented,
          defect: SequenceDefect.dateUnknown,
        );
      case DoseDatePrecision.estimated:
        return SequenceIssue(
          doseId: predecessorId,
          reason: direct
              ? ReviewReason.previousDoseDateEstimated
              : ReviewReason.previousDoseSequenceNotDocumented,
          defect: SequenceDefect.dateEstimated,
        );
      case DoseDatePrecision.exact:
        final CalendarDate? date = record.administeredOn;
        if (date == null || date.isBefore(dateOfBirth) || date.isAfter(today)) {
          return SequenceIssue(
            doseId: predecessorId,
            reason: direct
                ? ReviewReason.previousDoseDateIncoherent
                : ReviewReason.previousDoseSequenceNotDocumented,
            defect: SequenceDefect.dateIncoherent,
          );
        }
        return null;
    }
  }
}
