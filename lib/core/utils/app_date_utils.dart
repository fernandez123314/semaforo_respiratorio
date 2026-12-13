/// Date helpers shared by local models and presentation.
///
/// Dates of birth are stored as calendar dates, without a meaningful time or
/// timezone, so they are normalized before serialization.
abstract final class AppDateUtils {
  static DateTime dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  static String serializeDate(DateTime value) {
    return dateOnly(value).toIso8601String();
  }

  static DateTime parseDate(String value) {
    return dateOnly(DateTime.parse(value));
  }

  static String formatShortDate(DateTime value) {
    final String day = value.day.toString().padLeft(2, '0');
    final String month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}
