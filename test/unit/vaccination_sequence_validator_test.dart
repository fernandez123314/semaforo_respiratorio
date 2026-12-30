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
import 'package:semaforo_respiratorio/features/vaccination/domain/sequence_validation_result.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/sequence_validator.dart';

import '../helpers/pump_app.dart';

final CalendarDate _dob = CalendarDate(2026, 1, 15);
final CalendarDate _today = CalendarDate(2028, 6, 15);
final DateTime _seedNow = DateTime.utc(2026, 12, 15, 12);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final SequenceValidator validator = SequenceValidator(_seedRules());

  DocumentedDose exact(String doseId, int year, int month, int day) {
    return DocumentedDose(
      scheduledDoseId: doseId,
      datePrecision: DoseDatePrecision.exact,
      administeredOn: CalendarDate(year, month, day),
    );
  }

  DocumentedDose estimated(String doseId, int year, int month, int day) {
    return DocumentedDose(
      scheduledDoseId: doseId,
      datePrecision: DoseDatePrecision.estimated,
      administeredOn: CalendarDate(year, month, day),
    );
  }

  DocumentedDose unknown(String doseId) {
    return DocumentedDose(
      scheduledDoseId: doseId,
      datePrecision: DoseDatePrecision.unknown,
    );
  }

  // Dates used across the fully documented chains.
  final DocumentedDose penta1 = exact('sd-penta-primera', 2026, 3, 15);
  final DocumentedDose penta2 = exact('sd-penta-segunda', 2026, 5, 15);
  final DocumentedDose penta3 = exact('sd-penta-tercera', 2026, 7, 15);
  final DocumentedDose penta4 = exact('sd-penta-cuarta', 2027, 7, 15);
  final DocumentedDose neumo1 = exact('sd-pneumo-primera', 2026, 3, 20);
  final DocumentedDose neumo2 = exact('sd-pneumo-segunda', 2026, 5, 20);

  SequenceValidationResult run(
    String doseId,
    List<DocumentedDose> records, {
    CalendarDate? dateOfBirth,
    CalendarDate? today,
  }) {
    return validator.validate(
      doseId: doseId,
      records: records,
      dateOfBirth: dateOfBirth ?? _dob,
      today: today ?? _today,
    );
  }

  test(
    'canonical review reasons are exactly the sixteen approved identifiers',
    () {
      expect(
        ReviewReason.values.map((ReviewReason reason) => reason.name).toList(),
        <String>[
          'dateOfBirthUnavailable',
          'scheduleDataUnavailable',
          'recordDateUnknown',
          'recordDateEstimated',
          'recordDateIncoherent',
          'recordIntervalBeforeOptimal',
          'previousDoseNotDocumented',
          'previousDoseDateUnknown',
          'previousDoseDateEstimated',
          'previousDoseDateIncoherent',
          'previousDoseSequenceNotDocumented',
          'missingDoseSequence',
          'productLimitUnverified',
          'campaignRelationshipUnverified',
          'coadministrationGuidanceUnverified',
          'intervalAssignmentUnconfirmed',
        ],
      );
    },
  );

  test('1. fully documented Pentavalente chain is sufficient', () {
    // Every Pentavalente dose with its complete chain.
    final SequenceValidationResult segunda = run(
      'sd-penta-segunda',
      <DocumentedDose>[penta1],
    );
    expect(segunda.status, SequenceValidationStatus.sufficientlyDocumented);
    expect(segunda.isSufficientlyDocumented, isTrue);
    expect(segunda.reasons, isEmpty);
    expect(segunda.issues, isEmpty);
    expect(segunda.referenceDate, CalendarDate(2026, 5, 15));

    final SequenceValidationResult tercera = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta1, penta2],
    );
    expect(tercera.isSufficientlyDocumented, isTrue);
    expect(tercera.referenceDate, CalendarDate(2026, 7, 15));

    final SequenceValidationResult cuarta = run(
      'sd-penta-cuarta',
      <DocumentedDose>[penta1, penta2, penta3],
    );
    expect(cuarta.isSufficientlyDocumented, isTrue);
    expect(cuarta.referenceDate, CalendarDate(2027, 7, 15));

    final SequenceValidationResult quinta = run(
      'sd-penta-quinta',
      <DocumentedDose>[penta1, penta2, penta3, penta4],
    );
    expect(quinta.isSufficientlyDocumented, isTrue);
    expect(quinta.reasons, isEmpty);
    expect(quinta.referenceDate, CalendarDate(2030, 1, 15));
  });

  test('2. missing first Pentavalente dose is not inferred', () {
    final SequenceValidationResult direct = run(
      'sd-penta-segunda',
      const <DocumentedDose>[],
    );
    expect(direct.status, SequenceValidationStatus.requiresProfessionalReview);
    expect(direct.requiresProfessionalReview, isTrue);
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(direct.issues, hasLength(1));
    expect(direct.issues.single.doseId, 'sd-penta-primera');
    expect(direct.issues.single.defect, SequenceDefect.notDocumented);
    expect(direct.referenceDate, isNull);

    // Deeper target: Penta 2 is exact but Penta 1 is undocumented.
    final SequenceValidationResult deep = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta2],
    );
    expect(deep.requiresProfessionalReview, isTrue);
    expect(deep.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(deep.issues.single.doseId, 'sd-penta-primera');
    expect(deep.issues.single.defect, SequenceDefect.notDocumented);
    expect(deep.referenceDate, isNull);
  });

  test('3. missing intermediate Pentavalente dose blocks the chain', () {
    // Penta 4 depends on Penta 3, Penta 2 and Penta 1.
    final SequenceValidationResult result = run(
      'sd-penta-cuarta',
      <DocumentedDose>[penta1, penta3],
    );
    expect(result.requiresProfessionalReview, isTrue);
    expect(result.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(result.issues, hasLength(1));
    expect(result.issues.single.doseId, 'sd-penta-segunda');
    expect(result.issues.single.defect, SequenceDefect.notDocumented);
    expect(result.referenceDate, isNull);

    // Penta 5 with Penta 4 exact but Penta 3 missing.
    final SequenceValidationResult quinta = run(
      'sd-penta-quinta',
      <DocumentedDose>[penta1, penta2, penta4],
    );
    expect(quinta.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(quinta.issues.single.doseId, 'sd-penta-tercera');
    expect(quinta.referenceDate, isNull);
  });

  test('4. missing predecessor in Neumocócica is detected', () {
    final SequenceValidationResult direct = run(
      'sd-pneumo-segunda',
      const <DocumentedDose>[],
    );
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
    ]);
    expect(direct.issues.single.doseId, 'sd-pneumo-primera');
    expect(direct.referenceDate, isNull);

    // Neumo 3 with Neumo 2 exact but Neumo 1 missing. Unrelated Pentavalente
    // records must not satisfy or alter the Neumocócica chain.
    final SequenceValidationResult deep = run(
      'sd-pneumo-tercera',
      <DocumentedDose>[penta1, penta2, penta3, neumo2],
    );
    expect(deep.requiresProfessionalReview, isTrue);
    expect(deep.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(deep.issues.single.doseId, 'sd-pneumo-primera');
    expect(deep.referenceDate, isNull);

    // Neumo 3 with both predecessors absent.
    final SequenceValidationResult both = run(
      'sd-pneumo-tercera',
      const <DocumentedDose>[],
    );
    expect(both.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(
      both.issues.map((SequenceIssue issue) => issue.doseId).toList(),
      <String>['sd-pneumo-segunda', 'sd-pneumo-primera'],
    );
    expect(both.referenceDate, isNull);
  });

  test('5. complete predecessor chain is validated end to end', () {
    final SequenceValidationResult neumo2Result = run(
      'sd-pneumo-segunda',
      <DocumentedDose>[neumo1],
    );
    expect(neumo2Result.isSufficientlyDocumented, isTrue);
    expect(neumo2Result.referenceDate, CalendarDate(2026, 5, 20));

    final SequenceValidationResult neumo3Result = run(
      'sd-pneumo-tercera',
      <DocumentedDose>[neumo1, neumo2],
    );
    expect(neumo3Result.isSufficientlyDocumented, isTrue);
    expect(neumo3Result.reasons, isEmpty);
    expect(neumo3Result.referenceDate, CalendarDate(2026, 7, 20));

    // Extra unrelated records are ignored without changing the result.
    final SequenceValidationResult withNoise = run(
      'sd-pneumo-tercera',
      <DocumentedDose>[neumo1, neumo2, penta1, penta2, penta3, penta4],
    );
    expect(withNoise.status, neumo3Result.status);
    expect(withNoise.reasons, neumo3Result.reasons);
    expect(withNoise.referenceDate, neumo3Result.referenceDate);
  });

  test('6. unknown predecessor date requires review and never anchors', () {
    final SequenceValidationResult direct = run(
      'sd-penta-segunda',
      <DocumentedDose>[unknown('sd-penta-primera')],
    );
    expect(direct.requiresProfessionalReview, isTrue);
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
    ]);
    expect(direct.issues.single.doseId, 'sd-penta-primera');
    expect(direct.issues.single.defect, SequenceDefect.dateUnknown);
    expect(direct.referenceDate, isNull);

    // Direct predecessor exact, earlier dose unknown -> full chain fails.
    final SequenceValidationResult deep = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta2, unknown('sd-penta-primera')],
    );
    expect(deep.requiresProfessionalReview, isTrue);
    expect(deep.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(deep.issues.single.doseId, 'sd-penta-primera');
    expect(deep.issues.single.defect, SequenceDefect.dateUnknown);
    expect(deep.referenceDate, isNull);
  });

  test('7. estimated predecessor date requires review and never anchors', () {
    final SequenceValidationResult direct = run(
      'sd-penta-segunda',
      <DocumentedDose>[estimated('sd-penta-primera', 2026, 3, 15)],
    );
    expect(direct.requiresProfessionalReview, isTrue);
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateEstimated,
    ]);
    expect(direct.issues.single.doseId, 'sd-penta-primera');
    expect(direct.issues.single.defect, SequenceDefect.dateEstimated);
    expect(direct.referenceDate, isNull);

    final SequenceValidationResult deep = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta2, estimated('sd-penta-primera', 2026, 3, 15)],
    );
    expect(deep.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(deep.issues.single.doseId, 'sd-penta-primera');
    expect(deep.issues.single.defect, SequenceDefect.dateEstimated);
    expect(deep.referenceDate, isNull);
  });

  test('8. incoherent predecessor date requires review and never anchors', () {
    // Before the child's date of birth.
    final SequenceValidationResult beforeBirth = run(
      'sd-penta-segunda',
      <DocumentedDose>[exact('sd-penta-primera', 2026, 1, 14)],
    );
    expect(beforeBirth.requiresProfessionalReview, isTrue);
    expect(beforeBirth.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateIncoherent,
    ]);
    expect(beforeBirth.issues.single.defect, SequenceDefect.dateIncoherent);
    expect(beforeBirth.referenceDate, isNull);

    // After the injected today.
    final SequenceValidationResult afterToday = run(
      'sd-penta-segunda',
      <DocumentedDose>[exact('sd-penta-primera', 2028, 6, 16)],
    );
    expect(afterToday.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateIncoherent,
    ]);
    expect(afterToday.issues.single.defect, SequenceDefect.dateIncoherent);
    expect(afterToday.referenceDate, isNull);

    // Same date becomes coherent when the injected today includes it.
    final SequenceValidationResult shiftedToday = run(
      'sd-penta-segunda',
      <DocumentedDose>[exact('sd-penta-primera', 2028, 6, 16)],
      today: CalendarDate(2028, 6, 16),
    );
    expect(shiftedToday.isSufficientlyDocumented, isTrue);
    expect(shiftedToday.referenceDate, CalendarDate(2028, 8, 16));

    // Earlier chain dose incoherent.
    final SequenceValidationResult deep = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta2, exact('sd-penta-primera', 2026, 1, 14)],
    );
    expect(deep.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(deep.issues.single.doseId, 'sd-penta-primera');
    expect(deep.issues.single.defect, SequenceDefect.dateIncoherent);
    expect(deep.referenceDate, isNull);
  });

  test('9. missing dose sequence is reported without inferring doses', () {
    const List<String> missingSequenceDoses = <String>[
      'sd-ipv-primera',
      'sd-ipv-tercera',
      'sd-opv-segunda',
      'sd-opv-cuarta',
      'sd-opv-quinta',
    ];

    for (final String doseId in missingSequenceDoses) {
      final SequenceValidationResult result = run(
        doseId,
        const <DocumentedDose>[],
      );
      expect(result.requiresProfessionalReview, isTrue, reason: doseId);
      expect(result.reasons, <ReviewReason>[ReviewReason.missingDoseSequence]);
      expect(result.issues, hasLength(1));
      expect(result.issues.single.doseId, doseId);
      expect(result.issues.single.defect, SequenceDefect.missingDoseSequence);
      expect(result.referenceDate, isNull);
    }

    // A recorded IPV Primera must not be treated as the absent OPV/2da.
    final SequenceValidationResult ipvThird = run(
      'sd-ipv-tercera',
      <DocumentedDose>[
        exact('sd-ipv-primera', 2026, 3, 15),
        exact('sd-opv-segunda', 2026, 5, 15),
      ],
    );
    expect(ipvThird.reasons, <ReviewReason>[ReviewReason.missingDoseSequence]);
    expect(ipvThird.referenceDate, isNull);

    // SRP Segunda keeps its unconfirmed interval assignment.
    final SequenceValidationResult srpSecond = run(
      'sd-srp-segunda',
      <DocumentedDose>[exact('sd-srp-primera', 2027, 1, 15)],
    );
    expect(srpSecond.requiresProfessionalReview, isTrue);
    expect(srpSecond.reasons, <ReviewReason>[
      ReviewReason.intervalAssignmentUnconfirmed,
    ]);
    expect(srpSecond.issues.single.doseId, 'sd-srp-segunda');
    expect(
      srpSecond.issues.single.defect,
      SequenceDefect.intervalAssignmentUnconfirmed,
    );
    expect(srpSecond.referenceDate, isNull);
  });

  test('10. earlier dose sequence not documented is distinguished from the direct predecessor', () {
    final SequenceValidationResult result = run(
      'sd-penta-cuarta',
      <DocumentedDose>[penta2, penta3],
    );
    expect(result.requiresProfessionalReview, isTrue);
    expect(result.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(result.issues, hasLength(1));
    expect(result.issues.single.doseId, 'sd-penta-primera');
    expect(result.issues.single.defect, SequenceDefect.notDocumented);

    final SequenceValidationResult quinta = run(
      'sd-penta-quinta',
      <DocumentedDose>[penta2, penta3, penta4],
    );
    expect(quinta.reasons, <ReviewReason>[
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(quinta.issues.single.doseId, 'sd-penta-primera');
    expect(quinta.referenceDate, isNull);
  });

  test('11. multiple missing predecessors preserve all relevant reasons', () {
    final SequenceValidationResult allMissing = run(
      'sd-penta-quinta',
      const <DocumentedDose>[],
    );
    expect(allMissing.requiresProfessionalReview, isTrue);
    expect(allMissing.reasons, <ReviewReason>[
      ReviewReason.previousDoseNotDocumented,
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(
      allMissing.issues.map((SequenceIssue issue) => issue.doseId).toList(),
      <String>[
        'sd-penta-cuarta',
        'sd-penta-tercera',
        'sd-penta-segunda',
        'sd-penta-primera',
      ],
    );
    expect(
      allMissing.issues.every(
        (SequenceIssue issue) => issue.defect == SequenceDefect.notDocumented,
      ),
      isTrue,
    );
    expect(allMissing.referenceDate, isNull);

    // Mixed defects: direct predecessor unknown, earlier estimated and
    // incoherent doses.
    final SequenceValidationResult mixed = run(
      'sd-penta-cuarta',
      <DocumentedDose>[
        unknown('sd-penta-tercera'),
        estimated('sd-penta-segunda', 2026, 5, 15),
        exact('sd-penta-primera', 2026, 1, 14),
      ],
    );
    expect(mixed.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
      ReviewReason.previousDoseSequenceNotDocumented,
    ]);
    expect(mixed.issues, hasLength(3));
    expect(
      mixed.issues.map((SequenceIssue issue) => issue.defect).toList(),
      <SequenceDefect>[
        SequenceDefect.dateUnknown,
        SequenceDefect.dateEstimated,
        SequenceDefect.dateIncoherent,
      ],
    );
    expect(mixed.referenceDate, isNull);
  });

  test('12. recorded doses remain unchanged after validation', () {
    final List<DocumentedDose> records = <DocumentedDose>[
      penta1,
      penta2,
      penta3,
    ];
    final List<DocumentedDose> snapshot = List<DocumentedDose>.of(records);

    final SequenceValidationResult documented = run('sd-penta-cuarta', records);
    final SequenceValidationResult review = run('sd-penta-quinta', records);

    expect(documented.isSufficientlyDocumented, isTrue);
    expect(review.requiresProfessionalReview, isTrue);
    expect(records, snapshot);
    expect(records, hasLength(3));
    for (int index = 0; index < records.length; index++) {
      expect(identical(records[index], snapshot[index]), isTrue);
      expect(records[index].administeredOn, snapshot[index].administeredOn);
      expect(records[index].datePrecision, snapshot[index].datePrecision);
    }
    expect(penta1.administeredOn, CalendarDate(2026, 3, 15));
    expect(penta1.datePrecision, DoseDatePrecision.exact);
  });

  test('13. unknown dates never become temporal anchors', () {
    final SequenceValidationResult direct = run(
      'sd-penta-segunda',
      <DocumentedDose>[unknown('sd-penta-primera')],
      today: CalendarDate(2030, 1, 1),
    );
    expect(direct.referenceDate, isNull);
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateUnknown,
    ]);

    // Even with an exact direct predecessor, an unknown earlier dose removes
    // the anchor.
    final SequenceValidationResult deep = run(
      'sd-penta-cuarta',
      <DocumentedDose>[unknown('sd-penta-primera'), penta2, penta3],
      today: CalendarDate(2030, 1, 1),
    );
    expect(deep.referenceDate, isNull);
    expect(deep.requiresProfessionalReview, isTrue);
  });

  test('14. estimated dates never become temporal anchors', () {
    final SequenceValidationResult direct = run(
      'sd-penta-segunda',
      <DocumentedDose>[estimated('sd-penta-primera', 2026, 3, 15)],
      today: CalendarDate(2030, 1, 1),
    );
    expect(direct.referenceDate, isNull);
    expect(direct.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateEstimated,
    ]);

    final SequenceValidationResult neumo = run(
      'sd-pneumo-segunda',
      <DocumentedDose>[estimated('sd-pneumo-primera', 2026, 3, 20)],
      today: CalendarDate(2030, 1, 1),
    );
    expect(neumo.referenceDate, isNull);
    expect(neumo.reasons, <ReviewReason>[
      ReviewReason.previousDoseDateEstimated,
    ]);

    // Exact direct predecessor plus estimated earlier dose: no anchor.
    final SequenceValidationResult deep = run(
      'sd-penta-tercera',
      <DocumentedDose>[penta2, estimated('sd-penta-primera', 2026, 3, 15)],
    );
    expect(deep.referenceDate, isNull);
  });

  test(
    '15. no dependency is inferred for vaccines without configured edges',
    () {
      const List<String> unlinkedDoses = <String>[
        'sd-bcg-unica',
        'sd-penta-primera',
        'sd-pneumo-primera',
        'sd-rota-primera',
        'sd-rota-segunda',
        'sd-flu-ped-primera',
        'sd-flu-ped-segunda',
        'sd-flu-ped-unica',
        'sd-srp-primera',
        'sd-yf-unica',
        'sd-not-in-schedule',
      ];
      final List<DocumentedDose> unrelatedRecords = <DocumentedDose>[
        penta1,
        penta2,
        penta3,
        penta4,
        neumo1,
        neumo2,
      ];
      for (final String doseId in unlinkedDoses) {
        final SequenceValidationResult result = run(doseId, unrelatedRecords);
        expect(result.isNotApplicable, isTrue, reason: doseId);
        expect(result.reasons, isEmpty, reason: doseId);
        expect(result.issues, isEmpty, reason: doseId);
        expect(result.referenceDate, isNull, reason: doseId);
      }

      // IPV and OPV are never linked to each other or any other vaccine.
      final SequenceRuleSet rules = _seedRules();
      for (final SequenceDependency dependency in rules.dependencies) {
        expect(
          dependency.doseId.startsWith('sd-ipv-') ||
              dependency.doseId.startsWith('sd-opv-') ||
              dependency.dependsOnDoseId.startsWith('sd-ipv-') ||
              dependency.dependsOnDoseId.startsWith('sd-opv-'),
          isFalse,
        );
      }
      expect(rules.dependencies, hasLength(6));
    },
  );

  test('16. identical inputs produce identical outputs', () {
    List<DocumentedDose> inputs() => <DocumentedDose>[penta1, penta2, penta3];

    void expectSame(SequenceValidationResult a, SequenceValidationResult b) {
      expect(a.status, b.status);
      expect(a.reasons, b.reasons);
      expect(a.issues, b.issues);
      expect(a.referenceDate, b.referenceDate);
    }

    final SequenceValidationResult firstDoc = run('sd-penta-cuarta', inputs());
    final SequenceValidationResult secondDoc = run('sd-penta-cuarta', inputs());
    expectSame(firstDoc, secondDoc);

    final SequenceValidationResult firstReview = run(
      'sd-penta-quinta',
      inputs(),
    );
    final SequenceValidationResult secondReview = run(
      'sd-penta-quinta',
      inputs(),
    );
    expectSame(firstReview, secondReview);

    final SequenceValidationResult firstSequence = run(
      'sd-opv-quinta',
      inputs(),
    );
    final SequenceValidationResult secondSequence = run(
      'sd-opv-quinta',
      inputs(),
    );
    expectSame(firstSequence, secondSequence);
    expect(firstSequence.reasons, <ReviewReason>[
      ReviewReason.missingDoseSequence,
    ]);
  });

  test('seeded database dependencies match the seed rule set and stay untouched', () async {
    final AppDatabase db = await openTestDatabase();
    addTearDown(db.close);
    await VaccinationScheduleSeeder(db, now: _seedNow).seed();

    final SequenceRuleSet dbRules = await _loadRulesFromDatabase(db);
    final SequenceRuleSet seedRules = _seedRules();

    expect(
      dbRules.dependencies
          .map(
            (SequenceDependency d) => <Object?>[
              d.doseId,
              d.dependsOnDoseId,
              d.intervalMonths,
            ],
          )
          .toList(),
      unorderedEquals(
        seedRules.dependencies
            .map(
              (SequenceDependency d) => <Object?>[
                d.doseId,
                d.dependsOnDoseId,
                d.intervalMonths,
              ],
            )
            .toList(),
      ),
    );
    expect(dbRules.sequenceReviewReasons, seedRules.sequenceReviewReasons);
    expect(dbRules.dependencies, hasLength(6));
    expect(dbRules.sequenceReviewReasons, hasLength(6));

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
    final List<Map<String, Object?>> before = await db.database.query(
      'child_vaccination_records',
      orderBy: 'id',
    );

    // Build the documented dose from the stored row (no repository exists yet)
    // and validate with the rules read from the database.
    final Map<String, Object?> stored = before.single;
    final SequenceValidationResult result = SequenceValidator(dbRules).validate(
      doseId: 'sd-penta-segunda',
      records: <DocumentedDose>[
        DocumentedDose(
          scheduledDoseId: stored['scheduled_dose_id']! as String,
          datePrecision: _precisionFromDb(stored['date_precision']! as String),
          administeredOn: CalendarDate.parse(
            stored['administered_on']! as String,
          ),
        ),
      ],
      dateOfBirth: CalendarDate(2026, 1, 15),
      today: CalendarDate(2026, 6, 15),
    );

    expect(result.isSufficientlyDocumented, isTrue);
    expect(result.referenceDate, CalendarDate(2026, 5, 15));

    final List<Map<String, Object?>> after = await db.database.query(
      'child_vaccination_records',
      orderBy: 'id',
    );
    expect(after, before);
    expect(after, hasLength(1));
  });

  test('rejects invalid configuration and duplicate records', () {
    expect(
      () => DocumentedDose(
        scheduledDoseId: 'sd-penta-primera',
        datePrecision: DoseDatePrecision.unknown,
        administeredOn: CalendarDate(2026, 3, 15),
      ),
      throwsArgumentError,
    );
    expect(
      () => DocumentedDose(
        scheduledDoseId: 'sd-penta-primera',
        datePrecision: DoseDatePrecision.exact,
      ),
      throwsArgumentError,
    );

    expect(
      () => SequenceRuleSet(
        dependencies: const <SequenceDependency>[
          SequenceDependency(
            doseId: 'a',
            dependsOnDoseId: 'b',
            intervalMonths: 2,
          ),
          SequenceDependency(
            doseId: 'b',
            dependsOnDoseId: 'a',
            intervalMonths: 2,
          ),
        ],
      ),
      throwsArgumentError,
    );
    expect(
      () => SequenceRuleSet(
        dependencies: const <SequenceDependency>[
          SequenceDependency(
            doseId: 'a',
            dependsOnDoseId: 'b',
            intervalMonths: 2,
          ),
        ],
        sequenceReviewReasons: const <String, ReviewReason>{
          'a': ReviewReason.missingDoseSequence,
        },
      ),
      throwsArgumentError,
    );
    expect(
      () => SequenceRuleSet(
        dependencies: const <SequenceDependency>[
          SequenceDependency(
            doseId: 'a',
            dependsOnDoseId: 'b',
            intervalMonths: 0,
          ),
        ],
      ),
      throwsArgumentError,
    );

    expect(
      () => run('sd-penta-segunda', <DocumentedDose>[penta1, penta1]),
      throwsArgumentError,
    );
  });
}

SequenceRuleSet _seedRules() {
  final Map<String, ReviewReason> reviewReasons = <String, ReviewReason>{};
  for (final ScheduledDoseSeed dose in boPai2022ScheduledDoses) {
    final ReviewReason? reason = _sequenceReasonFor(
      dose.calculationBlockReason,
    );
    if (reason != null) {
      reviewReasons[dose.id] = reason;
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

ReviewReason? _sequenceReasonFor(String calculationBlockReason) {
  switch (calculationBlockReason) {
    case 'missing_dose_sequence':
      return ReviewReason.missingDoseSequence;
    case 'interval_assignment_unconfirmed':
      return ReviewReason.intervalAssignmentUnconfirmed;
    case 'none':
    case 'product_limit_unverified':
    case 'campaign_relationship_unverified':
    case 'coadministration_guidance_unverified':
      return null;
  }
  throw ArgumentError.value(
    calculationBlockReason,
    'calculationBlockReason',
    'unknown database block reason',
  );
}

DoseDatePrecision _precisionFromDb(String storedPrecision) {
  switch (storedPrecision) {
    case 'exact':
      return DoseDatePrecision.exact;
    case 'estimated':
      return DoseDatePrecision.estimated;
    case 'unknown':
      return DoseDatePrecision.unknown;
  }
  throw ArgumentError.value(storedPrecision, 'date_precision');
}

Future<SequenceRuleSet> _loadRulesFromDatabase(AppDatabase db) async {
  final List<Map<String, Object?>> edges = await db.database.query(
    'dose_dependencies',
    columns: <String>['dose_id', 'depends_on_dose_id', 'interval_months'],
  );
  final List<Map<String, Object?>> doses = await db.database.query(
    'scheduled_doses',
    columns: <String>['id', 'calculation_block_reason'],
  );
  final Map<String, ReviewReason> reviewReasons = <String, ReviewReason>{};
  for (final Map<String, Object?> row in doses) {
    final ReviewReason? reason = _sequenceReasonFor(
      row['calculation_block_reason']! as String,
    );
    if (reason != null) {
      reviewReasons[row['id']! as String] = reason;
    }
  }
  return SequenceRuleSet(
    dependencies: edges.map(
      (Map<String, Object?> row) => SequenceDependency(
        doseId: row['dose_id']! as String,
        dependsOnDoseId: row['depends_on_dose_id']! as String,
        intervalMonths: row['interval_months']! as int,
      ),
    ),
    sequenceReviewReasons: reviewReasons,
  );
}
