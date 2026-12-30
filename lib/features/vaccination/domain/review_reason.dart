/// Canonical professional-review reasons used by vaccination validation.
///
/// These sixteen identifiers are the only approved review reasons. The
/// identifiers are exact camelCase names; no aliases or translated identifiers
/// are permitted. The declaration order is the deterministic ordering used
/// when several reasons apply to one dose.
///
/// Database `calculation_block_reason` values are separate snake_case storage
/// values and are mapped in `vaccination_dose_rule.dart`.
enum ReviewReason {
  /// Child date of birth missing or incoherent (after the injected today).
  dateOfBirthUnavailable,

  /// Dose, permission, dependency or block data missing/incoherent.
  scheduleDataUnavailable,

  /// A record exists with `date_precision = unknown`.
  recordDateUnknown,

  /// A record exists with `date_precision = estimated`.
  recordDateEstimated,

  /// A recorded date falls before the date of birth or after injected today.
  recordDateIncoherent,

  /// A recorded date precedes the source's optimal informational interval.
  recordIntervalBeforeOptimal,

  /// The directly referenced preceding dose has no record.
  previousDoseNotDocumented,

  /// The directly referenced preceding dose exists but its date is unknown.
  previousDoseDateUnknown,

  /// The directly referenced preceding dose exists but its date is estimated.
  previousDoseDateEstimated,

  /// The directly referenced preceding dose date falls outside the child's
  /// coherent range `[date of birth, today]`.
  previousDoseDateIncoherent,

  /// An earlier dose in the chain (not the direct predecessor) is undocumented
  /// or cannot be validated.
  previousDoseSequenceNotDocumented,

  /// The source references a dose ordinal that is absent from the vaccine's
  /// listed doses; the missing dose is never inferred.
  missingDoseSequence,

  /// Rotavirus product-specific age limit is not established in the source.
  productLimitUnverified,

  /// Routine table vs campaign relationship is not established in the source.
  campaignRelationshipUnverified,

  /// Yellow fever coadministration guidance with SRP must not be inferred.
  coadministrationGuidanceUnverified,

  /// The interval-to-dose assignment is an unconfirmed layout interpretation;
  /// no interval is calculated from it.
  intervalAssignmentUnconfirmed,
}
