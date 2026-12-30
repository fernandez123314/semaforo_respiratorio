import 'calendar_date.dart';
import 'review_reason.dart';
import 'sequence_inputs.dart';
import 'vaccination_dose_rule.dart';

/// Derived informational presentation states for one scheduled dose.
///
/// These states are computed at read time and are never persisted. `due` and
/// `overdue` intentionally do not exist in this model.
enum VaccinationStatus {
  /// Date of birth or schedule data is missing/incoherent.
  insufficientInformation,

  /// The informational age reference has not been reached yet.
  upcoming,

  /// Age-only row whose informational age reference has been reached.
  ageReached,

  /// Age reached, full chain valid, informational interval reference not yet
  /// reached.
  intervalPending,

  /// Age reached, full chain valid, informational interval reference reached.
  intervalValidated,

  /// Age reached and a rule/dependency/display restriction requires review.
  requiresProfessionalReview,

  /// Exact, coherent record; applicable age/interval/sequence rules validated.
  completed,

  /// A record exists but needs review (date precision/coherence, sequence,
  /// early interval, or display-only restriction).
  completedNeedsReview,
}

/// App-scope child calendar constants. These are organizational app scope,
/// not clinical boundaries or automatic review triggers.
const int childCalendarMinimumMonths = 0;
const int childCalendarMaximumMonths = 59;
const int childCalendarScopeThresholdMonths = 60;

/// Approved neutral notice for children aged 60 months or older.
const String childCalendarScopeNoticeEs =
    'Este calendario cubre de 0 a 59 meses. '
    'La información de la fuente sigue disponible.';

/// Immutable derived result for one scheduled dose rule.
///
/// Distinct date concepts are kept separate:
/// * [ageReferenceDate]: child's date of birth plus the rule start age.
/// * [intervalReferenceDate]: informational optimal-interval reference from an
///   exact, coherent direct predecessor (only when the full chain validates).
/// * [recordedDate]: the date carried by the child's existing record, if any.
/// * The injected current date lives on [VaccinationEvaluation.evaluatedOn].
///
/// None of these dates is an appointment, a guaranteed vaccination date, a
/// clinical authorization, an indication to vaccinate, or proof of protection.
class VaccinationDoseResult {
  VaccinationDoseResult({
    required this.doseId,
    required this.vaccineId,
    required this.displayOrder,
    required this.permission,
    required this.status,
    required List<ReviewReason> reasons,
    required this.ageReferenceDate,
    required this.intervalReferenceDate,
    required this.recordedDate,
    required this.recordedDatePrecision,
    required this.hasDocumentedRecord,
  }) : reasons = List<ReviewReason>.unmodifiable(reasons);

  final String doseId;
  final String vaccineId;
  final int displayOrder;
  final DoseCalculationPermission? permission;

  /// `null` only for rows outside the 0–59-month child calendar scope (aged
  /// 60 months or older), where every row is informational without badges.
  /// `display_only` rows inside scope receive their approved D4 age-gate
  /// status while preserving their organizational block reason.
  final VaccinationStatus? status;

  /// Canonical reasons associated with this result, deduplicated and ordered
  /// deterministically. For [VaccinationStatus.upcoming], a non-empty list is
  /// the visible rule warning; the row remains `upcoming`.
  final List<ReviewReason> reasons;

  final CalendarDate? ageReferenceDate;
  final CalendarDate? intervalReferenceDate;
  final CalendarDate? recordedDate;
  final DoseDatePrecision? recordedDatePrecision;
  final bool hasDocumentedRecord;

  /// Whether this row is `upcoming` and carries a visible rule warning
  /// ("Más adelante con aviso de registro", a subset of `upcoming`).
  bool get hasRuleWarning =>
      status == VaccinationStatus.upcoming && reasons.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VaccinationDoseResult &&
          doseId == other.doseId &&
          vaccineId == other.vaccineId &&
          displayOrder == other.displayOrder &&
          permission == other.permission &&
          status == other.status &&
          _listEquals<ReviewReason>(reasons, other.reasons) &&
          ageReferenceDate == other.ageReferenceDate &&
          intervalReferenceDate == other.intervalReferenceDate &&
          recordedDate == other.recordedDate &&
          recordedDatePrecision == other.recordedDatePrecision &&
          hasDocumentedRecord == other.hasDocumentedRecord;

  @override
  int get hashCode => Object.hash(
    doseId,
    vaccineId,
    displayOrder,
    permission,
    status,
    Object.hashAll(reasons),
    ageReferenceDate,
    intervalReferenceDate,
    recordedDate,
    recordedDatePrecision,
    hasDocumentedRecord,
  );

  @override
  String toString() =>
      'VaccinationDoseResult(doseId: $doseId, status: ${status?.name}, '
      'reasons: ${reasons.map((ReviewReason r) => r.name).toList()})';
}

/// Immutable output of one deterministic status evaluation.
class VaccinationEvaluation {
  VaccinationEvaluation({
    required this.evaluatedOn,
    required this.dateOfBirth,
    required this.isOutsideChildCalendarScope,
    required this.scopeNoticeEs,
    required List<VaccinationDoseResult> doses,
  }) : doses = List<VaccinationDoseResult>.unmodifiable(doses);

  /// The injected reference date used for this evaluation.
  final CalendarDate evaluatedOn;

  /// The child's date of birth supplied to the evaluation, if any.
  final CalendarDate? dateOfBirth;

  /// True when date of birth is valid and the child is aged 60 months or
  /// older at [evaluatedOn]. App scope only; not a clinical boundary.
  final bool isOutsideChildCalendarScope;

  /// Approved neutral notice when [isOutsideChildCalendarScope] is true;
  /// otherwise `null`.
  final String? scopeNoticeEs;

  /// One result per supplied rule, ordered by `displayOrder` then dose id.
  final List<VaccinationDoseResult> doses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VaccinationEvaluation &&
          evaluatedOn == other.evaluatedOn &&
          dateOfBirth == other.dateOfBirth &&
          isOutsideChildCalendarScope == other.isOutsideChildCalendarScope &&
          scopeNoticeEs == other.scopeNoticeEs &&
          _listEquals<VaccinationDoseResult>(doses, other.doses);

  @override
  int get hashCode => Object.hash(
    evaluatedOn,
    dateOfBirth,
    isOutsideChildCalendarScope,
    scopeNoticeEs,
    Object.hashAll(doses),
  );
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (int index = 0; index < a.length; index++) {
    if (a[index] != b[index]) {
      return false;
    }
  }
  return true;
}
