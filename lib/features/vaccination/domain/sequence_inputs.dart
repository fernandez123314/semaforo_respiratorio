import 'calendar_date.dart';
import 'review_reason.dart';

/// Precision of a recorded vaccination date, matching the v3 storage values.
enum DoseDatePrecision {
  /// A calendar day the caregiver or card states as exact.
  exact,

  /// An approximate date; never usable as a temporal anchor.
  estimated,

  /// The dose is documented but no date is known; never a temporal anchor.
  unknown,
}

/// Immutable documentation of one administered-dose record.
///
/// [administeredOn] must be present for [DoseDatePrecision.exact] and
/// [DoseDatePrecision.estimated], and must be `null` for
/// [DoseDatePrecision.unknown], mirroring the database CHECK constraints.
class DocumentedDose {
  DocumentedDose({
    required this.scheduledDoseId,
    required this.datePrecision,
    this.administeredOn,
  }) {
    if (scheduledDoseId.isEmpty) {
      throw ArgumentError.value(
        scheduledDoseId,
        'scheduledDoseId',
        'must not be empty',
      );
    }
    switch (datePrecision) {
      case DoseDatePrecision.exact:
      case DoseDatePrecision.estimated:
        if (administeredOn == null) {
          throw ArgumentError.value(
            administeredOn,
            'administeredOn',
            'must be provided for ${datePrecision.name} dates',
          );
        }
      case DoseDatePrecision.unknown:
        if (administeredOn != null) {
          throw ArgumentError.value(
            administeredOn,
            'administeredOn',
            'must be null for unknown dates',
          );
        }
    }
  }

  final String scheduledDoseId;
  final DoseDatePrecision datePrecision;
  final CalendarDate? administeredOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentedDose &&
          scheduledDoseId == other.scheduledDoseId &&
          datePrecision == other.datePrecision &&
          administeredOn == other.administeredOn;

  @override
  int get hashCode =>
      Object.hash(scheduledDoseId, datePrecision, administeredOn);
}

/// One seeded dependency edge: [doseId] depends on [dependsOnDoseId], with the
/// source's optimal interval expressed in calendar months.
class SequenceDependency {
  const SequenceDependency({
    required this.doseId,
    required this.dependsOnDoseId,
    required this.intervalMonths,
  });

  final String doseId;
  final String dependsOnDoseId;

  /// Optimal interval from the source row; never a verified minimum, grace
  /// period or clinical deadline.
  final int intervalMonths;
}

/// Immutable dependency configuration used by [SequenceValidator].
///
/// The validator performs no database access; callers supply the six seeded
/// dependency edges plus, for doses whose source sequence cannot be evaluated,
/// the canonical review reason. Doses without an edge or review reason are
/// treated as having no configured sequence requirement.
class SequenceRuleSet {
  SequenceRuleSet({
    required Iterable<SequenceDependency> dependencies,
    Map<String, ReviewReason> sequenceReviewReasons =
        const <String, ReviewReason>{},
  }) : _dependencies = _indexDependencies(dependencies),
       _sequenceReviewReasons = Map<String, ReviewReason>.unmodifiable(
         sequenceReviewReasons,
       ) {
    for (final MapEntry<String, ReviewReason> entry
        in _sequenceReviewReasons.entries) {
      if (entry.key.isEmpty) {
        throw ArgumentError.value(
          entry.key,
          'sequenceReviewReasons',
          'dose id must not be empty',
        );
      }
      if (entry.value != ReviewReason.missingDoseSequence &&
          entry.value != ReviewReason.intervalAssignmentUnconfirmed) {
        throw ArgumentError.value(
          entry.value,
          'sequenceReviewReasons',
          'only sequence-level review reasons can be configured',
        );
      }
      if (_dependencies.containsKey(entry.key)) {
        throw ArgumentError.value(
          entry.key,
          'sequenceReviewReasons',
          'a dose with a dependency edge must be validated through its chain',
        );
      }
    }
    _ensureAcyclic();
  }

  final Map<String, SequenceDependency> _dependencies;
  final Map<String, ReviewReason> _sequenceReviewReasons;

  /// The configured dependency for [doseId], or `null` when none exists.
  SequenceDependency? dependencyFor(String doseId) => _dependencies[doseId];

  /// The review reason configured for an unlinked dose sequence, if any.
  ReviewReason? sequenceReviewReasonFor(String doseId) =>
      _sequenceReviewReasons[doseId];

  /// All configured edges in insertion order.
  Iterable<SequenceDependency> get dependencies => _dependencies.values;

  /// All configured sequence review reasons by dose id.
  Map<String, ReviewReason> get sequenceReviewReasons => _sequenceReviewReasons;

  static Map<String, SequenceDependency> _indexDependencies(
    Iterable<SequenceDependency> dependencies,
  ) {
    final Map<String, SequenceDependency> indexed =
        <String, SequenceDependency>{};
    for (final SequenceDependency dependency in dependencies) {
      if (dependency.doseId.isEmpty || dependency.dependsOnDoseId.isEmpty) {
        throw ArgumentError('Dependency dose ids must not be empty.');
      }
      if (dependency.doseId == dependency.dependsOnDoseId) {
        throw ArgumentError.value(
          dependency.doseId,
          'dependencies',
          'a dose cannot depend on itself',
        );
      }
      if (dependency.intervalMonths <= 0) {
        throw ArgumentError.value(
          dependency.intervalMonths,
          'intervalMonths',
          'must be greater than zero',
        );
      }
      if (indexed.containsKey(dependency.doseId)) {
        throw ArgumentError.value(
          dependency.doseId,
          'dependencies',
          'duplicate dependency for dose',
        );
      }
      indexed[dependency.doseId] = dependency;
    }
    return Map<String, SequenceDependency>.unmodifiable(indexed);
  }

  void _ensureAcyclic() {
    for (final String doseId in _dependencies.keys) {
      final Set<String> visited = <String>{doseId};
      SequenceDependency? dependency = _dependencies[doseId];
      while (dependency != null) {
        final String predecessor = dependency.dependsOnDoseId;
        if (!visited.add(predecessor)) {
          throw ArgumentError.value(
            doseId,
            'dependencies',
            'dependency cycle detected at $predecessor',
          );
        }
        dependency = _dependencies[predecessor];
      }
    }
  }
}
