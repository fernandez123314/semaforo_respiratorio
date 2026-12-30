/// A date without time-of-day or timezone.
///
/// Vaccination ages and intervals are calendar arithmetic, never elapsed
/// milliseconds. This value object keeps that arithmetic deterministic:
///
/// * No dependency on `DateTime.now()`. Callers inject "today".
/// * No time-of-day component.
/// * Month arithmetic clamps to the last valid day instead of overflowing into
///   the next month (for example `2023-01-31 + 1 month = 2023-02-28`).
/// * Leap years follow the Gregorian rule used by the source material.
class CalendarDate implements Comparable<CalendarDate> {
  /// Creates a validated calendar date.
  ///
  /// Throws [ArgumentError] when [year], [month] or [day] is out of range or
  /// the day does not exist in that month.
  CalendarDate(int year, int month, int day)
    : year = _checkYear(year),
      month = _checkMonth(month),
      day = _checkDay(year, month, day);

  /// Creates a date from a [DateTime], discarding time and timezone offsets.
  factory CalendarDate.fromDateTime(DateTime dateTime) =>
      CalendarDate(dateTime.year, dateTime.month, dateTime.day);

  /// Parses an ISO-8601 calendar date in `YYYY-MM-DD` form.
  ///
  /// Throws [FormatException] when the text is malformed or the date does not
  /// exist (for example `2023-02-29`).
  factory CalendarDate.parse(String value) {
    final RegExpMatch? match = _isoDatePattern.firstMatch(value);
    if (match == null) {
      throw FormatException('Expected a date in YYYY-MM-DD format.', value);
    }

    final int year = int.parse(match.group(1)!);
    final int month = int.parse(match.group(2)!);
    final int day = int.parse(match.group(3)!);

    try {
      return CalendarDate(year, month, day);
    } on ArgumentError {
      throw FormatException('Invalid calendar date.', value);
    }
  }

  /// Parses [value] or returns `null` instead of throwing.
  static CalendarDate? tryParse(String value) {
    try {
      return CalendarDate.parse(value);
    } on FormatException {
      return null;
    }
  }

  static final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static const List<int> _daysPerMonth = <int>[
    31,
    28,
    31,
    30,
    31,
    30,
    31,
    31,
    30,
    31,
    30,
    31,
  ];

  static const int _minYear = 1;
  static const int _maxYear = 9999;

  final int year;
  final int month;
  final int day;

  /// Whether [year] is a Gregorian leap year.
  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

  /// Number of days in [month] of [year].
  ///
  /// Throws [ArgumentError] when [year] or [month] is out of range.
  static int daysInMonth(int year, int month) {
    _checkYear(year);
    _checkMonth(month);
    if (month == 2 && isLeapYear(year)) {
      return 29;
    }
    return _daysPerMonth[month - 1];
  }

  /// Number of days in this date's month.
  int get daysInThisMonth => daysInMonth(year, month);

  /// Whether this date is the last day of its month.
  bool get isLastDayOfMonth => day == daysInThisMonth;

  /// Adds calendar [months], clamping the day to the target month's length.
  ///
  /// Negative values subtract months. The result is always validated, so an
  /// out-of-range year throws [ArgumentError].
  CalendarDate addMonths(int months) {
    final int totalMonths = year * 12 + (month - 1) + months;
    final int targetYear = _floorDiv(totalMonths, 12);
    final int targetMonth = totalMonths - targetYear * 12 + 1;
    final int targetDay = day > daysInMonth(targetYear, targetMonth)
        ? daysInMonth(targetYear, targetMonth)
        : day;
    return CalendarDate(targetYear, targetMonth, targetDay);
  }

  /// Adds calendar [years], clamping February 29 to February 28 when needed.
  CalendarDate addYears(int years) => addMonths(years * 12);

  bool isBefore(CalendarDate other) => compareTo(other) < 0;

  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  bool isSameOrBefore(CalendarDate other) => compareTo(other) <= 0;

  bool isSameOrAfter(CalendarDate other) => compareTo(other) >= 0;

  /// Whether this date falls inside `[start, end]`, both inclusive.
  bool isBetweenInclusive(CalendarDate start, CalendarDate end) =>
      isSameOrAfter(start) && isSameOrBefore(end);

  @override
  int compareTo(CalendarDate other) {
    if (year != other.year) {
      return year.compareTo(other.year);
    }
    if (month != other.month) {
      return month.compareTo(other.month);
    }
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CalendarDate &&
          year == other.year &&
          month == other.month &&
          day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// ISO-8601 `YYYY-MM-DD` representation, safe for SQLite `TEXT` columns.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  static int _checkYear(int year) {
    if (year < _minYear || year > _maxYear) {
      throw ArgumentError.value(
        year,
        'year',
        'must be between $_minYear and $_maxYear',
      );
    }
    return year;
  }

  static int _checkMonth(int month) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be between 1 and 12');
    }
    return month;
  }

  static int _checkDay(int year, int month, int day) {
    final int maximum = daysInMonth(year, month);
    if (day < 1 || day > maximum) {
      throw ArgumentError.value(
        day,
        'day',
        'must be between 1 and $maximum for $year-$month',
      );
    }
    return day;
  }

  /// Floor division that also works for negative totals.
  static int _floorDiv(int dividend, int divisor) =>
      (dividend - (dividend % divisor)) ~/ divisor;
}
