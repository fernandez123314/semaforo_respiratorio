import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/features/vaccination/domain/calendar_date.dart';

void main() {
  group('construction and validation', () {
    test('accepts a valid leap day', () {
      final CalendarDate date = CalendarDate(2024, 2, 29);

      expect(date.year, 2024);
      expect(date.month, 2);
      expect(date.day, 29);
      expect(date.daysInThisMonth, 29);
      expect(date.isLastDayOfMonth, isTrue);
    });

    test('rejects February 29 in a non-leap year', () {
      expect(() => CalendarDate(2023, 2, 29), throwsArgumentError);
      expect(() => CalendarDate(1900, 2, 29), throwsArgumentError);
    });

    test('handles century leap-year rules', () {
      expect(CalendarDate.isLeapYear(2000), isTrue);
      expect(CalendarDate.isLeapYear(1900), isFalse);
      expect(CalendarDate.isLeapYear(2024), isTrue);
      expect(CalendarDate.isLeapYear(2100), isFalse);
    });

    test('rejects out-of-range months and days', () {
      expect(() => CalendarDate(2024, 0, 1), throwsArgumentError);
      expect(() => CalendarDate(2024, 13, 1), throwsArgumentError);
      expect(() => CalendarDate(2024, 1, 0), throwsArgumentError);
      expect(() => CalendarDate(2024, 1, 32), throwsArgumentError);
      expect(() => CalendarDate(2024, 4, 31), throwsArgumentError);
      expect(() => CalendarDate(2024, 6, 31), throwsArgumentError);
    });

    test('rejects unsupported years', () {
      expect(() => CalendarDate(0, 1, 1), throwsArgumentError);
      expect(() => CalendarDate(10000, 1, 1), throwsArgumentError);
    });

    test('fromDateTime discards time and timezone offset', () {
      final CalendarDate date = CalendarDate.fromDateTime(
        DateTime.utc(2024, 2, 29, 23, 59, 59),
      );

      expect(date, CalendarDate(2024, 2, 29));
    });
  });

  group('addMonths', () {
    test('clamps month-end instead of rolling over', () {
      expect(CalendarDate(2023, 1, 31).addMonths(1), CalendarDate(2023, 2, 28));
      expect(CalendarDate(2024, 1, 31).addMonths(1), CalendarDate(2024, 2, 29));
      expect(CalendarDate(2023, 3, 31).addMonths(1), CalendarDate(2023, 4, 30));
      expect(CalendarDate(2024, 1, 31).addMonths(2), CalendarDate(2024, 3, 31));
    });

    test('crosses year boundaries without rollover', () {
      expect(
        CalendarDate(2026, 12, 31).addMonths(1),
        CalendarDate(2027, 1, 31),
      );
      expect(
        CalendarDate(2026, 12, 31).addMonths(2),
        CalendarDate(2027, 2, 28),
      );
      expect(
        CalendarDate(2024, 2, 29).addMonths(12),
        CalendarDate(2025, 2, 28),
      );
      expect(
        CalendarDate(2024, 2, 29).addMonths(48),
        CalendarDate(2028, 2, 29),
      );
    });

    test('adds the operational schedule intervals', () {
      final CalendarDate start = CalendarDate(2026, 1, 15);

      expect(start.addMonths(18), CalendarDate(2027, 7, 15));
      expect(start.addMonths(23), CalendarDate(2027, 12, 15));
      expect(start.addMonths(48), CalendarDate(2030, 1, 15));
      expect(start.addMonths(59), CalendarDate(2030, 12, 15));
    });

    test('supports zero and negative offsets', () {
      expect(CalendarDate(2026, 1, 31).addMonths(0), CalendarDate(2026, 1, 31));
      expect(
        CalendarDate(2026, 1, 31).addMonths(-1),
        CalendarDate(2025, 12, 31),
      );
      expect(
        CalendarDate(2024, 3, 31).addMonths(-1),
        CalendarDate(2024, 2, 29),
      );
    });

    test('rejects results outside the supported year range', () {
      expect(
        () => CalendarDate(9999, 12, 31).addMonths(1),
        throwsArgumentError,
      );
      expect(() => CalendarDate(1, 1, 1).addMonths(-1), throwsArgumentError);
    });
  });

  group('addYears', () {
    test('clamps leap day when the target year is not a leap year', () {
      expect(CalendarDate(2024, 2, 29).addYears(1), CalendarDate(2025, 2, 28));
      expect(CalendarDate(2024, 2, 29).addYears(4), CalendarDate(2028, 2, 29));
    });

    test('moves whole years without changing month or day', () {
      expect(CalendarDate(2022, 8, 3).addYears(2), CalendarDate(2024, 8, 3));
    });
  });

  group('comparison and equality', () {
    test('orders by year, month and day', () {
      final CalendarDate earlier = CalendarDate(2025, 12, 31);
      final CalendarDate later = CalendarDate(2026, 1, 1);

      expect(earlier.isBefore(later), isTrue);
      expect(later.isAfter(earlier), isTrue);
      expect(earlier.compareTo(later), lessThan(0));
      expect(later.compareTo(earlier), greaterThan(0));
    });

    test('supports inclusive boundaries and same-day checks', () {
      final CalendarDate date = CalendarDate(2026, 6, 15);

      expect(date.isSameOrBefore(date), isTrue);
      expect(date.isSameOrAfter(date), isTrue);
      expect(date.isBetweenInclusive(CalendarDate(2026, 6, 1), date), isTrue);
      expect(date.isBetweenInclusive(CalendarDate(2026, 6, 16), date), isFalse);
    });

    test('equality and hash codes are value based', () {
      expect(CalendarDate(2026, 6, 15), CalendarDate(2026, 6, 15));
      expect(
        CalendarDate(2026, 6, 15).hashCode,
        CalendarDate(2026, 6, 15).hashCode,
      );
      expect(CalendarDate(2026, 6, 15), isNot(CalendarDate(2026, 6, 16)));
    });
  });

  group('parsing and formatting', () {
    test('parses and formats ISO dates with zero padding', () {
      expect(CalendarDate.parse('2024-02-29'), CalendarDate(2024, 2, 29));
      expect(CalendarDate.parse('2024-01-05').toString(), '2024-01-05');
      expect(CalendarDate.parse('0001-01-01').toString(), '0001-01-01');
    });

    test('round-trips valid dates', () {
      final List<CalendarDate> dates = <CalendarDate>[
        CalendarDate(2022, 12, 31),
        CalendarDate(2024, 2, 29),
        CalendarDate(2026, 6, 15),
        CalendarDate(9999, 12, 31),
      ];

      for (final CalendarDate date in dates) {
        expect(CalendarDate.parse(date.toString()), date);
      }
    });

    test('rejects malformed and impossible dates', () {
      for (final String value in <String>[
        '',
        '2024-2-9',
        '2024/02/09',
        '2024-02-09T00:00:00',
        '2023-02-29',
        '2024-13-01',
        '2024-04-31',
      ]) {
        expect(
          () => CalendarDate.parse(value),
          throwsFormatException,
          reason: value,
        );
      }
    });

    test('tryParse returns null instead of throwing', () {
      expect(CalendarDate.tryParse('2024-02-29'), CalendarDate(2024, 2, 29));
      expect(CalendarDate.tryParse('2023-02-29'), isNull);
      expect(CalendarDate.tryParse('not a date'), isNull);
    });
  });

  group('determinism', () {
    test('repeated arithmetic produces identical values', () {
      final CalendarDate start = CalendarDate(2024, 1, 31);

      final CalendarDate first = start.addMonths(1).addMonths(18);
      final CalendarDate second = start.addMonths(1).addMonths(18);

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(start, CalendarDate(2024, 1, 31));
    });
  });
}
