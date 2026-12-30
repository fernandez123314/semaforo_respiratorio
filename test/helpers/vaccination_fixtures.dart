import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/schedule/vaccination_schedule_seeder.dart';

final DateTime _seedTimestamp = DateTime.utc(2026, 12, 14, 12);

class VaccinationFamilyFixture {
  const VaccinationFamilyFixture({
    required this.guardian,
    required this.child,
  });

  final Guardian guardian;
  final ChildProfile child;
}

Future<void> seedVaccinationSchedule(AppDatabase database) async {
  await VaccinationScheduleSeeder(database, now: _seedTimestamp).seed();
}

Future<Guardian> createFixtureGuardian(
  AppDatabase database, {
  String firstName = 'María',
  String lastName = 'Quispe',
}) {
  return GuardianRepository(
    database,
  ).createGuardian(GuardianDraft(firstName: firstName, lastName: lastName));
}

Future<ChildProfile> createFixtureChild(
  AppDatabase database, {
  required Guardian guardian,
  String firstName = 'Ana',
  String lastName = 'Quispe',
  DateTime? dateOfBirth,
  ChildSex sex = ChildSex.female,
}) {
  return ChildRepository(database).createChild(
    ChildProfileDraft(
      guardianId: guardian.id,
      firstName: firstName,
      lastName: lastName,
      dateOfBirth: dateOfBirth ?? DateTime(2026, 1, 15),
      sex: sex,
    ),
  );
}

Future<VaccinationFamilyFixture> createFamilyWithChild(
  AppDatabase database, {
  String guardianFirstName = 'María',
  String guardianLastName = 'Quispe',
  String childFirstName = 'Ana',
  String childLastName = 'Quispe',
  DateTime? dateOfBirth,
  ChildSex sex = ChildSex.female,
}) async {
  final Guardian guardian = await createFixtureGuardian(
    database,
    firstName: guardianFirstName,
    lastName: guardianLastName,
  );
  final ChildProfile child = await createFixtureChild(
    database,
    guardian: guardian,
    firstName: childFirstName,
    lastName: childLastName,
    dateOfBirth: dateOfBirth,
    sex: sex,
  );
  return VaccinationFamilyFixture(guardian: guardian, child: child);
}

Future<int> insertChildVaccinationRecord(
  AppDatabase database, {
  required int childId,
  required String scheduledDoseId,
  required String datePrecision,
  String? administeredOn,
  String? healthFacility,
  String? notes,
  String origin = 'caregiver',
  String verificationStatus = 'unverified',
}) async {
  final List<Map<String, Object?>> doseRows = await database.database.query(
    'scheduled_doses',
    columns: <String>['schedule_version_id', 'vaccine_id'],
    where: 'id = ?',
    whereArgs: <Object?>[scheduledDoseId],
    limit: 1,
  );
  final Map<String, Object?> dose = doseRows.single;
  const String timestamp = '2026-12-15T12:00:00.000';
  return database.database.insert('child_vaccination_records', <String, Object?>{
    'child_id': childId,
    'schedule_version_id': dose['schedule_version_id'],
    'scheduled_dose_id': scheduledDoseId,
    'vaccine_id': dose['vaccine_id'],
    'administered_on': administeredOn,
    'date_precision': datePrecision,
    'health_facility': healthFacility,
    'notes': notes,
    'origin': origin,
    'verification_status': verificationStatus,
    'created_at': timestamp,
    'updated_at': timestamp,
  });
}
