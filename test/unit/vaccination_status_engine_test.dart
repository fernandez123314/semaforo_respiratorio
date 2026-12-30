import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/schedule/bo_pai_2022_table3.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/schedule/vaccination_schedule_seeder.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/schedule/vaccination_seed_models.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/review_reason.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/sequence_inputs.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_dose_rule.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_progress.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_status.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_status_engine.dart';

import '../helpers/pump_app.dart';

final DateTime _seedNow = DateTime.utc(2026, 12, 15, 12);

final VaccinationStatusEngine _engine = VaccinationStatusEngine(
  _seedSequenceRules(),
);

DocumentedDose _exact(String doseId, int year, int month, int day) {
  return DocumentedDose(
    scheduledDoseId: doseId,
    datePrecision: DoseDatePrecision.exact,
    administeredOn: CalendarDate(year, month, day),
  );
}

DocumentedDose _estimated(String doseId, int year, int month, int day) {
  return DocumentedDose(
    scheduledDoseId: doseId,
    datePrecision: DoseDatePrecision.estimated,
    administeredOn: CalendarDate(year, month, day),
  );
}

DocumentedDose _unknown(String doseId) {
  return DocumentedDose(
    scheduledDoseId: doseId,
    datePrecision: DoseDatePrecision.unknown,
  );
}

const List<String> _domainFiles = <String>[
  'calendar_date.dart',
  'review_reason.dart',
  'sequence_inputs.dart',
  'sequence_validation_result.dart',
  'sequence_validator.dart',
  'vaccination_dose_rule.dart',
  'vaccination_progress.dart',
  'vaccination_status.dart',
  'vaccination_status_engine.dart',
];

const Map<String, int> _displayOnlyStartMonths = <String, int>{
  'sd-ipv-primera': 2,
  'sd-ipv-tercera': 6,
  'sd-opv-segunda': 4,
  'sd-opv-cuarta': 18,
  'sd-opv-quinta': 48,
  'sd-rota-primera': 2,
  'sd-rota-segunda': 4,
  'sd-flu-ped-primera': 6,
  'sd-flu-ped-segunda': 7,
  'sd-flu-ped-unica': 12,
  'sd-srp-segunda': 18,
  'sd-yf-unica': 12,
};

const Map<String, ReviewReason> _displayOnlyReasons = <String, ReviewReason>{
  'sd-ipv-primera': ReviewReason.missingDoseSequence,
  'sd-ipv-tercera': ReviewReason.missingDoseSequence,
  'sd-opv-segunda': ReviewReason.missingDoseSequence,
  'sd-opv-cuarta': ReviewReason.missingDoseSequence,
  'sd-opv-quinta': ReviewReason.missingDoseSequence,
  'sd-rota-primera': ReviewReason.productLimitUnverified,
  'sd-rota-segunda': ReviewReason.productLimitUnverified,
  'sd-flu-ped-primera': ReviewReason.campaignRelationshipUnverified,
  'sd-flu-ped-segunda': ReviewReason.campaignRelationshipUnverified,
  'sd-flu-ped-unica': ReviewReason.campaignRelationshipUnverified,
  'sd-srp-segunda': ReviewReason.intervalAssignmentUnconfirmed,
  'sd-yf-unica': ReviewReason.coadministrationGuidanceUnverified,
};

List<VaccinationDoseRule> _seedDoseRules() {
  return boPai2022ScheduledDoses
      .map(
        (ScheduledDoseSeed dose) => VaccinationDoseRule.fromStorage(
          id: dose.id,
          vaccineId: dose.vaccineId,
          displayOrder: dose.displayOrder,
          calculationPermission: dose.calculationPermission,
          calculationBlockReason: dose.calculationBlockReason,
          recommendedAgeStartMonths: dose.recommendedAgeStartMonths,
        ),
      )
      .toList();
}

SequenceRuleSet _seedSequenceRules() {
  final Map<String, ReviewReason> reviewReasons = <String, ReviewReason>{};
  for (final ScheduledDoseSeed dose in boPai2022ScheduledDoses) {
    switch (dose.calculationBlockReason) {
      case 'missing_dose_sequence':
        reviewReasons[dose.id] = ReviewReason.missingDoseSequence;
      case 'interval_assignment_unconfirmed':
        reviewReasons[dose.id] = ReviewReason.intervalAssignmentUnconfirmed;
      case 'none':
      case 'product_limit_unverified':
      case 'campaign_relationship_unverified':
      case 'coadministration_guidance_unverified':
        break;
    }
  }
  return SequenceRuleSet(
    dependencies: boPai2022DoseDependencies.map(
      (DoseDependencySeed dependency) => SequenceDependency(
        doseId: dependency.doseId,
        dependsOnDoseId: dependency.dependsOnDoseId,
        intervalMonths: dependency.intervalMonths,
      ),
    ),
    sequenceReviewReasons: reviewReasons,
  );
}

VaccinationDoseRule _customAgeOnlyRule({
  String id = 'sd-test-age-only',
  int displayOrder = 1,
  int? startMonths = 1,
}) {
  return VaccinationDoseRule(
    id: id,
    vaccineId: 'test',
    displayOrder: displayOrder,
    permission: DoseCalculationPermission.ageOnly,
    recommendedAgeStartMonths: startMonths,
    blockReason: DoseBlockReason.none,
  );
}

VaccinationEvaluation _evaluateSeed({
  required CalendarDate? dateOfBirth,
  required CalendarDate today,
  List<DocumentedDose> records = const <DocumentedDose>[],
  List<VaccinationDoseRule>? rules,
}) {
  return _engine.evaluate(
    today: today,
    dateOfBirth: dateOfBirth,
    doseRules: rules ?? _seedDoseRules(),
    records: records,
  );
}

VaccinationDoseResult _resultFor(
  VaccinationEvaluation evaluation,
  String doseId,
) {
  return evaluation.doses.singleWhere(
    (VaccinationDoseResult result) => result.doseId == doseId,
  );
}

String _domainSource(String fileName) {
  return File('lib/features/vaccination/domain/$fileName').readAsStringSync();
}

List<String> _importLines(String source) {
  return source
      .split('\n')
      .where((String line) => line.trimLeft().startsWith('import '))
      .toList();
}

String _codeWithoutComments(String source) {
  return source
      .split('\n')
      .map((String line) {
        final int commentStart = line.indexOf('//');
        return commentStart == -1 ? line : line.substring(0, commentStart);
      })
      .join('\n');
}

Future<int> _count(AppDatabase db, String table) async {
  final List<Map<String, Object?>> rows = await db.database.rawQuery(
    'SELECT COUNT(*) AS c FROM $table',
  );
  return rows.single['c']! as int;
}

Future<int> _totalChanges(AppDatabase db) async {
  final List<Map<String, Object?>> rows = await db.database.rawQuery(
    'SELECT total_changes() AS c',
  );
  return rows.single['c']! as int;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('1. date of birth reaches a scheduled age reference exactly', () {
    // Pentavalente Primera age reference = DOB + 2 months.
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 3, 15),
    );
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.status, VaccinationStatus.ageReached);
    expect(penta1.reasons, isEmpty);
    expect(penta1.ageReferenceDate, CalendarDate(2026, 3, 15));
    expect(penta1.intervalReferenceDate, isNull);

    // BCG age reference = DOB itself (newborn).
    final VaccinationEvaluation newborn = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 1, 15),
    );
    expect(
      _resultFor(newborn, 'sd-bcg-unica').status,
      VaccinationStatus.ageReached,
    );
  });

  test('2. date before a scheduled age reference stays upcoming', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 3, 14),
    );
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.status, VaccinationStatus.upcoming);
    expect(penta1.reasons, isEmpty);
    expect(penta1.hasRuleWarning, isFalse);
    expect(penta1.ageReferenceDate, CalendarDate(2026, 3, 15));
  });

  test('3. month-end calculations clamp through CalendarDate', () {
    final VaccinationDoseRule rule = _customAgeOnlyRule(startMonths: 1);
    // 2023-01-31 + 1 month = 2023-02-28 (non-leap February).
    final VaccinationEvaluation before = _engine.evaluate(
      today: CalendarDate(2023, 2, 27),
      dateOfBirth: CalendarDate(2023, 1, 31),
      doseRules: <VaccinationDoseRule>[rule],
      records: const <DocumentedDose>[],
    );
    expect(before.doses.single.status, VaccinationStatus.upcoming);
    expect(before.doses.single.ageReferenceDate, CalendarDate(2023, 2, 28));

    final VaccinationEvaluation at = _engine.evaluate(
      today: CalendarDate(2023, 2, 28),
      dateOfBirth: CalendarDate(2023, 1, 31),
      doseRules: <VaccinationDoseRule>[rule],
      records: const <DocumentedDose>[],
    );
    expect(at.doses.single.status, VaccinationStatus.ageReached);

    // 2024-01-31 + 1 month = 2024-02-29 (leap February).
    final VaccinationEvaluation leapBefore = _engine.evaluate(
      today: CalendarDate(2024, 2, 28),
      dateOfBirth: CalendarDate(2024, 1, 31),
      doseRules: <VaccinationDoseRule>[rule],
      records: const <DocumentedDose>[],
    );
    expect(leapBefore.doses.single.ageReferenceDate, CalendarDate(2024, 2, 29));
    expect(leapBefore.doses.single.status, VaccinationStatus.upcoming);

    final VaccinationEvaluation leapAt = _engine.evaluate(
      today: CalendarDate(2024, 2, 29),
      dateOfBirth: CalendarDate(2024, 1, 31),
      doseRules: <VaccinationDoseRule>[rule],
      records: const <DocumentedDose>[],
    );
    expect(leapAt.doses.single.status, VaccinationStatus.ageReached);
  });

  test('4. leap-year date of birth clamps at month-end', () {
    // SRP Primera age reference = DOB + 12 months.
    // 2024-02-29 + 12 months = 2025-02-28.
    final VaccinationEvaluation before = _evaluateSeed(
      dateOfBirth: CalendarDate(2024, 2, 29),
      today: CalendarDate(2025, 2, 27),
    );
    final VaccinationDoseResult srpBefore = _resultFor(
      before,
      'sd-srp-primera',
    );
    expect(srpBefore.ageReferenceDate, CalendarDate(2025, 2, 28));
    expect(srpBefore.status, VaccinationStatus.upcoming);

    final VaccinationEvaluation at = _evaluateSeed(
      dateOfBirth: CalendarDate(2024, 2, 29),
      today: CalendarDate(2025, 2, 28),
    );
    final VaccinationDoseResult srpAt = _resultFor(at, 'sd-srp-primera');
    expect(srpAt.ageReferenceDate, CalendarDate(2025, 2, 28));
    expect(srpAt.status, VaccinationStatus.ageReached);
  });

  test('5. injected today changes the derived informational state', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);

    // Penta 1: upcoming the day before, ageReached on the reference date.
    expect(
      _resultFor(
        _evaluateSeed(dateOfBirth: dob, today: CalendarDate(2026, 3, 14)),
        'sd-penta-primera',
      ).status,
      VaccinationStatus.upcoming,
    );
    expect(
      _resultFor(
        _evaluateSeed(dateOfBirth: dob, today: CalendarDate(2026, 3, 15)),
        'sd-penta-primera',
      ).status,
      VaccinationStatus.ageReached,
    );

    // Penta 2 with Penta 1 exact at DOB: age gate controls before 4 months.
    final List<DocumentedDose> penta2Records = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 1, 15),
    ];
    final VaccinationDoseResult penta2Before = _resultFor(
      _evaluateSeed(
        dateOfBirth: dob,
        today: CalendarDate(2026, 5, 14),
        records: penta2Records,
      ),
      'sd-penta-segunda',
    );
    expect(penta2Before.status, VaccinationStatus.upcoming);
    expect(penta2Before.ageReferenceDate, CalendarDate(2026, 5, 15));

    final VaccinationDoseResult penta2At = _resultFor(
      _evaluateSeed(
        dateOfBirth: dob,
        today: CalendarDate(2026, 5, 15),
        records: penta2Records,
      ),
      'sd-penta-segunda',
    );
    expect(penta2At.status, VaccinationStatus.intervalValidated);
    expect(penta2At.intervalReferenceDate, CalendarDate(2026, 3, 15));

    // Penta 3: intervalPending before the optimal reference, then validated.
    final List<DocumentedDose> penta3Records = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 1, 15),
      _exact('sd-penta-segunda', 2026, 6, 15),
    ];
    final VaccinationDoseResult penta3Pending = _resultFor(
      _evaluateSeed(
        dateOfBirth: dob,
        today: CalendarDate(2026, 7, 15),
        records: penta3Records,
      ),
      'sd-penta-tercera',
    );
    expect(penta3Pending.status, VaccinationStatus.intervalPending);
    expect(penta3Pending.intervalReferenceDate, CalendarDate(2026, 8, 15));

    final VaccinationDoseResult penta3Validated = _resultFor(
      _evaluateSeed(
        dateOfBirth: dob,
        today: CalendarDate(2026, 8, 15),
        records: penta3Records,
      ),
      'sd-penta-tercera',
    );
    expect(penta3Validated.status, VaccinationStatus.intervalValidated);
    expect(penta3Validated.intervalReferenceDate, CalendarDate(2026, 8, 15));
  });

  test('6. engine has no dependency on the system clock', () {
    final VaccinationDoseRule rule = _customAgeOnlyRule();
    final VaccinationEvaluation past = _engine.evaluate(
      today: CalendarDate(1990, 2, 15),
      dateOfBirth: CalendarDate(1990, 1, 15),
      doseRules: <VaccinationDoseRule>[rule],
      records: const <DocumentedDose>[],
    );
    expect(past.doses.single.status, VaccinationStatus.ageReached);
    expect(past.doses.single.ageReferenceDate, CalendarDate(1990, 2, 15));

    final VaccinationEvaluation future = _engine.evaluate(
      today: CalendarDate(2099, 3, 15),
      dateOfBirth: CalendarDate(2099, 1, 15),
      doseRules: _seedDoseRules(),
      records: const <DocumentedDose>[],
    );
    expect(
      _resultFor(future, 'sd-penta-primera').status,
      VaccinationStatus.ageReached,
    );

    for (final String file in _domainFiles) {
      final String source = _domainSource(file);
      expect(source.contains('Stopwatch'), isFalse, reason: file);
      expect(
        _codeWithoutComments(source).contains('DateTime.now'),
        isFalse,
        reason: file,
      );
      if (file != 'calendar_date.dart') {
        expect(source.contains('DateTime'), isFalse, reason: file);
      }
    }
  });

  test('7. fully documented Pentavalente chain validates and completes', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final List<DocumentedDose> fullChain = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 3, 15),
      _exact('sd-penta-segunda', 2026, 5, 15),
      _exact('sd-penta-tercera', 2026, 7, 15),
      _exact('sd-penta-cuarta', 2027, 7, 15),
      _exact('sd-penta-quinta', 2030, 1, 15),
    ];
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2030, 3, 15),
      records: fullChain,
    );
    for (int dose = 1; dose <= 5; dose++) {
      final String id = switch (dose) {
        1 => 'sd-penta-primera',
        2 => 'sd-penta-segunda',
        3 => 'sd-penta-tercera',
        4 => 'sd-penta-cuarta',
        _ => 'sd-penta-quinta',
      };
      final VaccinationDoseResult result = _resultFor(evaluation, id);
      expect(result.status, VaccinationStatus.completed, reason: id);
      expect(result.reasons, isEmpty, reason: id);
      expect(result.hasDocumentedRecord, isTrue, reason: id);
    }

    // The fifth dose's informational reference comes from the fourth date.
    final VaccinationEvaluation fifthNoRecord = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2030, 3, 15),
      records: fullChain.sublist(0, 4),
    );
    final VaccinationDoseResult penta5 = _resultFor(
      fifthNoRecord,
      'sd-penta-quinta',
    );
    expect(penta5.status, VaccinationStatus.intervalValidated);
    expect(penta5.intervalReferenceDate, CalendarDate(2030, 1, 15));
    expect(penta5.ageReferenceDate, CalendarDate(2030, 1, 15));
  });

  test('8. fully documented Neumocócica chain validates and completes', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final List<DocumentedDose> chain = <DocumentedDose>[
      _exact('sd-pneumo-primera', 2026, 3, 20),
      _exact('sd-pneumo-segunda', 2026, 5, 20),
      _exact('sd-pneumo-tercera', 2026, 7, 20),
    ];
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 9, 20),
      records: chain,
    );
    for (final String id in <String>[
      'sd-pneumo-primera',
      'sd-pneumo-segunda',
      'sd-pneumo-tercera',
    ]) {
      expect(
        _resultFor(evaluation, id).status,
        VaccinationStatus.completed,
        reason: id,
      );
    }

    final VaccinationEvaluation thirdNoRecord = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 9, 20),
      records: chain.sublist(0, 2),
    );
    final VaccinationDoseResult neumo3 = _resultFor(
      thirdNoRecord,
      'sd-pneumo-tercera',
    );
    expect(neumo3.status, VaccinationStatus.intervalValidated);
    expect(neumo3.intervalReferenceDate, CalendarDate(2026, 7, 20));
  });

  test('9. missing first predecessor blocks dependent dose', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation beforeAge = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 14),
    );
    final VaccinationDoseResult upcoming = _resultFor(
      beforeAge,
      'sd-penta-segunda',
    );
    expect(upcoming.status, VaccinationStatus.upcoming);
    expect(upcoming.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(upcoming.hasRuleWarning, isTrue);
    expect(upcoming.intervalReferenceDate, isNull);

    final VaccinationEvaluation ageReached = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
    );
    final VaccinationDoseResult review = _resultFor(
      ageReached,
      'sd-penta-segunda',
    );
    expect(review.status, VaccinationStatus.requiresProfessionalReview);
    expect(review.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(review.ageReferenceDate, CalendarDate(2026, 5, 15));
    expect(review.intervalReferenceDate, isNull);
  });

  test('10. missing intermediate predecessor reports chain defect', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2027, 7, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-primera', 2026, 3, 15),
        // Penta 2 is missing.
        _exact('sd-penta-tercera', 2026, 7, 15),
      ],
    );
    final VaccinationDoseResult penta4 = _resultFor(
      evaluation,
      'sd-penta-cuarta',
    );
    expect(penta4.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta4.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta4.intervalReferenceDate, isNull);
    expect(penta4.ageReferenceDate, CalendarDate(2027, 7, 15));
  });

  test('11. unknown predecessor date is never an anchor', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation direct = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_unknown('sd-penta-primera')],
    );
    final VaccinationDoseResult penta2 = _resultFor(direct, 'sd-penta-segunda');
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
    ]);
    expect(penta2.intervalReferenceDate, isNull);

    final VaccinationEvaluation deep = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[
        _unknown('sd-penta-primera'),
        _exact('sd-penta-segunda', 2026, 5, 15),
      ],
    );
    final VaccinationDoseResult penta3 = _resultFor(deep, 'sd-penta-tercera');
    expect(penta3.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta3.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta3.intervalReferenceDate, isNull);
  });

  test('12. estimated predecessor date is never an anchor', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation direct = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_estimated('sd-penta-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult penta2 = _resultFor(direct, 'sd-penta-segunda');
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateEstimated,
    ]);
    expect(penta2.intervalReferenceDate, isNull);

    final VaccinationEvaluation deep = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[
        _estimated('sd-penta-primera', 2026, 3, 15),
        _exact('sd-penta-segunda', 2026, 5, 15),
      ],
    );
    final VaccinationDoseResult penta3 = _resultFor(deep, 'sd-penta-tercera');
    expect(penta3.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta3.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta3.intervalReferenceDate, isNull);
  });

  test('13. incoherent predecessor date is never an anchor', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation beforeBirth = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 1, 14)],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      beforeBirth,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateIncoherent,
    ]);
    expect(penta2.intervalReferenceDate, isNull);

    final VaccinationEvaluation afterToday = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 5, 16)],
    );
    expect(_resultFor(afterToday, 'sd-penta-segunda').reasons, <ReviewReason>[
      ReviewReason.previousDoseDateIncoherent,
    ]);

    final VaccinationEvaluation deep = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-primera', 2026, 1, 14),
        _exact('sd-penta-segunda', 2026, 5, 15),
      ],
    );
    final VaccinationDoseResult penta3 = _resultFor(deep, 'sd-penta-tercera');
    expect(penta3.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta3.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta3.intervalReferenceDate, isNull);
  });

  test('14. no cross-vaccine dependency is inferred', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation neumoWithPentaRecord = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult neumo2 = _resultFor(
      neumoWithPentaRecord,
      'sd-pneumo-segunda',
    );
    expect(neumo2.status, VaccinationStatus.requiresProfessionalReview);
    expect(neumo2.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(neumo2.intervalReferenceDate, isNull);

    final VaccinationEvaluation pentaWithNeumoRecord = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 5, 15),
      records: <DocumentedDose>[_exact('sd-pneumo-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      pentaWithNeumoRecord,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(penta2.intervalReferenceDate, isNull);
  });

  test('15. IPV and OPV remain separate and independent', () {
    const List<String> ipvOpvDoses = <String>[
      'sd-ipv-primera',
      'sd-ipv-tercera',
      'sd-opv-segunda',
      'sd-opv-cuarta',
      'sd-opv-quinta',
    ];
    final SequenceRuleSet rules = _seedSequenceRules();
    for (final SequenceDependency dependency in rules.dependencies) {
      expect(
        dependency.doseId.startsWith('sd-ipv-') ||
            dependency.doseId.startsWith('sd-opv-') ||
            dependency.dependsOnDoseId.startsWith('sd-ipv-') ||
            dependency.dependsOnDoseId.startsWith('sd-opv-'),
        isFalse,
      );
    }

    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[_exact('sd-ipv-primera', 2026, 3, 15)],
    );
    const Map<String, VaccinationStatus> expectedStatuses =
        <String, VaccinationStatus>{
          'sd-ipv-primera': VaccinationStatus.completedNeedsReview,
          'sd-ipv-tercera': VaccinationStatus.requiresProfessionalReview,
          'sd-opv-segunda': VaccinationStatus.requiresProfessionalReview,
          'sd-opv-cuarta': VaccinationStatus.upcoming,
          'sd-opv-quinta': VaccinationStatus.upcoming,
        };
    for (final String doseId in ipvOpvDoses) {
      final VaccinationDoseResult result = _resultFor(evaluation, doseId);
      expect(result.permission, DoseCalculationPermission.displayOnly);
      expect(result.status, expectedStatuses[doseId], reason: doseId);
      expect(result.reasons, <ReviewReason>[
        ReviewReason.missingDoseSequence,
      ], reason: doseId);
      expect(
        result.ageReferenceDate,
        dob.addMonths(_displayOnlyStartMonths[doseId]!),
        reason: doseId,
      );
      expect(result.intervalReferenceDate, isNull, reason: doseId);
      expect(
        result.hasRuleWarning,
        expectedStatuses[doseId] == VaccinationStatus.upcoming,
        reason: doseId,
      );
    }
    final VaccinationDoseResult ipv1 = _resultFor(evaluation, 'sd-ipv-primera');
    expect(ipv1.hasDocumentedRecord, isTrue);
    expect(ipv1.recordedDate, CalendarDate(2026, 3, 15));
    expect(
      _resultFor(evaluation, 'sd-opv-segunda').hasDocumentedRecord,
      isFalse,
    );
  });

  test('16. SRP second dose stays display-only and unconfirmed', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2030, 3, 15),
      records: <DocumentedDose>[_exact('sd-srp-primera', 2027, 1, 15)],
    );
    final VaccinationDoseResult srp2 = _resultFor(evaluation, 'sd-srp-segunda');
    expect(srp2.permission, DoseCalculationPermission.displayOnly);
    expect(srp2.status, VaccinationStatus.requiresProfessionalReview);
    expect(srp2.reasons, <ReviewReason>[
      ReviewReason.intervalAssignmentUnconfirmed,
    ]);
    expect(srp2.ageReferenceDate, CalendarDate(2027, 7, 15));
    expect(srp2.intervalReferenceDate, isNull);
    expect(srp2.hasRuleWarning, isFalse);
  });

  test('17. normal documented record is completed', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.status, VaccinationStatus.completed);
    expect(penta1.reasons, isEmpty);
    expect(penta1.hasDocumentedRecord, isTrue);
    expect(penta1.recordedDate, CalendarDate(2026, 3, 15));
    expect(penta1.recordedDatePrecision, DoseDatePrecision.exact);

    // Dependent dose with exact coherent record at/after optimal interval.
    final VaccinationEvaluation penta2Evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-primera', 2026, 3, 15),
        _exact('sd-penta-segunda', 2026, 5, 15),
      ],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      penta2Evaluation,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.completed);
    expect(penta2.reasons, isEmpty);
    expect(penta2.recordedDate, CalendarDate(2026, 5, 15));
  });

  test('18. early record becomes completedNeedsReview before optimal', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-primera', 2026, 3, 15),
        // 2026-05-15 is the optimal informational reference.
        _exact('sd-penta-segunda', 2026, 4, 1),
      ],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      evaluation,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.completedNeedsReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.recordIntervalBeforeOptimal,
    ]);
    expect(penta2.recordedDate, CalendarDate(2026, 4, 1));
    expect(penta2.intervalReferenceDate, CalendarDate(2026, 5, 15));
  });

  test('19. early record is preserved and never automatically repeated', () {
    final DocumentedDose earlyPenta2 = _exact('sd-penta-segunda', 2026, 4, 1);
    final List<DocumentedDose> records = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 3, 15),
      earlyPenta2,
    ];
    final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);

    final VaccinationEvaluation first = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: records,
    );
    final VaccinationEvaluation second = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: records,
    );

    expect(first, second);
    expect(records, snapshot);
    expect(identical(records[1], earlyPenta2), isTrue);
    final VaccinationDoseResult penta2 = _resultFor(first, 'sd-penta-segunda');
    expect(penta2.status, VaccinationStatus.completedNeedsReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.recordIntervalBeforeOptimal,
    ]);
    expect(penta2.hasDocumentedRecord, isTrue);
    expect(penta2.recordedDate, CalendarDate(2026, 4, 1));
    // No automatic repetition/restart statuses exist.
    expect(
      VaccinationStatus.values.map((VaccinationStatus s) => s.name).toList(),
      <String>[
        'insufficientInformation',
        'upcoming',
        'ageReached',
        'intervalPending',
        'intervalValidated',
        'requiresProfessionalReview',
        'completed',
        'completedNeedsReview',
      ],
    );
  });

  test('20. unknown record date is distinguishable and requires review', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_unknown('sd-penta-primera')],
    );
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.status, VaccinationStatus.completedNeedsReview);
    expect(penta1.reasons, <ReviewReason>[ReviewReason.recordDateUnknown]);
    expect(penta1.recordedDate, isNull);
    expect(penta1.recordedDatePrecision, DoseDatePrecision.unknown);
    expect(penta1.hasDocumentedRecord, isTrue);
    // Today's date is never substituted for an unknown vaccination date.
    expect(penta1.recordedDate, isNot(CalendarDate(2026, 6, 15)));
  });

  test('21. estimated record date is distinguishable and requires review', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_estimated('sd-penta-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.status, VaccinationStatus.completedNeedsReview);
    expect(penta1.reasons, <ReviewReason>[ReviewReason.recordDateEstimated]);
    expect(penta1.recordedDate, CalendarDate(2026, 3, 15));
    expect(penta1.recordedDatePrecision, DoseDatePrecision.estimated);
  });

  test('22. incoherent record dates require review', () {
    final VaccinationEvaluation beforeBirth = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 1, 14)],
    );
    final VaccinationDoseResult early = _resultFor(
      beforeBirth,
      'sd-penta-primera',
    );
    expect(early.status, VaccinationStatus.completedNeedsReview);
    expect(early.reasons, <ReviewReason>[ReviewReason.recordDateIncoherent]);
    expect(early.recordedDate, CalendarDate(2026, 1, 14));

    final VaccinationEvaluation afterToday = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 6, 16)],
    );
    final VaccinationDoseResult future = _resultFor(
      afterToday,
      'sd-penta-primera',
    );
    expect(future.status, VaccinationStatus.completedNeedsReview);
    expect(future.reasons, <ReviewReason>[ReviewReason.recordDateIncoherent]);

    // Boundary dates inside [DOB, today] remain coherent.
    final VaccinationEvaluation boundaries = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-primera', 2026, 1, 15),
        _exact('sd-pneumo-primera', 2026, 6, 15),
      ],
    );
    expect(
      _resultFor(boundaries, 'sd-penta-primera').status,
      VaccinationStatus.completed,
    );
    expect(
      _resultFor(boundaries, 'sd-pneumo-primera').status,
      VaccinationStatus.completed,
    );
  });

  test('23. unknown dates never become temporal anchors', () {
    final VaccinationEvaluation farFuture = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2030, 1, 1),
      records: <DocumentedDose>[_unknown('sd-penta-primera')],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      farFuture,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
    ]);
    expect(penta2.intervalReferenceDate, isNull);

    final VaccinationEvaluation recordedDependent = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[
        _unknown('sd-penta-primera'),
        _exact('sd-penta-segunda', 2026, 4, 1),
      ],
    );
    final VaccinationDoseResult dependent = _resultFor(
      recordedDependent,
      'sd-penta-segunda',
    );
    expect(dependent.status, VaccinationStatus.completedNeedsReview);
    expect(dependent.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
    ]);
    expect(dependent.intervalReferenceDate, isNull);
    expect(
      dependent.reasons,
      isNot(contains(ReviewReason.recordIntervalBeforeOptimal)),
    );
  });

  test('24. estimated dates never become temporal anchors', () {
    final VaccinationEvaluation farFuture = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2030, 1, 1),
      records: <DocumentedDose>[_estimated('sd-penta-primera', 2026, 3, 15)],
    );
    final VaccinationDoseResult penta2 = _resultFor(
      farFuture,
      'sd-penta-segunda',
    );
    expect(penta2.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta2.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateEstimated,
    ]);
    expect(penta2.intervalReferenceDate, isNull);

    final VaccinationEvaluation deep = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[
        _estimated('sd-penta-primera', 2026, 3, 15),
        _exact('sd-penta-segunda', 2026, 5, 15),
      ],
    );
    final VaccinationDoseResult penta3 = _resultFor(deep, 'sd-penta-tercera');
    expect(penta3.status, VaccinationStatus.requiresProfessionalReview);
    expect(penta3.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta3.intervalReferenceDate, isNull);
  });

  test('25. missing date of birth yields insufficientInformation', () {
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: null,
      today: CalendarDate(2026, 6, 15),
      records: <DocumentedDose>[_exact('sd-penta-primera', 2026, 3, 15)],
    );
    expect(evaluation.dateOfBirth, isNull);
    expect(evaluation.isOutsideChildCalendarScope, isFalse);
    expect(evaluation.scopeNoticeEs, isNull);
    expect(evaluation.doses, hasLength(22));
    for (final VaccinationDoseResult result in evaluation.doses) {
      expect(
        result.status,
        VaccinationStatus.insufficientInformation,
        reason: result.doseId,
      );
      expect(result.reasons, <ReviewReason>[
        ReviewReason.dateOfBirthUnavailable,
      ], reason: result.doseId);
      expect(result.ageReferenceDate, isNull, reason: result.doseId);
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
    }
    final VaccinationDoseResult penta1 = _resultFor(
      evaluation,
      'sd-penta-primera',
    );
    expect(penta1.hasDocumentedRecord, isTrue);
    expect(penta1.recordedDate, CalendarDate(2026, 3, 15));

    // A date of birth after the injected today is incoherent too.
    final VaccinationEvaluation futureBirth = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 6, 16),
      today: CalendarDate(2026, 6, 15),
    );
    for (final VaccinationDoseResult result in futureBirth.doses) {
      expect(result.status, VaccinationStatus.insufficientInformation);
      expect(result.reasons, <ReviewReason>[
        ReviewReason.dateOfBirthUnavailable,
      ]);
    }
  });

  test(
    '26. missing or incoherent schedule data yields scheduleDataUnavailable',
    () {
      final List<VaccinationDoseRule> invalidRules = <VaccinationDoseRule>[
        VaccinationDoseRule.fromStorage(
          id: 'missing-permission',
          vaccineId: 'test',
          displayOrder: 1,
          calculationPermission: null,
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: 2,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'unknown-permission',
          vaccineId: 'test',
          displayOrder: 2,
          calculationPermission: 'automatic',
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: 2,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'missing-age',
          vaccineId: 'test',
          displayOrder: 3,
          calculationPermission: 'age_only',
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: null,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'negative-age',
          vaccineId: 'test',
          displayOrder: 4,
          calculationPermission: 'age_only',
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: -1,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'missing-block-reason',
          vaccineId: 'test',
          displayOrder: 5,
          calculationPermission: 'age_only',
          calculationBlockReason: null,
          recommendedAgeStartMonths: 2,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'display-without-block',
          vaccineId: 'test',
          displayOrder: 6,
          calculationPermission: 'display_only',
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: 2,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'interval-without-dependency',
          vaccineId: 'test',
          displayOrder: 7,
          calculationPermission: 'age_and_interval',
          calculationBlockReason: 'none',
          recommendedAgeStartMonths: 2,
        ),
      ];
      final VaccinationEvaluation evaluation = _engine.evaluate(
        today: CalendarDate(2026, 6, 15),
        dateOfBirth: CalendarDate(2026, 1, 15),
        doseRules: invalidRules,
        records: const <DocumentedDose>[],
      );
      expect(evaluation.doses, hasLength(invalidRules.length));
      for (final VaccinationDoseResult result in evaluation.doses) {
        expect(
          result.status,
          VaccinationStatus.insufficientInformation,
          reason: result.doseId,
        );
        expect(result.reasons, <ReviewReason>[
          ReviewReason.scheduleDataUnavailable,
        ], reason: result.doseId);
        expect(result.ageReferenceDate, isNull, reason: result.doseId);
        expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      }
    },
  );

  test('27. product limit unverified is preserved on rotavirus rows', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 15),
    );
    const Map<String, int> startMonths = <String, int>{
      'sd-rota-primera': 2,
      'sd-rota-segunda': 4,
    };
    for (final MapEntry<String, int> entry in startMonths.entries) {
      final VaccinationDoseResult result = _resultFor(evaluation, entry.key);
      expect(result.permission, DoseCalculationPermission.displayOnly);
      expect(
        result.status,
        VaccinationStatus.requiresProfessionalReview,
        reason: entry.key,
      );
      expect(result.reasons, <ReviewReason>[
        ReviewReason.productLimitUnverified,
      ], reason: entry.key);
      expect(
        result.ageReferenceDate,
        dob.addMonths(entry.value),
        reason: entry.key,
      );
      expect(result.intervalReferenceDate, isNull, reason: entry.key);
    }
  });

  test(
    '28. campaign relationship unverified is preserved on influenza rows',
    () {
      final CalendarDate dob = CalendarDate(2026, 1, 15);
      final VaccinationEvaluation evaluation = _evaluateSeed(
        dateOfBirth: dob,
        today: CalendarDate(2027, 1, 15),
      );
      const Map<String, int> startMonths = <String, int>{
        'sd-flu-ped-primera': 6,
        'sd-flu-ped-segunda': 7,
        'sd-flu-ped-unica': 12,
      };
      for (final MapEntry<String, int> entry in startMonths.entries) {
        final VaccinationDoseResult result = _resultFor(evaluation, entry.key);
        expect(result.permission, DoseCalculationPermission.displayOnly);
        expect(
          result.status,
          VaccinationStatus.requiresProfessionalReview,
          reason: entry.key,
        );
        expect(result.reasons, <ReviewReason>[
          ReviewReason.campaignRelationshipUnverified,
        ], reason: entry.key);
        expect(
          result.ageReferenceDate,
          dob.addMonths(entry.value),
          reason: entry.key,
        );
        expect(result.intervalReferenceDate, isNull, reason: entry.key);
      }
    },
  );

  test('29. coadministration guidance unverified is preserved', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2027, 1, 15),
    );
    final VaccinationDoseResult yf = _resultFor(evaluation, 'sd-yf-unica');
    expect(yf.permission, DoseCalculationPermission.displayOnly);
    expect(yf.status, VaccinationStatus.requiresProfessionalReview);
    expect(yf.reasons, <ReviewReason>[
      ReviewReason.coadministrationGuidanceUnverified,
    ]);
    expect(yf.ageReferenceDate, dob.addMonths(12));
    expect(yf.intervalReferenceDate, isNull);
    expect(yf.hasRuleWarning, isFalse);
  });

  test('30. interval assignment unconfirmed is preserved', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2030, 3, 15),
    );
    final VaccinationDoseResult srp2 = _resultFor(evaluation, 'sd-srp-segunda');
    expect(srp2.permission, DoseCalculationPermission.displayOnly);
    expect(srp2.status, VaccinationStatus.requiresProfessionalReview);
    expect(srp2.reasons, <ReviewReason>[
      ReviewReason.intervalAssignmentUnconfirmed,
    ]);
    expect(srp2.ageReferenceDate, dob.addMonths(18));
    expect(srp2.intervalReferenceDate, isNull);
    expect(srp2.hasRuleWarning, isFalse);
  });

  test('31. all twelve display_only rows are upcoming with warnings', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 3, 14),
    );
    final List<VaccinationDoseResult> displayRows = evaluation.doses
        .where(
          (VaccinationDoseResult result) =>
              result.permission == DoseCalculationPermission.displayOnly,
        )
        .toList();
    expect(displayRows, hasLength(12));
    expect(
      displayRows.map((VaccinationDoseResult result) => result.doseId).toSet(),
      _displayOnlyStartMonths.keys.toSet(),
    );
    expect(_displayOnlyStartMonths, hasLength(12));
    expect(
      _displayOnlyReasons.keys.toSet(),
      _displayOnlyStartMonths.keys.toSet(),
    );
    for (final VaccinationDoseResult result in displayRows) {
      expect(result.status, VaccinationStatus.upcoming, reason: result.doseId);
      expect(result.reasons, <ReviewReason>[
        _displayOnlyReasons[result.doseId]!,
      ], reason: result.doseId);
      expect(
        result.ageReferenceDate,
        dob.addMonths(_displayOnlyStartMonths[result.doseId]!),
        reason: result.doseId,
      );
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      expect(result.hasRuleWarning, isTrue, reason: result.doseId);
      expect(result.hasDocumentedRecord, isFalse, reason: result.doseId);
    }
    expect(evaluation.doses, hasLength(22));
  });

  test('32. upper-bound source text never changes derived status', () {
    // BCG source text mentions up to 11 months, 29 days; at 13 months the
    // only derived status remains informational ageReached.
    final VaccinationEvaluation bcgOlder = _evaluateSeed(
      dateOfBirth: CalendarDate(2025, 1, 15),
      today: CalendarDate(2026, 2, 15),
    );
    final VaccinationDoseResult bcg = _resultFor(bcgOlder, 'sd-bcg-unica');
    expect(bcg.status, VaccinationStatus.ageReached);
    expect(bcg.reasons, isEmpty);

    // Penta 1 source consideration mentions up to 4 years 11 months; at
    // 59 months (inside app scope) it still remains informational ageReached.
    final VaccinationEvaluation penta1Late = _evaluateSeed(
      dateOfBirth: CalendarDate(2024, 1, 15),
      today: CalendarDate(2028, 12, 15),
    );
    final VaccinationDoseResult penta1 = _resultFor(
      penta1Late,
      'sd-penta-primera',
    );
    expect(penta1Late.isOutsideChildCalendarScope, isFalse);
    expect(penta1.status, VaccinationStatus.ageReached);
    expect(penta1.reasons, isEmpty);

    // Penta 4 source age range is 18-23 months; passing 23 months with a
    // validated chain does not create an automatic warning or review trigger.
    final List<DocumentedDose> pentaChain = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 3, 15),
      _exact('sd-penta-segunda', 2026, 5, 15),
      _exact('sd-penta-tercera', 2026, 7, 15),
    ];
    final VaccinationEvaluation afterWindow = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2028, 1, 15), // 24 months
      records: pentaChain,
    );
    final VaccinationDoseResult penta4 = _resultFor(
      afterWindow,
      'sd-penta-cuarta',
    );
    expect(penta4.status, VaccinationStatus.intervalValidated);
    expect(penta4.reasons, isEmpty);

    // Domain files never reference upper-bound fields.
    for (final String file in _domainFiles) {
      final String source = _domainSource(file);
      expect(source.contains('upper_bound'), isFalse, reason: file);
      expect(source.contains('upperBound'), isFalse, reason: file);
      expect(source.contains('recommendedAgeEnd'), isFalse, reason: file);
    }
  });

  test('33. children aged 60 months or older receive neutral notice only', () {
    final CalendarDate dob = CalendarDate(2021, 1, 15);
    final VaccinationEvaluation sixtyMonths = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 1, 15),
      records: <DocumentedDose>[
        _exact('sd-bcg-unica', 2021, 1, 16),
        _exact('sd-penta-primera', 2021, 3, 15),
      ],
    );
    expect(sixtyMonths.isOutsideChildCalendarScope, isTrue);
    expect(sixtyMonths.scopeNoticeEs, childCalendarScopeNoticeEs);
    expect(
      sixtyMonths.scopeNoticeEs,
      'Este calendario cubre de 0 a 59 meses. '
      'La información de la fuente sigue disponible.',
    );
    expect(sixtyMonths.doses, hasLength(22));
    for (final VaccinationDoseResult result in sixtyMonths.doses) {
      expect(result.status, isNull, reason: result.doseId);
      expect(result.reasons, isEmpty, reason: result.doseId);
      expect(result.ageReferenceDate, isNull, reason: result.doseId);
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
    }
    final VaccinationDoseResult bcg = _resultFor(sixtyMonths, 'sd-bcg-unica');
    expect(bcg.hasDocumentedRecord, isTrue);
    expect(bcg.recordedDate, CalendarDate(2021, 1, 16));
    expect(VaccinationProgressSummary.fromEvaluation(sixtyMonths), isNull);

    // One month before the 60-month boundary remains inside the app scope.
    final VaccinationEvaluation fiftyNineMonths = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2025, 12, 15),
    );
    expect(fiftyNineMonths.isOutsideChildCalendarScope, isFalse);
    expect(fiftyNineMonths.scopeNoticeEs, isNull);
    final VaccinationProgressSummary? summary =
        VaccinationProgressSummary.fromEvaluation(fiftyNineMonths);
    expect(summary, isNotNull);
    expect(summary!.total, 22);
  });

  test('34. identical inputs produce identical outputs', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final CalendarDate today = CalendarDate(2026, 8, 15);
    final List<DocumentedDose> records = <DocumentedDose>[
      _exact('sd-penta-primera', 2026, 3, 15),
      _exact('sd-penta-segunda', 2026, 5, 15),
      _unknown('sd-pneumo-primera'),
    ];
    final List<VaccinationDoseRule> rules = _seedDoseRules();

    final VaccinationEvaluation first = _engine.evaluate(
      today: today,
      dateOfBirth: dob,
      doseRules: rules,
      records: records,
    );
    final VaccinationEvaluation second = _engine.evaluate(
      today: today,
      dateOfBirth: dob,
      doseRules: rules.reversed,
      records: records.reversed,
    );
    expect(first, second);
    expect(first.doses, second.doses);
    expect(
      first.doses.map((VaccinationDoseResult r) => r.reasons).toList(),
      second.doses.map((VaccinationDoseResult r) => r.reasons).toList(),
    );
    // Deterministic ordering by displayOrder then id.
    expect(
      first.doses.map((VaccinationDoseResult r) => r.displayOrder).toList(),
      List<int>.generate(22, (int index) => index + 1),
    );
  });

  test('35. reasons are deduplicated and ordered deterministically', () {
    final VaccinationEvaluation direct = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 7, 15),
      records: <DocumentedDose>[_unknown('sd-penta-tercera')],
    );
    final VaccinationDoseResult penta3 = _resultFor(direct, 'sd-penta-tercera');
    expect(penta3.status, VaccinationStatus.completedNeedsReview);
    expect(penta3.reasons, <ReviewReason>[
      ReviewReason.recordDateUnknown,
      ReviewReason.previousDoseNotDocumented,
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(penta3.reasons.toSet().length, penta3.reasons.length);

    final VaccinationEvaluation deep = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2027, 7, 15),
      records: <DocumentedDose>[
        _exact('sd-penta-tercera', 2026, 7, 15),
        _unknown('sd-penta-cuarta'),
        // Penta 1 and Penta 2 both missing: same deep reason repeated once.
      ],
    );
    final VaccinationDoseResult penta4 = _resultFor(deep, 'sd-penta-cuarta');
    expect(penta4.status, VaccinationStatus.completedNeedsReview);
    expect(penta4.reasons, <ReviewReason>[
      ReviewReason.recordDateUnknown,
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    for (int index = 1; index < penta4.reasons.length; index++) {
      expect(
        penta4.reasons[index - 1].index < penta4.reasons[index].index,
        isTrue,
      );
    }
  });

  test('36. input records remain unchanged', () {
    final DocumentedDose penta1 = _exact('sd-penta-primera', 2026, 3, 15);
    final DocumentedDose unknown = _unknown('sd-pneumo-primera');
    final List<DocumentedDose> records = <DocumentedDose>[penta1, unknown];
    final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);

    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
      records: records,
    );
    expect(records, snapshot);
    expect(records, hasLength(2));
    expect(identical(records[0], penta1), isTrue);
    expect(identical(records[1], unknown), isTrue);
    expect(penta1.administeredOn, CalendarDate(2026, 3, 15));
    expect(penta1.datePrecision, DoseDatePrecision.exact);
    expect(unknown.administeredOn, isNull);
    expect(unknown.datePrecision, DoseDatePrecision.unknown);
    expect(
      _resultFor(evaluation, 'sd-penta-primera').recordedDate,
      penta1.administeredOn,
    );
    expect(_resultFor(evaluation, 'sd-pneumo-primera').recordedDate, isNull);
  });

  test('37. no status is persisted by the domain engine', () {
    // Domain files use only local relative imports: no database, framework,
    // clock, file or platform dependencies.
    for (final String file in _domainFiles) {
      final String source = _domainSource(file);
      for (final String importLine in _importLines(source)) {
        expect(
          importLine.contains("'package:") || importLine.contains("'dart:"),
          isFalse,
          reason: '$file: $importLine',
        );
      }
    }

    // The result is a pure in-memory value; no table or column stores it.
    const List<String> expectedStatuses = <String>[
      'insufficientInformation',
      'upcoming',
      'ageReached',
      'intervalPending',
      'intervalValidated',
      'requiresProfessionalReview',
      'completed',
      'completedNeedsReview',
    ];
    expect(
      VaccinationStatus.values.map((VaccinationStatus s) => s.name).toList(),
      expectedStatuses,
    );
  });

  test('38. no database writes occur during evaluation', () async {
    final AppDatabase db = await openTestDatabase();
    addTearDown(db.close);
    await VaccinationScheduleSeeder(db, now: _seedNow).seed();

    final Guardian guardian = await GuardianRepository(
      db,
    ).createGuardian(const GuardianDraft(firstName: 'Ana', lastName: 'Quispe'));
    final ChildProfile child = await ChildRepository(db).createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: 'Luis',
        lastName: 'Quispe',
        dateOfBirth: DateTime(2026, 1, 15),
        sex: ChildSex.male,
      ),
    );
    final String timestamp = _seedNow.toIso8601String();
    await db.database.insert('child_vaccination_records', <String, Object?>{
      'child_id': child.id,
      'schedule_version_id': 'bo-pai-2022',
      'scheduled_dose_id': 'sd-penta-primera',
      'vaccine_id': 'pentavalente',
      'administered_on': '2026-03-15',
      'date_precision': 'exact',
      'origin': 'caregiver',
      'verification_status': 'unverified',
      'created_at': timestamp,
      'updated_at': timestamp,
    });

    // Load rules and edges from the seeded database.
    final List<Map<String, Object?>> doseRows = await db.database.query(
      'scheduled_doses',
      orderBy: 'display_order',
    );
    final List<VaccinationDoseRule> dbRules = doseRows
        .map(
          (Map<String, Object?> row) => VaccinationDoseRule.fromStorage(
            id: row['id']! as String,
            vaccineId: row['vaccine_id']! as String,
            displayOrder: row['display_order']! as int,
            calculationPermission: row['calculation_permission'] as String?,
            calculationBlockReason: row['calculation_block_reason'] as String?,
            recommendedAgeStartMonths:
                row['recommended_age_start_months'] as int?,
          ),
        )
        .toList();
    final List<Map<String, Object?>> edgeRows = await db.database.query(
      'dose_dependencies',
    );
    final SequenceRuleSet dbSequenceRules = SequenceRuleSet(
      dependencies: edgeRows.map(
        (Map<String, Object?> row) => SequenceDependency(
          doseId: row['dose_id']! as String,
          dependsOnDoseId: row['depends_on_dose_id']! as String,
          intervalMonths: row['interval_months']! as int,
        ),
      ),
    );
    final List<Map<String, Object?>> storedRecordsBefore = await db.database
        .query('child_vaccination_records', orderBy: 'id');
    expect(storedRecordsBefore, hasLength(1));
    final Map<String, Object?> stored = storedRecordsBefore.single;
    final DocumentedDose record = _exact('sd-penta-primera', 2026, 3, 15);

    final List<String> tables = <String>[
      'guardians',
      'children',
      'schedule_versions',
      'vaccines',
      'source_table_rows',
      'scheduled_doses',
      'dose_dependencies',
      'child_vaccination_records',
      'vaccination_card_attachments',
      'vaccination_record_events',
    ];
    final Map<String, int> countsBefore = <String, int>{
      for (final String table in tables) table: await _count(db, table),
    };
    final int changesBefore = await _totalChanges(db);
    final List<Map<String, Object?>> recordBefore = await db.database.query(
      'child_vaccination_records',
      orderBy: 'id',
    );

    final VaccinationEvaluation evaluation =
        VaccinationStatusEngine(dbSequenceRules).evaluate(
          today: CalendarDate(2026, 6, 15),
          dateOfBirth: CalendarDate(2026, 1, 15),
          doseRules: dbRules,
          records: <DocumentedDose>[record],
        );
    final VaccinationProgressSummary? summary =
        VaccinationProgressSummary.fromEvaluation(evaluation);

    final int changesAfter = await _totalChanges(db);
    final Map<String, int> countsAfter = <String, int>{
      for (final String table in tables) table: await _count(db, table),
    };
    final List<Map<String, Object?>> recordAfter = await db.database.query(
      'child_vaccination_records',
      orderBy: 'id',
    );

    expect(changesAfter, changesBefore);
    expect(countsAfter, countsBefore);
    expect(recordAfter, recordBefore);
    expect(recordAfter.single, stored);
    expect(
      _resultFor(evaluation, 'sd-penta-segunda').status,
      VaccinationStatus.intervalValidated,
    );
    expect(summary, isNotNull);
    expect(summary!.total, 22);

    // Schema has no derived status storage column.
    final List<Map<String, Object?>> columns = await db.database.rawQuery(
      'PRAGMA table_info(child_vaccination_records)',
    );
    final List<String> columnNames = columns
        .map((Map<String, Object?> row) => row['name']! as String)
        .toList();
    expect(columnNames, isNot(contains('status')));
    expect(columnNames, isNot(contains('vaccination_status')));
    expect(columnNames, isNot(contains('derived_status')));
    expect(columnNames, contains('date_precision'));
  });

  test('39. five exclusive buckets map statuses without double counting', () {
    expect(
      VaccinationProgressBucket.values
          .map((VaccinationProgressBucket bucket) => bucket.labelEs)
          .toList(),
      <String>[
        'Registradas',
        'Más adelante',
        'Edad alcanzada',
        'Intervalo óptimo',
        'Con revisión',
      ],
    );
    expect(
      vaccinationProgressWarningSubsetLabelEs,
      'Más adelante con aviso de registro',
    );
    expect(
      vaccinationProgressDisclaimerEs,
      'Este resumen organiza tus registros. No indica que el niño o la niña '
      'esté protegido/a ni que corresponda vacunar hoy. No reemplaza una '
      'revisión profesional.',
    );

    // Synthetic exhaustive mapping check.
    VaccinationDoseResult result(
      String id,
      DoseCalculationPermission permission,
      VaccinationStatus? status, {
      List<ReviewReason> reasons = const <ReviewReason>[],
    }) {
      return VaccinationDoseResult(
        doseId: id,
        vaccineId: 'test',
        displayOrder: 1,
        permission: permission,
        status: status,
        reasons: reasons,
        ageReferenceDate: null,
        intervalReferenceDate: null,
        recordedDate: null,
        recordedDatePrecision: null,
        hasDocumentedRecord: false,
      );
    }

    final VaccinationEvaluation synthetic = VaccinationEvaluation(
      evaluatedOn: CalendarDate(2026, 6, 15),
      dateOfBirth: CalendarDate(2026, 1, 15),
      isOutsideChildCalendarScope: false,
      scopeNoticeEs: null,
      doses: <VaccinationDoseResult>[
        result(
          'completed',
          DoseCalculationPermission.ageOnly,
          VaccinationStatus.completed,
        ),
        result(
          'upcoming',
          DoseCalculationPermission.ageOnly,
          VaccinationStatus.upcoming,
        ),
        result(
          'upcoming-warning',
          DoseCalculationPermission.ageAndInterval,
          VaccinationStatus.upcoming,
          reasons: <ReviewReason>[ReviewReason.previousDoseNotDocumented],
        ),
        result(
          'age-reached',
          DoseCalculationPermission.ageOnly,
          VaccinationStatus.ageReached,
        ),
        result(
          'interval-pending',
          DoseCalculationPermission.ageAndInterval,
          VaccinationStatus.intervalPending,
        ),
        result(
          'interval-validated',
          DoseCalculationPermission.ageAndInterval,
          VaccinationStatus.intervalValidated,
        ),
        result(
          'completed-needs-review',
          DoseCalculationPermission.ageOnly,
          VaccinationStatus.completedNeedsReview,
          reasons: <ReviewReason>[ReviewReason.recordDateUnknown],
        ),
        result(
          'requires-review',
          DoseCalculationPermission.ageAndInterval,
          VaccinationStatus.requiresProfessionalReview,
          reasons: <ReviewReason>[ReviewReason.previousDoseNotDocumented],
        ),
        result(
          'insufficient',
          DoseCalculationPermission.ageOnly,
          VaccinationStatus.insufficientInformation,
          reasons: <ReviewReason>[ReviewReason.scheduleDataUnavailable],
        ),
        result(
          'display-only-upcoming',
          DoseCalculationPermission.displayOnly,
          VaccinationStatus.upcoming,
          reasons: <ReviewReason>[ReviewReason.productLimitUnverified],
        ),
      ],
    );
    final VaccinationProgressSummary summary =
        VaccinationProgressSummary.fromEvaluation(synthetic)!;
    expect(summary.registradas, 1);
    expect(summary.masAdelante, 3);
    expect(summary.edadAlcanzada, 1);
    expect(summary.intervaloOptimo, 2);
    expect(summary.conRevision, 3);
    expect(summary.masAdelanteConAviso, 2);
    expect(summary.evaluatedEligibleDoses, 10);
    expect(summary.total, 10);
    expect(
      summary.total,
      summary.registradas +
          summary.masAdelante +
          summary.edadAlcanzada +
          summary.intervaloOptimo +
          summary.conRevision,
    );
    // Warning subset is never a bucket and never added to the total.
    expect(summary.masAdelanteConAviso, lessThanOrEqualTo(summary.masAdelante));
    expect(summary.countFor(VaccinationProgressBucket.registradas), 1);
    expect(summary.countFor(VaccinationProgressBucket.masAdelante), 3);
    expect(summary.countFor(VaccinationProgressBucket.edadAlcanzada), 1);
    expect(summary.countFor(VaccinationProgressBucket.intervaloOptimo), 2);
    expect(summary.countFor(VaccinationProgressBucket.conRevision), 3);

    // Integration check using the real seed: each of the 22 operational rows,
    // including all 12 display_only rows, appears in exactly one bucket.
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final VaccinationEvaluation seeded = _evaluateSeed(
      dateOfBirth: dob,
      today: CalendarDate(2026, 7, 20),
      records: <DocumentedDose>[
        _exact('sd-bcg-unica', 2026, 1, 16),
        _exact('sd-penta-primera', 2026, 1, 15),
      ],
    );
    final VaccinationProgressSummary seededSummary =
        VaccinationProgressSummary.fromEvaluation(seeded)!;
    expect(seededSummary.registradas, 2);
    expect(seededSummary.masAdelante, 9);
    expect(seededSummary.edadAlcanzada, 1);
    expect(seededSummary.intervaloOptimo, 1);
    expect(seededSummary.conRevision, 9);
    expect(seededSummary.masAdelanteConAviso, 8);
    expect(seededSummary.evaluatedEligibleDoses, 22);
    expect(seededSummary.total, 22);

    final int displayOnlyCount = seeded.doses
        .where(
          (VaccinationDoseResult dose) =>
              dose.permission == DoseCalculationPermission.displayOnly,
        )
        .length;
    expect(displayOnlyCount, 12);
    expect(seeded.doses, hasLength(22));
    expect(seeded.doses, hasLength(seededSummary.total));

    // The 13 source-only rows are never part of the operational evaluation.
    final Set<String> sourceRowIds = boPai2022SourceRows
        .map((SourceRowSeed row) => row.id)
        .toSet();
    final Set<String> linkedSourceRowIds = boPai2022ScheduledDoses
        .map((ScheduledDoseSeed dose) => dose.sourceTableRowId)
        .toSet();
    final Set<String> sourceOnlyRowIds = sourceRowIds.difference(
      linkedSourceRowIds,
    );
    expect(boPai2022SourceRows, hasLength(35));
    expect(boPai2022ScheduledDoses, hasLength(22));
    expect(sourceOnlyRowIds, hasLength(13));
    final Set<String> evaluatedIds = seeded.doses
        .map((VaccinationDoseResult dose) => dose.doseId)
        .toSet();
    expect(evaluatedIds.intersection(sourceOnlyRowIds), isEmpty);
    expect(
      evaluatedIds,
      boPai2022ScheduledDoses.map((ScheduledDoseSeed dose) => dose.id).toSet(),
    );

    // Every operational row contributes to exactly one bucket status.
    final Map<VaccinationProgressBucket, int> recount =
        <VaccinationProgressBucket, int>{
          for (final VaccinationProgressBucket bucket
              in VaccinationProgressBucket.values)
            bucket: 0,
        };
    for (final VaccinationDoseResult dose in seeded.doses) {
      final VaccinationStatus status = dose.status!;
      final VaccinationProgressBucket bucket = switch (status) {
        VaccinationStatus.completed => VaccinationProgressBucket.registradas,
        VaccinationStatus.upcoming => VaccinationProgressBucket.masAdelante,
        VaccinationStatus.ageReached => VaccinationProgressBucket.edadAlcanzada,
        VaccinationStatus.intervalPending ||
        VaccinationStatus.intervalValidated =>
          VaccinationProgressBucket.intervaloOptimo,
        VaccinationStatus.completedNeedsReview ||
        VaccinationStatus.requiresProfessionalReview ||
        VaccinationStatus.insufficientInformation =>
          VaccinationProgressBucket.conRevision,
      };
      recount[bucket] = recount[bucket]! + 1;
    }
    for (final VaccinationProgressBucket bucket
        in VaccinationProgressBucket.values) {
      expect(
        seededSummary.countFor(bucket),
        recount[bucket],
        reason: bucket.labelEs,
      );
    }
    expect(
      recount.values.fold<int>(0, (int sum, int value) => sum + value),
      22,
    );
    expect(
      recount.values.fold<int>(0, (int sum, int value) => sum + value),
      seededSummary.total,
    );
  });

  test('40. display_only age gate reviews each row at its recommended age', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    expect(_displayOnlyStartMonths, hasLength(12));
    for (final MapEntry<String, int> entry in _displayOnlyStartMonths.entries) {
      final String doseId = entry.key;
      final CalendarDate ageReferenceDate = dob.addMonths(entry.value);
      final CalendarDate monthBefore = ageReferenceDate.addMonths(-1);

      final VaccinationDoseResult before = _resultFor(
        _evaluateSeed(dateOfBirth: dob, today: monthBefore),
        doseId,
      );
      expect(before.permission, DoseCalculationPermission.displayOnly);
      expect(before.status, VaccinationStatus.upcoming, reason: doseId);
      expect(before.reasons, <ReviewReason>[
        _displayOnlyReasons[doseId]!,
      ], reason: doseId);
      expect(before.ageReferenceDate, ageReferenceDate, reason: doseId);
      expect(before.intervalReferenceDate, isNull, reason: doseId);
      expect(before.hasRuleWarning, isTrue, reason: doseId);

      final VaccinationDoseResult reached = _resultFor(
        _evaluateSeed(dateOfBirth: dob, today: ageReferenceDate),
        doseId,
      );
      expect(
        reached.status,
        VaccinationStatus.requiresProfessionalReview,
        reason: doseId,
      );
      expect(reached.reasons, <ReviewReason>[
        _displayOnlyReasons[doseId]!,
      ], reason: doseId);
      expect(reached.ageReferenceDate, ageReferenceDate, reason: doseId);
      expect(reached.intervalReferenceDate, isNull, reason: doseId);
      expect(reached.hasRuleWarning, isFalse, reason: doseId);
    }

    // All twelve are also in review together once the oldest row is reached.
    final VaccinationEvaluation allReached = _evaluateSeed(
      dateOfBirth: dob,
      today: dob.addMonths(48),
    );
    final List<VaccinationDoseResult> displayRows = allReached.doses
        .where(
          (VaccinationDoseResult result) =>
              result.permission == DoseCalculationPermission.displayOnly,
        )
        .toList();
    expect(displayRows, hasLength(12));
    for (final VaccinationDoseResult result in displayRows) {
      expect(
        result.status,
        VaccinationStatus.requiresProfessionalReview,
        reason: result.doseId,
      );
      expect(result.reasons, <ReviewReason>[
        _displayOnlyReasons[result.doseId]!,
      ], reason: result.doseId);
      expect(
        result.ageReferenceDate,
        dob.addMonths(_displayOnlyStartMonths[result.doseId]!),
        reason: result.doseId,
      );
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      expect(result.hasRuleWarning, isFalse, reason: result.doseId);
    }
    expect(allReached.isOutsideChildCalendarScope, isFalse);
  });

  test('41. records on display_only rows complete with review', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final CalendarDate today = CalendarDate(2030, 2, 15);
    final CalendarDate recordedOn = CalendarDate(2028, 6, 1);
    final List<DocumentedDose> records = <DocumentedDose>[
      for (final String doseId in _displayOnlyStartMonths.keys)
        _exact(doseId, recordedOn.year, recordedOn.month, recordedOn.day),
    ];
    final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: today,
      records: records,
    );
    expect(records, snapshot);
    final List<VaccinationDoseResult> displayRows = evaluation.doses
        .where(
          (VaccinationDoseResult result) =>
              result.permission == DoseCalculationPermission.displayOnly,
        )
        .toList();
    expect(displayRows, hasLength(12));
    for (final VaccinationDoseResult result in displayRows) {
      expect(result.permission, DoseCalculationPermission.displayOnly);
      expect(
        result.status,
        VaccinationStatus.completedNeedsReview,
        reason: result.doseId,
      );
      expect(result.reasons, <ReviewReason>[
        _displayOnlyReasons[result.doseId]!,
      ], reason: result.doseId);
      expect(
        result.ageReferenceDate,
        dob.addMonths(_displayOnlyStartMonths[result.doseId]!),
        reason: result.doseId,
      );
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      expect(result.hasDocumentedRecord, isTrue, reason: result.doseId);
      expect(result.recordedDate, recordedOn, reason: result.doseId);
      expect(
        result.recordedDatePrecision,
        DoseDatePrecision.exact,
        reason: result.doseId,
      );
      expect(result.hasRuleWarning, isFalse, reason: result.doseId);
    }
    expect(VaccinationProgressSummary.fromEvaluation(evaluation)!.total, 22);
  });

  test('42. display_only unknown record date keeps only its block reason', () {
    final CalendarDate dob = CalendarDate(2026, 1, 15);
    final CalendarDate today = CalendarDate(2030, 2, 15);
    final List<DocumentedDose> records = <DocumentedDose>[
      for (final String doseId in _displayOnlyStartMonths.keys)
        _unknown(doseId),
    ];
    final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);
    final VaccinationEvaluation evaluation = _evaluateSeed(
      dateOfBirth: dob,
      today: today,
      records: records,
    );

    expect(records, snapshot);
    expect(records, hasLength(12));
    for (int index = 0; index < records.length; index++) {
      expect(identical(records[index], snapshot[index]), isTrue);
      expect(records[index].datePrecision, DoseDatePrecision.unknown);
      expect(records[index].administeredOn, isNull);
    }

    final List<VaccinationDoseResult> displayRows = evaluation.doses
        .where(
          (VaccinationDoseResult result) =>
              result.permission == DoseCalculationPermission.displayOnly,
        )
        .toList();
    expect(displayRows, hasLength(12));
    for (final VaccinationDoseResult result in displayRows) {
      expect(
        result.status,
        VaccinationStatus.completedNeedsReview,
        reason: result.doseId,
      );
      expect(result.reasons, <ReviewReason>[
        _displayOnlyReasons[result.doseId]!,
      ], reason: result.doseId);
      expect(
        result.reasons.contains(ReviewReason.recordDateUnknown),
        isFalse,
        reason: result.doseId,
      );
      expect(result.hasDocumentedRecord, isTrue, reason: result.doseId);
      expect(result.recordedDate, isNull, reason: result.doseId);
      expect(
        result.recordedDatePrecision,
        DoseDatePrecision.unknown,
        reason: result.doseId,
      );
      expect(result.intervalReferenceDate, isNull, reason: result.doseId);
    }
    expect(VaccinationProgressSummary.fromEvaluation(evaluation)!.total, 22);
  });

  test(
    '43. display_only estimated record date keeps only its block reason',
    () {
      final CalendarDate dob = CalendarDate(2026, 1, 15);
      final CalendarDate today = CalendarDate(2030, 2, 15);
      final CalendarDate recordedOn = CalendarDate(2028, 6, 1);
      final List<DocumentedDose> records = <DocumentedDose>[
        for (final String doseId in _displayOnlyStartMonths.keys)
          _estimated(doseId, recordedOn.year, recordedOn.month, recordedOn.day),
      ];
      final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);
      final VaccinationEvaluation evaluation = _evaluateSeed(
        dateOfBirth: dob,
        today: today,
        records: records,
      );

      expect(records, snapshot);
      expect(records, hasLength(12));
      for (int index = 0; index < records.length; index++) {
        expect(identical(records[index], snapshot[index]), isTrue);
        expect(records[index].datePrecision, DoseDatePrecision.estimated);
        expect(records[index].administeredOn, recordedOn);
      }

      final List<VaccinationDoseResult> displayRows = evaluation.doses
          .where(
            (VaccinationDoseResult result) =>
                result.permission == DoseCalculationPermission.displayOnly,
          )
          .toList();
      expect(displayRows, hasLength(12));
      for (final VaccinationDoseResult result in displayRows) {
        expect(
          result.status,
          VaccinationStatus.completedNeedsReview,
          reason: result.doseId,
        );
        expect(result.reasons, <ReviewReason>[
          _displayOnlyReasons[result.doseId]!,
        ], reason: result.doseId);
        expect(
          result.reasons.contains(ReviewReason.recordDateEstimated),
          isFalse,
          reason: result.doseId,
        );
        expect(result.hasDocumentedRecord, isTrue, reason: result.doseId);
        expect(result.recordedDate, recordedOn, reason: result.doseId);
        expect(
          result.recordedDatePrecision,
          DoseDatePrecision.estimated,
          reason: result.doseId,
        );
        expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      }
      expect(VaccinationProgressSummary.fromEvaluation(evaluation)!.total, 22);
    },
  );

  test(
    '44. display_only incoherent record date keeps only its block reason',
    () {
      final CalendarDate dob = CalendarDate(2026, 1, 15);
      final CalendarDate today = CalendarDate(2030, 2, 15);
      final CalendarDate incoherentOn = CalendarDate(2025, 12, 1);
      final List<DocumentedDose> records = <DocumentedDose>[
        for (final String doseId in _displayOnlyStartMonths.keys)
          _exact(
            doseId,
            incoherentOn.year,
            incoherentOn.month,
            incoherentOn.day,
          ),
      ];
      final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);
      final VaccinationEvaluation evaluation = _evaluateSeed(
        dateOfBirth: dob,
        today: today,
        records: records,
      );

      expect(records, snapshot);
      expect(records, hasLength(12));
      for (int index = 0; index < records.length; index++) {
        expect(identical(records[index], snapshot[index]), isTrue);
        expect(records[index].datePrecision, DoseDatePrecision.exact);
        expect(records[index].administeredOn, incoherentOn);
      }

      final List<VaccinationDoseResult> displayRows = evaluation.doses
          .where(
            (VaccinationDoseResult result) =>
                result.permission == DoseCalculationPermission.displayOnly,
          )
          .toList();
      expect(displayRows, hasLength(12));
      for (final VaccinationDoseResult result in displayRows) {
        expect(
          result.status,
          VaccinationStatus.completedNeedsReview,
          reason: result.doseId,
        );
        expect(result.reasons, <ReviewReason>[
          _displayOnlyReasons[result.doseId]!,
        ], reason: result.doseId);
        expect(
          result.reasons.contains(ReviewReason.recordDateIncoherent),
          isFalse,
          reason: result.doseId,
        );
        expect(result.hasDocumentedRecord, isTrue, reason: result.doseId);
        expect(result.recordedDate, incoherentOn, reason: result.doseId);
        expect(
          result.recordedDatePrecision,
          DoseDatePrecision.exact,
          reason: result.doseId,
        );
        expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      }
      expect(VaccinationProgressSummary.fromEvaluation(evaluation)!.total, 22);
    },
  );

  test(
    '45. non-display rules with block reasons yield scheduleDataUnavailable',
    () {
      final List<VaccinationDoseRule> malformedRules = <VaccinationDoseRule>[
        VaccinationDoseRule.fromStorage(
          id: 'sd-age-only-with-block',
          vaccineId: 'test',
          displayOrder: 1,
          calculationPermission: 'age_only',
          calculationBlockReason: 'product_limit_unverified',
          recommendedAgeStartMonths: 2,
        ),
        VaccinationDoseRule.fromStorage(
          id: 'sd-penta-segunda',
          vaccineId: 'pentavalente',
          displayOrder: 2,
          calculationPermission: 'age_and_interval',
          calculationBlockReason: 'product_limit_unverified',
          recommendedAgeStartMonths: 4,
        ),
      ];
      final VaccinationEvaluation evaluation = _evaluateSeed(
        dateOfBirth: CalendarDate(2026, 1, 15),
        today: CalendarDate(2026, 6, 15),
        rules: malformedRules,
      );
      expect(evaluation.doses, hasLength(2));
      for (final VaccinationDoseResult result in evaluation.doses) {
        expect(
          result.status,
          VaccinationStatus.insufficientInformation,
          reason: result.doseId,
        );
        expect(result.reasons, <ReviewReason>[
          ReviewReason.scheduleDataUnavailable,
        ], reason: result.doseId);
        expect(result.ageReferenceDate, isNull, reason: result.doseId);
        expect(result.intervalReferenceDate, isNull, reason: result.doseId);
      }
    },
  );

  test('46. progress summary rejects in-scope doses without a status', () {
    final VaccinationEvaluation evaluation = VaccinationEvaluation(
      evaluatedOn: CalendarDate(2026, 6, 15),
      dateOfBirth: CalendarDate(2026, 1, 15),
      isOutsideChildCalendarScope: false,
      scopeNoticeEs: null,
      doses: <VaccinationDoseResult>[
        VaccinationDoseResult(
          doseId: 'sd-in-scope-null-status',
          vaccineId: 'test',
          displayOrder: 1,
          permission: DoseCalculationPermission.ageOnly,
          status: null,
          reasons: const <ReviewReason>[],
          ageReferenceDate: null,
          intervalReferenceDate: null,
          recordedDate: null,
          recordedDatePrecision: null,
          hasDocumentedRecord: false,
        ),
      ],
    );
    expect(
      () => VaccinationProgressSummary.fromEvaluation(evaluation),
      throwsA(
        isA<StateError>().having(
          (StateError error) => error.message,
          'message',
          contains('sd-in-scope-null-status'),
        ),
      ),
    );
  });
}
