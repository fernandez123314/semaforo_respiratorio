import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../family/data/child_repository.dart';
import '../../family/data/models/child_profile.dart';
import '../data/models/child_vaccination_record.dart';
import '../data/models/vaccination_record_mutation.dart';
import '../data/vaccination_repository.dart';
import '../domain/calendar_date.dart';
import '../domain/vaccination_record_rules.dart';
import 'vaccination_providers.dart';

final Provider<VaccinationRecordController>
vaccinationRecordControllerProvider = Provider<VaccinationRecordController>((
  Ref ref,
) {
  return VaccinationRecordController(ref);
});

/// Coordinates record mutations with child-level business rules and provider
/// invalidation. Audit events are written by the repository in the same
/// transaction as each mutation.
class VaccinationRecordController {
  VaccinationRecordController(this._ref);

  final Ref _ref;

  Future<ChildVaccinationRecord> createRecord(
    VaccinationRecordDraft draft,
  ) async {
    final ChildProfile? child = await _getChild(draft.childId);
    if (child == null) {
      throw StateError('Child profile not found.');
    }
    final CalendarDate today = _ref.read(todayProvider);
    if (isNewVaccinationRecordRestricted(
      dateOfBirth: child.dateOfBirth,
      today: today,
    )) {
      throw const VaccinationRecordCreationRestrictedException();
    }
    _validateValues(
      child: child,
      precision: draft.datePrecision,
      administeredOn: draft.administeredOn,
      notes: draft.notes,
      today: today,
    );

    final VaccinationRepository repository = _ref.read(
      vaccinationRepositoryProvider,
    );
    final ChildVaccinationRecord saved = await repository.createRecord(draft);
    _invalidateChildData(draft.childId);
    return saved;
  }

  Future<ChildVaccinationRecord> updateRecord({
    required ChildVaccinationRecord existing,
    required VaccinationRecordUpdate update,
  }) async {
    final ChildProfile? child = await _getChild(existing.childId);
    if (child == null) {
      throw StateError('Child profile not found.');
    }
    final CalendarDate today = _ref.read(todayProvider);
    _validateValues(
      child: child,
      precision: update.datePrecision,
      administeredOn: update.administeredOn,
      notes: update.notes,
      today: today,
    );

    final VaccinationRepository repository = _ref.read(
      vaccinationRepositoryProvider,
    );
    final ChildVaccinationRecord saved = await repository.updateRecord(
      existing.id,
      update,
    );
    _invalidateChildData(existing.childId);
    return saved;
  }

  Future<void> deleteRecord(ChildVaccinationRecord existing) async {
    final VaccinationRepository repository = _ref.read(
      vaccinationRepositoryProvider,
    );
    await repository.deleteRecord(existing.id);
    _invalidateChildData(existing.childId);
  }

  Future<ChildProfile?> _getChild(int childId) {
    return ChildRepository(_ref.read(appDatabaseProvider)).getChild(childId);
  }

  void _validateValues({
    required ChildProfile child,
    required VaccinationRecordDatePrecision precision,
    required CalendarDate? administeredOn,
    required String? notes,
    required CalendarDate today,
  }) {
    final VaccinationRecordDateIssue? issue = validateVaccinationRecordDate(
      precision: precision,
      date: administeredOn,
      dateOfBirth: CalendarDate.fromDateTime(child.dateOfBirth),
      today: today,
    );
    if (issue != null) {
      throw ArgumentError('Invalid vaccination record date: $issue');
    }
    if (exceedsVaccinationRecordNotesLimit(notes)) {
      throw ArgumentError('Vaccination record notes exceed the maximum length.');
    }
  }

  void _invalidateChildData(int childId) {
    _ref.invalidate(childVaccinationRecordsProvider(childId));
    _ref.invalidate(vaccinationRecordEventsProvider(childId));
  }
}
