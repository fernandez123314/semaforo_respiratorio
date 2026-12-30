import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../data/models/child_vaccination_record.dart';
import '../data/models/dose_dependency.dart';
import '../data/models/schedule_version.dart';
import '../data/models/scheduled_dose.dart';
import '../data/models/source_table_row.dart';
import '../data/models/vaccination_record_mutation.dart';
import '../data/models/vaccine.dart';
import '../data/vaccination_repository.dart';
import '../data/vaccination_schedule_repository.dart';
import '../domain/calendar_date.dart';
import 'vaccination_view_models.dart';

/// Injectable reference date for deterministic vaccination derivations.
final Provider<CalendarDate> todayProvider = Provider<CalendarDate>((ref) {
  return CalendarDate.fromDateTime(DateTime.now());
});

final Provider<VaccinationScheduleRepository>
vaccinationScheduleRepositoryProvider = Provider<VaccinationScheduleRepository>(
  (ref) => VaccinationScheduleRepository(ref.watch(appDatabaseProvider)),
);

final Provider<VaccinationRepository> vaccinationRepositoryProvider =
    Provider<VaccinationRepository>(
      (ref) => VaccinationRepository(ref.watch(appDatabaseProvider)),
    );

/// Loads the active schedule version, all version metadata, source rows,
/// operational doses and dependency edges in one deterministic snapshot.
final FutureProvider<VaccinationScheduleData> vaccinationScheduleProvider =
    FutureProvider<VaccinationScheduleData>((ref) async {
      final VaccinationScheduleRepository repository = ref.watch(
        vaccinationScheduleRepositoryProvider,
      );
      final ScheduleVersion? activeVersion = await repository.getActiveVersion();
      if (activeVersion == null) {
        throw StateError('No active vaccination schedule version is seeded.');
      }
      final List<ScheduleVersion> versions = await repository.listVersions();
      final List<Vaccine> vaccines = await repository.listVaccines();
      final List<SourceTableRow> sourceRows = await repository.listSourceRows(
        activeVersion.id,
      );
      final List<ScheduledDose> doses = await repository.listScheduledDoses(
        activeVersion.id,
      );
      final List<DoseDependency> dependencies = await repository
          .listDoseDependenciesForVersion(activeVersion.id);
      return VaccinationScheduleData(
        versions: versions,
        activeVersion: activeVersion,
        vaccines: vaccines,
        sourceRows: sourceRows,
        doses: doses,
        dependencies: dependencies,
      );
    });

final childVaccinationRecordsProvider =
    FutureProvider.family<List<ChildVaccinationRecord>, int>((
      ref,
      int childId,
    ) {
      return ref.watch(vaccinationRepositoryProvider).listRecordsForChild(
        childId,
      );
    });

/// Internal audit events for tests and diagnostics; CP6 has no audit screen.
final vaccinationRecordEventsProvider =
    FutureProvider.family<List<VaccinationRecordEvent>, int>((
      ref,
      int childId,
    ) {
      return ref
          .watch(vaccinationRepositoryProvider)
          .listEventsForChild(childId);
    });

final vaccinationChildOverviewProvider =
    FutureProvider.family<VaccinationChildOverview, VaccinationChildQuery>((
      ref,
      VaccinationChildQuery query,
    ) async {
      final VaccinationScheduleData schedule = await ref.watch(
        vaccinationScheduleProvider.future,
      );
      final List<ChildVaccinationRecord> records = await ref.watch(
        childVaccinationRecordsProvider(query.childId).future,
      );
      final CalendarDate today = ref.watch(todayProvider);
      return buildVaccinationChildOverview(
        childId: query.childId,
        dateOfBirth: query.dateOfBirth,
        schedule: schedule,
        records: records,
        today: today,
      );
    });
