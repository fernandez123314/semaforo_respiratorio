import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_view_models.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/review_reason.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_progress.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/vaccination_status.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;

  setUp(() async {
    database = await openTestDatabase();
    await seedVaccinationSchedule(database);
  });

  tearDown(() async {
    await database.close();
  });

  ProviderContainer createContainer(CalendarDate today) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        todayProvider.overrideWithValue(today),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<VaccinationChildOverview> loadOverview(
    ProviderContainer container,
    ChildProfile child,
  ) {
    return container.read(
      vaccinationChildOverviewProvider(
        VaccinationChildQuery(
          childId: child.id,
          dateOfBirth: child.dateOfBirth,
        ),
      ).future,
    );
  }

  test('provider uses injected today and builds overview for active scope', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    final ProviderContainer container = createContainer(
      CalendarDate(2026, 3, 14),
    );

    final VaccinationScheduleData schedule = await container.read(
      vaccinationScheduleProvider.future,
    );
    expect(schedule.activeVersion.id, 'bo-pai-2022');
    expect(schedule.versions, hasLength(2));
    expect(schedule.sourceGroups, hasLength(15));
    expect(
      schedule.sourceGroups.fold<int>(
        0,
        (int total, VaccinationSourceGroup group) => total + group.rows.length,
      ),
      35,
    );

    final VaccinationChildOverview overview = await loadOverview(
      container,
      fixture.child,
    );

    expect(overview.childId, fixture.child.id);
    expect(overview.isOutsideChildCalendarScope, isFalse);
    expect(overview.scopeNoticeEs, isNull);
    expect(overview.doses, hasLength(22));
    expect(
      overview.doses.map((VaccinationDoseView dose) => dose.displayOrder).toList(),
      List<int>.generate(22, (int index) => index + 1),
    );
    expect(overview.doses.first.id, 'sd-bcg-unica');
    expect(overview.doses.first.ageTextSource, 'Recién nacido');
    expect(overview.doses.first.vaccineName, 'BCG');
    expect(overview.doses.first.doseLabel, 'Única');

    final VaccinationDoseView bcg = overview.doseById('sd-bcg-unica')!;
    expect(bcg.result.status, VaccinationStatus.ageReached);
    expect(bcg.result.reasons, isEmpty);

    final VaccinationDoseView penta1 = overview.doseById(
      'sd-penta-primera',
    )!;
    expect(penta1.result.status, VaccinationStatus.upcoming);
    expect(penta1.result.reasons, isEmpty);
    expect(penta1.sourcePage, 53);

    final VaccinationDoseView penta2 = overview.doseById(
      'sd-penta-segunda',
    )!;
    expect(penta2.result.status, VaccinationStatus.upcoming);
    expect(penta2.result.hasRuleWarning, isTrue);
    expect(penta2.result.reasons, contains(ReviewReason.previousDoseNotDocumented));
    expect(penta2.previousDose?.id, 'sd-penta-primera');
    expect(penta2.previousVaccineName, 'Pentavalente');
    expect(penta2.previousDoseLabel, 'Primera');
    expect(penta2.dependency?.intervalTextSource, 'A los 2 meses de la 1ra.');

    final VaccinationDoseView ipv1 = overview.doseById('sd-ipv-primera')!;
    expect(ipv1.vaccineName, 'Antipolio IPV');
    expect(ipv1.result.status, VaccinationStatus.upcoming);
    expect(ipv1.result.reasons, contains(ReviewReason.missingDoseSequence));

    final VaccinationProgressSummary progress = overview.progress!;
    expect(progress.evaluatedEligibleDoses, 22);
    expect(progress.total, 22);
    expect(progress.registradas, 0);
    expect(progress.edadAlcanzada, 1);
    expect(progress.masAdelanteConAviso, greaterThan(0));
    expect(
      progress.masAdelante +
          progress.edadAlcanzada +
          progress.intervaloOptimo +
          progress.conRevision,
      22,
    );

    expect(overview.overviewItems, hasLength(3));
    expect(
      overview.overviewItems.map((VaccinationDoseView dose) => dose.id).toList(),
      <String>['sd-bcg-unica', 'sd-penta-primera', 'sd-penta-segunda'],
    );
    expect(
      overview.overviewItems.every(
        (VaccinationDoseView dose) =>
            dose.result.status != VaccinationStatus.completed,
      ),
      isTrue,
    );

    expect(overview.dosesForFilter(VaccinationCalendarFilter.all), hasLength(22));
    expect(
      overview.dosesForFilter(VaccinationCalendarFilter.registered),
      isEmpty,
    );
    expect(
      overview.dosesForFilter(VaccinationCalendarFilter.upcoming).length,
      progress.masAdelante,
    );
  });

  test('injected today changes derived statuses with identical stored data', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-penta-primera',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
    );

    final VaccinationChildOverview beforeAge = await loadOverview(
      createContainer(CalendarDate(2026, 5, 14)),
      fixture.child,
    );
    final VaccinationDoseView penta2Before = beforeAge.doseById(
      'sd-penta-segunda',
    )!;
    expect(penta2Before.result.status, VaccinationStatus.upcoming);

    final VaccinationChildOverview atAge = await loadOverview(
      createContainer(CalendarDate(2026, 5, 15)),
      fixture.child,
    );
    final VaccinationDoseView penta2At = atAge.doseById('sd-penta-segunda')!;
    expect(penta2At.result.status, VaccinationStatus.intervalValidated);
    expect(penta2At.result.intervalReferenceDate, CalendarDate(2026, 3, 15));
  });

  test('maps documented records and excludes completed doses from overview items', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
      healthFacility: 'Centro de Salud Central',
      notes: 'Registro de prueba.',
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-penta-primera',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-penta-segunda',
      datePrecision: 'exact',
      administeredOn: '2026-06-15',
    );

    final VaccinationChildOverview overview = await loadOverview(
      createContainer(CalendarDate(2026, 7, 15)),
      fixture.child,
    );

    final VaccinationDoseView bcg = overview.doseById('sd-bcg-unica')!;
    expect(bcg.result.status, VaccinationStatus.completed);
    expect(bcg.record?.healthFacility, 'Centro de Salud Central');
    expect(bcg.record?.notes, 'Registro de prueba.');

    expect(
      overview.doseById('sd-penta-primera')!.result.status,
      VaccinationStatus.completed,
    );
    expect(
      overview.doseById('sd-penta-segunda')!.result.status,
      VaccinationStatus.completed,
    );
    final VaccinationDoseView penta3 = overview.doseById('sd-penta-tercera')!;
    expect(penta3.result.status, VaccinationStatus.intervalPending);
    expect(penta3.result.intervalReferenceDate, CalendarDate(2026, 8, 15));

    expect(overview.progress!.registradas, 3);
    expect(overview.progress!.intervaloOptimo, greaterThanOrEqualTo(1));
    expect(overview.overviewItems, hasLength(3));
    expect(
      overview.overviewItems.map((VaccinationDoseView dose) => dose.id).toList(),
      <String>['sd-penta-tercera', 'sd-penta-cuarta', 'sd-penta-quinta'],
    );
    expect(
      overview.overviewItems.every(
        (VaccinationDoseView dose) => dose.result.status != VaccinationStatus.completed,
      ),
      isTrue,
    );

    final List<VaccinationDoseView> needsReview = overview.dosesForFilter(
      VaccinationCalendarFilter.needsReview,
    );
    expect(needsReview, isNotEmpty);
    for (final VaccinationDoseView dose in needsReview) {
      expect(
        <VaccinationStatus?>{
          VaccinationStatus.completedNeedsReview,
          VaccinationStatus.requiresProfessionalReview,
          VaccinationStatus.insufficientInformation,
        },
        contains(dose.result.status),
      );
    }
    final List<VaccinationDoseView> upcoming = overview.dosesForFilter(
      VaccinationCalendarFilter.upcoming,
    );
    expect(
      upcoming.every(
        (VaccinationDoseView dose) =>
            dose.result.status == VaccinationStatus.upcoming,
      ),
      isTrue,
    );
    expect(
      upcoming.length +
          needsReview.length +
          overview.progress!.registradas +
          overview.doses
              .where(
                (VaccinationDoseView dose) =>
                    dose.result.status == VaccinationStatus.ageReached,
              )
              .length +
          overview.doses
              .where(
                (VaccinationDoseView dose) =>
                    dose.result.status == VaccinationStatus.intervalPending ||
                    dose.result.status == VaccinationStatus.intervalValidated,
              )
              .length,
      22,
    );
  });

  test('maps unknown, estimated and malformed stored dates safely', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2026, 1, 15),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'unknown',
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-srp-primera',
      datePrecision: 'estimated',
      administeredOn: '2027-01-15',
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-pneumo-primera',
      datePrecision: 'exact',
      administeredOn: '2026-02-31',
    );

    final VaccinationChildOverview overview = await loadOverview(
      createContainer(CalendarDate(2026, 12, 15)),
      fixture.child,
    );
    final VaccinationDoseView bcg = overview.doseById('sd-bcg-unica')!;
    expect(bcg.result.status, VaccinationStatus.completedNeedsReview);
    expect(bcg.result.reasons, <ReviewReason>[ReviewReason.recordDateUnknown]);

    final VaccinationDoseView srp = overview.doseById('sd-srp-primera')!;
    expect(srp.result.status, VaccinationStatus.completedNeedsReview);
    expect(srp.result.reasons, <ReviewReason>[ReviewReason.recordDateEstimated]);
    expect(srp.result.intervalReferenceDate, isNull);

    final VaccinationDoseView pneumo1 = overview.doseById('sd-pneumo-primera')!;
    expect(pneumo1.result.status, VaccinationStatus.completedNeedsReview);
    expect(
      pneumo1.result.reasons,
      <ReviewReason>[ReviewReason.recordDateUnknown],
    );
    expect(pneumo1.record, isNotNull);
    expect(pneumo1.record!.administeredOn, '2026-02-31');
  });

  test('children aged 60+ months get notice, no buckets or overview items, and keep records', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      dateOfBirth: DateTime(2020, 1, 1),
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2020-01-01',
      notes: 'Registro previo conservado.',
    );

    final VaccinationChildOverview overview = await loadOverview(
      createContainer(CalendarDate(2026, 12, 16)),
      fixture.child,
    );

    expect(overview.isOutsideChildCalendarScope, isTrue);
    expect(
      overview.scopeNoticeEs,
      'Este calendario cubre de 0 a 59 meses. '
      'La información de la fuente sigue disponible.',
    );
    expect(overview.progress, isNull);
    expect(overview.overviewItems, isEmpty);
    expect(overview.doses, hasLength(22));
    for (final VaccinationDoseView dose in overview.doses) {
      expect(dose.result.status, isNull);
      expect(dose.result.reasons, isEmpty);
    }
    final VaccinationDoseView bcg = overview.doseById('sd-bcg-unica')!;
    expect(bcg.record, isNotNull);
    expect(bcg.record!.administeredOn, '2020-01-01');
    expect(bcg.record!.notes, 'Registro previo conservado.');
    expect(overview.dosesForFilter(VaccinationCalendarFilter.all), hasLength(22));
    expect(
      overview.dosesForFilter(VaccinationCalendarFilter.upcoming),
      isEmpty,
    );
  });
}
