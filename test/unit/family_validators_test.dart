import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/features/family/domain/family_validators.dart';

void main() {
  group('person name validation', () {
    test('rejects empty and missing values', () {
      expect(validatePersonName(null), PersonNameIssue.empty);
      expect(validatePersonName('   '), PersonNameIssue.empty);
    });

    test('rejects very short values', () {
      expect(validatePersonName('A'), PersonNameIssue.tooShort);
    });

    test('rejects digits and symbols', () {
      expect(validatePersonName('Ana123'), PersonNameIssue.invalidCharacters);
      expect(validatePersonName('Ana@'), PersonNameIssue.invalidCharacters);
    });

    test('rejects excessively long values', () {
      expect(validatePersonName('A' * 61), PersonNameIssue.tooLong);
    });

    test('accepts Spanish names with spaces, accents, and hyphens', () {
      expect(validatePersonName('María José'), isNull);
      expect(validatePersonName("O'Connor"), isNull);
      expect(validatePersonName('Jean-Luc'), isNull);
      expect(validatePersonName('Ñusta'), isNull);
    });
  });

  group('birth date validation', () {
    final DateTime now = DateTime(2026, 6, 15);

    test('requires a date', () {
      expect(validateBirthDate(null, now: now), BirthDateIssue.empty);
    });

    test('rejects future dates', () {
      expect(
        validateBirthDate(DateTime(2026, 6, 16), now: now),
        BirthDateIssue.future,
      );
    });

    test('accepts today', () {
      expect(validateBirthDate(DateTime(2026, 6, 15), now: now), isNull);
    });

    test('accepts a recent child date', () {
      expect(validateBirthDate(DateTime(2021, 3, 8), now: now), isNull);
    });

    test('rejects implausible historical dates', () {
      expect(
        validateBirthDate(DateTime(2000, 1, 1), now: now),
        BirthDateIssue.outOfRange,
      );
    });
  });

  group('measurement validation', () {
    test('accepts empty optional values', () {
      expect(validateBirthWeight(''), isNull);
      expect(validateBirthWeight(null), isNull);
      expect(validateBirthHeight(''), isNull);
    });

    test('accepts comma and period decimals', () {
      expect(validateBirthWeight('3,25'), isNull);
      expect(validateBirthWeight('3.25'), isNull);
      expect(parseMeasurement('3,25'), 3.25);
      expect(parseMeasurement('3.25'), 3.25);
    });

    test('rejects non-positive and implausible weights', () {
      expect(validateBirthWeight('0'), MeasurementIssue.invalid);
      expect(validateBirthWeight('-2'), MeasurementIssue.invalid);
      expect(validateBirthWeight('16'), MeasurementIssue.invalid);
      expect(validateBirthWeight('abc'), MeasurementIssue.invalid);
    });

    test('rejects non-positive and implausible heights', () {
      expect(validateBirthHeight('0'), MeasurementIssue.invalid);
      expect(validateBirthHeight('101'), MeasurementIssue.invalid);
      expect(validateBirthHeight('muy alto'), MeasurementIssue.invalid);
      expect(validateBirthHeight('49'), isNull);
    });

    test('formats measurements for Bolivian input', () {
      expect(formatMeasurement(3.25), '3,25');
      expect(formatMeasurement(3.2), '3,2');
      expect(formatMeasurement(49), '49');
    });
  });

  test('notes respect the 500 character limit', () {
    expect(notesExceedLimit('a' * 500), isFalse);
    expect(notesExceedLimit('a' * 501), isTrue);
  });
}
