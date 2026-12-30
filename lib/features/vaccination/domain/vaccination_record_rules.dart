import '../data/models/child_vaccination_record.dart';
import 'calendar_date.dart';
import 'vaccination_status.dart';

/// Storage precision values approved for documented vaccination records.
enum VaccinationRecordDatePrecision {
  exact('exact'),
  estimated('estimated'),
  unknown('unknown');

  const VaccinationRecordDatePrecision(this.storageValue);

  final String storageValue;

  static VaccinationRecordDatePrecision? tryFromStorage(String? value) {
    for (final VaccinationRecordDatePrecision precision in values) {
      if (precision.storageValue == value) {
        return precision;
      }
    }
    return null;
  }
}

/// Supported origins for caregiver-entered or card-transcribed records.
enum VaccinationRecordOrigin {
  caregiver('caregiver'),
  physicalCard('physical_card');

  const VaccinationRecordOrigin(this.storageValue);

  final String storageValue;

  static VaccinationRecordOrigin? tryFromStorage(String? value) {
    for (final VaccinationRecordOrigin origin in values) {
      if (origin.storageValue == value) {
        return origin;
      }
    }
    return null;
  }
}

/// Stored verification is derived from origin; it is never freely chosen.
String verificationStatusForRecordOrigin(VaccinationRecordOrigin origin) {
  return origin == VaccinationRecordOrigin.physicalCard
      ? 'transcribed'
      : 'unverified';
}

const int maxVaccinationRecordNotesLength = 500;

String? normalizeVaccinationRecordText(String? value) {
  final String? trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

bool exceedsVaccinationRecordNotesLimit(String? value) {
  return (value ?? '').trim().length > maxVaccinationRecordNotesLength;
}

enum VaccinationRecordDateIssue { required, beforeDateOfBirth, afterToday }

/// Validates a record date against the child's birth date and injected today.
///
/// Unknown precision never requires a date. Exact and estimated precisions
/// require a calendar date inside `[dateOfBirth, today]`.
VaccinationRecordDateIssue? validateVaccinationRecordDate({
  required VaccinationRecordDatePrecision precision,
  required CalendarDate? date,
  required CalendarDate dateOfBirth,
  required CalendarDate today,
}) {
  if (precision == VaccinationRecordDatePrecision.unknown) {
    return null;
  }
  if (date == null) {
    return VaccinationRecordDateIssue.required;
  }
  if (date.isBefore(dateOfBirth)) {
    return VaccinationRecordDateIssue.beforeDateOfBirth;
  }
  if (date.isAfter(today)) {
    return VaccinationRecordDateIssue.afterToday;
  }
  return null;
}

/// App-scope rule: new records are restricted from 60 months onward.
///
/// Existing records remain visible, editable and deletable.
bool isNewVaccinationRecordRestricted({
  required DateTime dateOfBirth,
  required CalendarDate today,
}) {
  final CalendarDate birth = CalendarDate.fromDateTime(dateOfBirth);
  return today.isSameOrAfter(
    birth.addMonths(childCalendarScopeThresholdMonths),
  );
}

/// Chronological history order: known dates newest first, unknown dates last.
///
/// Ties fall back to `created_at DESC` and then `id DESC` for deterministic
/// output.
List<ChildVaccinationRecord> sortVaccinationRecordsForHistory(
  Iterable<ChildVaccinationRecord> records,
) {
  final List<ChildVaccinationRecord> sorted = records.toList();
  sorted.sort((ChildVaccinationRecord a, ChildVaccinationRecord b) {
    final CalendarDate? aDate = _sortableDate(a);
    final CalendarDate? bDate = _sortableDate(b);
    if (aDate != null && bDate != null) {
      final int byDate = bDate.compareTo(aDate);
      if (byDate != 0) {
        return byDate;
      }
    } else if (aDate != null) {
      return -1;
    } else if (bDate != null) {
      return 1;
    }

    final int byCreated = b.createdAt.compareTo(a.createdAt);
    if (byCreated != 0) {
      return byCreated;
    }
    return b.id.compareTo(a.id);
  });
  return List<ChildVaccinationRecord>.unmodifiable(sorted);
}

CalendarDate? _sortableDate(ChildVaccinationRecord record) {
  if (record.datePrecision == 'unknown') {
    return null;
  }
  final String? raw = record.administeredOn;
  if (raw == null) {
    return null;
  }
  return CalendarDate.tryParse(raw);
}

/// Parsed date for prefilling forms without ever inventing a value.
CalendarDate? recordCalendarDate(ChildVaccinationRecord record) {
  if (record.datePrecision == 'unknown') {
    return null;
  }
  final String? raw = record.administeredOn;
  return raw == null ? null : CalendarDate.tryParse(raw);
}
