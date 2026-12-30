import 'calendar_date.dart';
import 'review_reason.dart';

/// Overall outcome of validating the sequence context for one scheduled dose.
enum SequenceValidationStatus {
  /// No dependency edge or sequence review rule is configured for the dose;
  /// the validator makes no claim about a predecessor sequence.
  notApplicable,

  /// Every required predecessor is documented with an exact, coherent date.
  sufficientlyDocumented,

  /// The sequence cannot be evaluated as documented; see [reasons].
  requiresProfessionalReview,
}

/// Non-canonical diagnostic detail explaining an issue. These values are for
/// explanation only and are never emitted as review reason identifiers.
enum SequenceDefect {
  notDocumented,
  dateUnknown,
  dateEstimated,
  dateIncoherent,
  missingDoseSequence,
  intervalAssignmentUnconfirmed,
}

/// One reason a chain element cannot be validated, linked to the configured
/// dose it concerns.
class SequenceIssue {
  const SequenceIssue({
    required this.doseId,
    required this.reason,
    required this.defect,
  });

  /// The configured dose id the issue concerns. For chain defects this is the
  /// predecessor dose id; for unlinked sequences it is the evaluated dose.
  final String doseId;

  /// Canonical review reason for this issue.
  final ReviewReason reason;

  /// Detailed diagnostic for explanation only.
  final SequenceDefect defect;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SequenceIssue &&
          doseId == other.doseId &&
          reason == other.reason &&
          defect == other.defect;

  @override
  int get hashCode => Object.hash(doseId, reason, defect);

  @override
  String toString() =>
      'SequenceIssue(doseId: $doseId, reason: ${reason.name}, '
      'defect: ${defect.name})';
}

/// Immutable outcome of validating a dose's documented predecessor sequence.
///
/// [referenceDate], when present, is purely informational: it is the direct
/// predecessor's exact date plus the source's optimal interval. It is never an
/// appointment, a clinical authorization, or a statement that vaccination is
/// indicated. It is only computed when the full chain is sufficiently
/// documented.
class SequenceValidationResult {
  SequenceValidationResult._({
    required this.status,
    required List<ReviewReason> reasons,
    required List<SequenceIssue> issues,
    required this.referenceDate,
  }) : reasons = List<ReviewReason>.unmodifiable(reasons),
       issues = List<SequenceIssue>.unmodifiable(issues);

  factory SequenceValidationResult.notApplicable() {
    return SequenceValidationResult._(
      status: SequenceValidationStatus.notApplicable,
      reasons: const <ReviewReason>[],
      issues: const <SequenceIssue>[],
      referenceDate: null,
    );
  }

  factory SequenceValidationResult.sufficientlyDocumented({
    required CalendarDate referenceDate,
  }) {
    return SequenceValidationResult._(
      status: SequenceValidationStatus.sufficientlyDocumented,
      reasons: const <ReviewReason>[],
      issues: const <SequenceIssue>[],
      referenceDate: referenceDate,
    );
  }

  factory SequenceValidationResult.requiresProfessionalReview({
    required Iterable<SequenceIssue> issues,
  }) {
    final List<SequenceIssue> issueList = List<SequenceIssue>.of(issues);
    final List<ReviewReason> reasonList =
        issueList.map((SequenceIssue issue) => issue.reason).toSet().toList()
          ..sort(
            (ReviewReason a, ReviewReason b) => a.index.compareTo(b.index),
          );
    return SequenceValidationResult._(
      status: SequenceValidationStatus.requiresProfessionalReview,
      reasons: reasonList,
      issues: issueList,
      referenceDate: null,
    );
  }

  final SequenceValidationStatus status;

  /// Canonical, deduplicated reasons in deterministic declaration order.
  final List<ReviewReason> reasons;

  /// Detailed issues in chain order (direct predecessor first).
  final List<SequenceIssue> issues;

  /// Informational optimal-interval reference date, or `null` when no valid
  /// exact anchor exists or the chain is not sufficiently documented.
  final CalendarDate? referenceDate;

  bool get isNotApplicable => status == SequenceValidationStatus.notApplicable;

  bool get isSufficientlyDocumented =>
      status == SequenceValidationStatus.sufficientlyDocumented;

  bool get requiresProfessionalReview =>
      status == SequenceValidationStatus.requiresProfessionalReview;
}
