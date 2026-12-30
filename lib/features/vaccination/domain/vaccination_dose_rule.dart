import 'review_reason.dart';

/// How a scheduled dose row may participate in status derivation.
enum DoseCalculationPermission {
  /// Informational age gate only; no predecessor interval is calculated.
  ageOnly,

  /// Informational age gate plus full-chain predecessor interval validation.
  ageAndInterval,

  /// Operational child-calendar row whose restriction never establishes
  /// clinical eligibility or authorizes a clinical decision. When the child is
  /// within the applicable calendar scope, the row still receives its D4
  /// age-gate status and contributes exactly once to the five progress buckets.
  displayOnly;

  /// Maps the stored `calculation_permission` value, or returns `null` when
  /// the stored value is missing or unrecognized.
  static DoseCalculationPermission? fromStorage(String? value) {
    switch (value) {
      case 'age_only':
        return DoseCalculationPermission.ageOnly;
      case 'age_and_interval':
        return DoseCalculationPermission.ageAndInterval;
      case 'display_only':
        return DoseCalculationPermission.displayOnly;
      default:
        return null;
    }
  }
}

/// Stored `calculation_block_reason` values and their canonical mapping.
///
/// These are organizational safety restrictions, never clinical claims.
enum DoseBlockReason {
  none,
  missingDoseSequence,
  productLimitUnverified,
  campaignRelationshipUnverified,
  intervalAssignmentUnconfirmed,
  coadministrationGuidanceUnverified;

  /// Maps the stored snake_case value, or returns `null` when missing or
  /// unrecognized.
  static DoseBlockReason? fromStorage(String? value) {
    switch (value) {
      case 'none':
        return DoseBlockReason.none;
      case 'missing_dose_sequence':
        return DoseBlockReason.missingDoseSequence;
      case 'product_limit_unverified':
        return DoseBlockReason.productLimitUnverified;
      case 'campaign_relationship_unverified':
        return DoseBlockReason.campaignRelationshipUnverified;
      case 'interval_assignment_unconfirmed':
        return DoseBlockReason.intervalAssignmentUnconfirmed;
      case 'coadministration_guidance_unverified':
        return DoseBlockReason.coadministrationGuidanceUnverified;
      default:
        return null;
    }
  }

  /// Canonical review reason for a blocking restriction, or `null` for
  /// [none].
  ReviewReason? get reviewReason {
    switch (this) {
      case DoseBlockReason.none:
        return null;
      case DoseBlockReason.missingDoseSequence:
        return ReviewReason.missingDoseSequence;
      case DoseBlockReason.productLimitUnverified:
        return ReviewReason.productLimitUnverified;
      case DoseBlockReason.campaignRelationshipUnverified:
        return ReviewReason.campaignRelationshipUnverified;
      case DoseBlockReason.intervalAssignmentUnconfirmed:
        return ReviewReason.intervalAssignmentUnconfirmed;
      case DoseBlockReason.coadministrationGuidanceUnverified:
        return ReviewReason.coadministrationGuidanceUnverified;
    }
  }
}

/// Read-only input rule for one scheduled dose row.
///
/// Upper-bound source text, upper-bound calculations and upper-bound trigger
/// months are intentionally absent: the status engine cannot read them and
/// never converts source boundary text into a status, warning or deadline.
class VaccinationDoseRule {
  const VaccinationDoseRule({
    required this.id,
    required this.vaccineId,
    required this.displayOrder,
    required this.permission,
    required this.recommendedAgeStartMonths,
    required this.blockReason,
  });

  /// Builds a rule from stored schedule values. Invalid or missing raw values
  /// map to `null` fields so the engine can report `scheduleDataUnavailable`
  /// instead of guessing.
  factory VaccinationDoseRule.fromStorage({
    required String id,
    required String vaccineId,
    required int displayOrder,
    required String? calculationPermission,
    required String? calculationBlockReason,
    required int? recommendedAgeStartMonths,
  }) {
    return VaccinationDoseRule(
      id: id,
      vaccineId: vaccineId,
      displayOrder: displayOrder,
      permission: DoseCalculationPermission.fromStorage(calculationPermission),
      recommendedAgeStartMonths: recommendedAgeStartMonths,
      blockReason: DoseBlockReason.fromStorage(calculationBlockReason),
    );
  }

  final String id;
  final String vaccineId;
  final int displayOrder;

  /// Nullable so an unrecognized stored permission becomes
  /// `scheduleDataUnavailable` rather than a guessed rule.
  final DoseCalculationPermission? permission;

  /// Start of the informational age reference in calendar months.
  final int? recommendedAgeStartMonths;

  /// Nullable so an unrecognized stored block reason becomes
  /// `scheduleDataUnavailable`. Non-display rows must carry [DoseBlockReason.none].
  final DoseBlockReason? blockReason;
}
