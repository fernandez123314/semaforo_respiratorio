import '../../../core/utils/app_date_utils.dart';

enum PersonNameIssue { empty, tooShort, tooLong, invalidCharacters }

enum BirthDateIssue { empty, future, outOfRange }

enum MeasurementIssue { invalid }

const int maxChildNotesLength = 500;
const double maxBirthWeightKg = 15;
const double maxBirthHeightCm = 100;

final RegExp _personNamePattern = RegExp(
  r"^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' -]+$",
);

PersonNameIssue? validatePersonName(String? value) {
  final String trimmed = (value ?? '').trim();
  if (trimmed.isEmpty) {
    return PersonNameIssue.empty;
  }
  if (trimmed.length < 2) {
    return PersonNameIssue.tooShort;
  }
  if (trimmed.length > 60) {
    return PersonNameIssue.tooLong;
  }
  if (!_personNamePattern.hasMatch(trimmed)) {
    return PersonNameIssue.invalidCharacters;
  }
  return null;
}

BirthDateIssue? validateBirthDate(DateTime? value, {DateTime? now}) {
  if (value == null) {
    return BirthDateIssue.empty;
  }

  final DateTime today = AppDateUtils.dateOnly(now ?? DateTime.now());
  final DateTime birthDate = AppDateUtils.dateOnly(value);
  if (birthDate.isAfter(today)) {
    return BirthDateIssue.future;
  }

  final DateTime earliest = DateTime(
    today.year - 18,
    today.month,
    today.day,
  );
  if (birthDate.isBefore(earliest)) {
    return BirthDateIssue.outOfRange;
  }

  return null;
}

/// Parses Bolivian decimal input, accepting both comma and period.
double? parseMeasurement(String? value) {
  final String normalized = (value ?? '').trim().replaceAll(',', '.');
  if (normalized.isEmpty) {
    return null;
  }
  return double.tryParse(normalized);
}

MeasurementIssue? validateBirthWeight(String? value) {
  if ((value ?? '').trim().isEmpty) {
    return null;
  }
  final double? parsed = parseMeasurement(value);
  if (parsed == null || parsed <= 0 || parsed > maxBirthWeightKg) {
    return MeasurementIssue.invalid;
  }
  return null;
}

MeasurementIssue? validateBirthHeight(String? value) {
  if ((value ?? '').trim().isEmpty) {
    return null;
  }
  final double? parsed = parseMeasurement(value);
  if (parsed == null || parsed <= 0 || parsed > maxBirthHeightCm) {
    return MeasurementIssue.invalid;
  }
  return null;
}

bool notesExceedLimit(String? value) {
  return (value ?? '').trim().length > maxChildNotesLength;
}

/// Formats measurements with a comma decimal separator and no trailing zeros.
String formatMeasurement(double value) {
  final String fixed = value.toStringAsFixed(2);
  final String trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return trimmed.replaceAll('.', ',');
}
