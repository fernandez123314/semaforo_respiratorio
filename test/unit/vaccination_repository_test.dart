import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/child_vaccination_record.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/dose_dependency.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/schedule_version.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/scheduled_dose.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/source_table_row.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccine.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_schedule_repository.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late VaccinationScheduleRepository scheduleRepository;
  late VaccinationRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    await seedVaccinationSchedule(database);
    scheduleRepository = VaccinationScheduleRepository(database);
    repository = VaccinationRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('reads active and announced versions without mutating them', () async {
    final ScheduleVersion? active = await scheduleRepository.getActiveVersion();
    expect(active, isNotNull);
    expect(active!.id, 'bo-pai-2022');
    expect(active.isActive, isTrue);
    expect(active.verificationStatus, 'verified_transcription');
    expect(active.title, contains('Manual Técnico'));
    expect(active.issuer, contains('Ministerio de Salud y Deportes'));
    expect(active.edition, '3.ª');
    expect(active.publicationYear, 2022);
    expect(active.regulatoryReference, contains('R.M. N.º 0042'));
    expect(active.sourceDocumentPath, 'docs/phase3/Manual_Tecnico_Pai_2022.pdf');

    final List<ScheduleVersion> versions =
        await scheduleRepository.listVersions();
    expect(versions, hasLength(2));
    expect(versions.first.id, 'bo-pai-2022');
    expect(versions.last.id, 'bo-pai-2027-announced');

    final ScheduleVersion? announced = await scheduleRepository.getVersion(
      'bo-pai-2027-announced',
    );
    expect(announced, isNotNull);
    expect(announced!.isActive, isFalse);
    expect(announced.verificationStatus, 'announced_not_effective');
    expect(announced.effectiveFrom, isNull);
    expect(announced.effectiveTo, isNull);

    final ScheduleVersion? missing = await scheduleRepository.getVersion(
      'no-existe',
    );
    expect(missing, isNull);
  });

  test('reads vaccines, 35 source rows, 22 doses and 6 dependencies', () async {
    final List<Vaccine> vaccines = await scheduleRepository.listVaccines();
    expect(vaccines, hasLength(15));
    expect(vaccines.first.id, 'bcg');
    expect(vaccines.first.nameSource, 'BCG');
    expect(vaccines.first.inChildCatalog, isTrue);
    expect(vaccines.last.id, 'anti_covid19');
    expect(vaccines.last.inChildCatalog, isFalse);
    expect(
      vaccines.map((Vaccine vaccine) => vaccine.sortOrder).toList(),
      List<int>.generate(15, (int index) => index + 1),
    );

    final List<SourceTableRow> sourceRows = await scheduleRepository
        .listSourceRows('bo-pai-2022');
    expect(sourceRows, hasLength(35));
    expect(
      sourceRows.map((SourceTableRow row) => row.sourceRowIndex).toList(),
      List<int>.generate(35, (int index) => index + 1),
    );
    expect(
      sourceRows.where((SourceTableRow row) => row.inChildCalendar),
      hasLength(22),
    );
    expect(
      sourceRows.where((SourceTableRow row) => !row.inChildCalendar),
      hasLength(13),
    );

    final SourceTableRow bcg = sourceRows.first;
    expect(bcg.id, 'src-bcg-unica');
    expect(bcg.sourcePage, 53);
    expect(bcg.vaccineId, 'bcg');
    expect(bcg.vaccineNameSource, 'BCG');
    expect(bcg.doseLabelSource, 'Única');
    expect(bcg.ageTextSource, 'Recién nacido');
    expect(bcg.considerationsTextSource, contains('11 meses, 29 días'));
    expect(bcg.transcriptionStatus, 'verified_against_pdf');

    final Set<String> childVaccineIds = sourceRows
        .where((SourceTableRow row) => row.inChildCalendar)
        .map((SourceTableRow row) => row.vaccineId)
        .toSet();
    expect(childVaccineIds, hasLength(9));
    expect(childVaccineIds, containsAll(<String>['antipolio_ipv', 'antipolio_opv']));

    final List<ScheduledDose> doses = await scheduleRepository
        .listScheduledDoses('bo-pai-2022');
    expect(doses, hasLength(22));
    expect(
      doses.map((ScheduledDose dose) => dose.displayOrder).toList(),
      List<int>.generate(22, (int index) => index + 1),
    );
    expect(doses.first.id, 'sd-bcg-unica');
    expect(doses.last.id, 'sd-yf-unica');
    expect(
      doses.where((ScheduledDose dose) => !dose.catchUpSupported),
      hasLength(22),
    );
    expect(
      doses.where((ScheduledDose dose) => !dose.overdueSupported),
      hasLength(22),
    );
    expect(
      doses.where(
        (ScheduledDose dose) => dose.upperBoundReviewTriggerMonths == null,
      ),
      hasLength(22),
    );

    int ageOnly = 0;
    int ageAndInterval = 0;
    int displayOnly = 0;
    for (final ScheduledDose dose in doses) {
      switch (dose.calculationPermission) {
        case 'age_only':
          ageOnly++;
        case 'age_and_interval':
          ageAndInterval++;
        case 'display_only':
          displayOnly++;
      }
      if (dose.calculationPermission == 'display_only') {
        expect(
          dose.calculationBlockReason,
          isNot('none'),
          reason: '${dose.id} must keep an explicit organizational block',
        );
      } else {
        expect(dose.calculationBlockReason, 'none');
      }
    }
    expect(ageOnly, 4);
    expect(ageAndInterval, 6);
    expect(displayOnly, 12);

    final List<DoseDependency> dependencies = await scheduleRepository
        .listDoseDependenciesForVersion('bo-pai-2022');
    expect(dependencies, hasLength(6));
    expect(
      await scheduleRepository.listDoseDependencies(),
      hasLength(6),
    );
    expect(
      dependencies.map((DoseDependency edge) => edge.doseId).toSet(),
      <String>{
        'sd-penta-segunda',
        'sd-penta-tercera',
        'sd-penta-cuarta',
        'sd-penta-quinta',
        'sd-pneumo-segunda',
        'sd-pneumo-tercera',
      },
    );
    final DoseDependency penta2 = dependencies.singleWhere(
      (DoseDependency edge) => edge.doseId == 'sd-penta-segunda',
    );
    expect(penta2.dependsOnDoseId, 'sd-penta-primera');
    expect(penta2.intervalMonths, 2);
    expect(penta2.intervalTextSource, 'A los 2 meses de la 1ra.');
    expect(penta2.intervalAssignment, 'literal_same_row');

    expect(
      await scheduleRepository.listSourceRows('bo-pai-2027-announced'),
      isEmpty,
    );
    expect(
      await scheduleRepository.listScheduledDoses('bo-pai-2027-announced'),
      isEmpty,
    );
  });

  test('reads child vaccination records scoped to one child', () async {
    final VaccinationFamilyFixture fixture = await createFamilyWithChild(
      database,
      childFirstName: 'Ana',
    );
    final ChildProfile otherChild = await createFixtureChild(
      database,
      guardian: fixture.guardian,
      firstName: 'Luis',
      dateOfBirth: DateTime(2026, 2, 1),
      sex: ChildSex.male,
    );

    final int bcgRecordId = await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'exact',
      administeredOn: '2026-01-15',
      healthFacility: 'Centro de Salud Central',
      notes: 'Carné físico revisado.',
      origin: 'physical_card',
      verificationStatus: 'transcribed',
    );
    await insertChildVaccinationRecord(
      database,
      childId: fixture.child.id,
      scheduledDoseId: 'sd-penta-primera',
      datePrecision: 'unknown',
    );
    await insertChildVaccinationRecord(
      database,
      childId: otherChild.id,
      scheduledDoseId: 'sd-bcg-unica',
      datePrecision: 'estimated',
      administeredOn: '2026-02-02',
    );

    final List<ChildVaccinationRecord> records = await repository
        .listRecordsForChild(fixture.child.id);
    expect(records, hasLength(2));
    final ChildVaccinationRecord bcg = records.first;
    expect(bcg.id, bcgRecordId);
    expect(bcg.childId, fixture.child.id);
    expect(bcg.scheduleVersionId, 'bo-pai-2022');
    expect(bcg.scheduledDoseId, 'sd-bcg-unica');
    expect(bcg.vaccineId, 'bcg');
    expect(bcg.administeredOn, '2026-01-15');
    expect(bcg.datePrecision, 'exact');
    expect(bcg.healthFacility, 'Centro de Salud Central');
    expect(bcg.notes, 'Carné físico revisado.');
    expect(bcg.origin, 'physical_card');
    expect(bcg.verificationStatus, 'transcribed');

    final ChildVaccinationRecord unknown = records.last;
    expect(unknown.scheduledDoseId, 'sd-penta-primera');
    expect(unknown.datePrecision, 'unknown');
    expect(unknown.administeredOn, isNull);

    final ChildVaccinationRecord? lookedUp = await repository
        .getRecordForDose(fixture.child.id, 'sd-bcg-unica');
    expect(lookedUp?.id, bcgRecordId);
    expect(
      await repository.getRecordForDose(fixture.child.id, 'sd-srp-primera'),
      isNull,
    );
    final List<ChildVaccinationRecord> otherRecords = await repository
        .listRecordsForChild(otherChild.id);
    expect(otherRecords, hasLength(1));
    expect(otherRecords.single.datePrecision, 'estimated');
  });
}
