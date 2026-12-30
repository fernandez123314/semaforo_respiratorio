import 'vaccination_status.dart';

/// The five mutually exclusive progress buckets approved in Stage A2 §6.7.
///
/// The Spanish labels are the approved bucket names. The sub-count
/// "Más adelante con aviso de registro" is a subset of [masAdelante] and is
/// never a sixth bucket.
enum VaccinationProgressBucket {
  registradas('Registradas'),
  masAdelante('Más adelante'),
  edadAlcanzada('Edad alcanzada'),
  intervaloOptimo('Intervalo óptimo'),
  conRevision('Con revisión');

  const VaccinationProgressBucket(this.labelEs);

  final String labelEs;
}

/// Approved label for the warning subset of [VaccinationProgressBucket.masAdelante].
const String vaccinationProgressWarningSubsetLabelEs =
    'Más adelante con aviso de registro';

/// Approved informational disclaimer for the progress summary.
const String vaccinationProgressDisclaimerEs =
    'Este resumen organiza tus registros. No indica que el niño o la niña esté '
    'protegido/a ni que corresponda vacunar hoy. No reemplaza una revisión '
    'profesional.';

/// Immutable count summary over the five approved buckets.
///
/// Every operational row of an in-scope evaluation is counted exactly once,
/// including `display_only` rows after their approved D4 age-gate status.
/// Children aged 60 months or older do not receive a calculated summary;
/// [fromEvaluation] returns `null` for them. No percentages, progress bars or
/// protection indicators are produced.
class VaccinationProgressSummary {
  VaccinationProgressSummary._({
    required this.registradas,
    required this.masAdelante,
    required this.edadAlcanzada,
    required this.intervaloOptimo,
    required this.conRevision,
    required this.masAdelanteConAviso,
    required this.evaluatedEligibleDoses,
  });

  /// Builds the five exclusive bucket counts from [evaluation].
  ///
  /// Returns `null` when the evaluation is outside the 0–59-month child
  /// calendar scope, because no calculated buckets are shown for those
  /// children. Every operational row is placed in exactly one bucket; no row
  /// is excluded for being `display_only` and no row is counted twice.
  static VaccinationProgressSummary? fromEvaluation(
    VaccinationEvaluation evaluation,
  ) {
    if (evaluation.isOutsideChildCalendarScope) {
      return null;
    }

    int registradas = 0;
    int masAdelante = 0;
    int edadAlcanzada = 0;
    int intervaloOptimo = 0;
    int conRevision = 0;
    int masAdelanteConAviso = 0;
    int evaluatedEligibleDoses = 0;

    for (final VaccinationDoseResult result in evaluation.doses) {
      evaluatedEligibleDoses++;
      switch (result.status) {
        case VaccinationStatus.completed:
          registradas++;
        case VaccinationStatus.upcoming:
          masAdelante++;
          if (result.hasRuleWarning) {
            // Subset of `masAdelante`; never added to another bucket.
            masAdelanteConAviso++;
          }
        case VaccinationStatus.ageReached:
          edadAlcanzada++;
        case VaccinationStatus.intervalPending:
        case VaccinationStatus.intervalValidated:
          intervaloOptimo++;
        case VaccinationStatus.completedNeedsReview:
        case VaccinationStatus.requiresProfessionalReview:
        case VaccinationStatus.insufficientInformation:
          conRevision++;
        case null:
          // In-scope operational rows always derive a status. A missing status
          // would silently hide an operational row from the buckets.
          throw StateError(
            'Operational dose ${result.doseId} has no derived status.',
          );
      }
    }

    return VaccinationProgressSummary._(
      registradas: registradas,
      masAdelante: masAdelante,
      edadAlcanzada: edadAlcanzada,
      intervaloOptimo: intervaloOptimo,
      conRevision: conRevision,
      masAdelanteConAviso: masAdelanteConAviso,
      evaluatedEligibleDoses: evaluatedEligibleDoses,
    );
  }

  final int registradas;
  final int masAdelante;
  final int edadAlcanzada;
  final int intervaloOptimo;
  final int conRevision;

  /// Subset of [masAdelante]: rows that are `upcoming` and carry a visible
  /// rule warning. It is never a separate bucket and never increases [total].
  final int masAdelanteConAviso;

  /// Number of operational rows that were mapped into the five buckets.
  final int evaluatedEligibleDoses;

  /// Sum of the five exclusive buckets. Always equals
  /// [evaluatedEligibleDoses].
  int get total =>
      registradas + masAdelante + edadAlcanzada + intervaloOptimo + conRevision;

  /// Count for [bucket], one of the five exclusive buckets.
  int countFor(VaccinationProgressBucket bucket) {
    switch (bucket) {
      case VaccinationProgressBucket.registradas:
        return registradas;
      case VaccinationProgressBucket.masAdelante:
        return masAdelante;
      case VaccinationProgressBucket.edadAlcanzada:
        return edadAlcanzada;
      case VaccinationProgressBucket.intervaloOptimo:
        return intervaloOptimo;
      case VaccinationProgressBucket.conRevision:
        return conRevision;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VaccinationProgressSummary &&
          registradas == other.registradas &&
          masAdelante == other.masAdelante &&
          edadAlcanzada == other.edadAlcanzada &&
          intervaloOptimo == other.intervaloOptimo &&
          conRevision == other.conRevision &&
          masAdelanteConAviso == other.masAdelanteConAviso &&
          evaluatedEligibleDoses == other.evaluatedEligibleDoses;

  @override
  int get hashCode => Object.hash(
    registradas,
    masAdelante,
    edadAlcanzada,
    intervaloOptimo,
    conRevision,
    masAdelanteConAviso,
    evaluatedEligibleDoses,
  );

  @override
  String toString() =>
      'VaccinationProgressSummary(registradas: $registradas, '
      'masAdelante: $masAdelante, edadAlcanzada: $edadAlcanzada, '
      'intervaloOptimo: $intervaloOptimo, conRevision: $conRevision, '
      'masAdelanteConAviso: $masAdelanteConAviso)';
}
