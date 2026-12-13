import '../../../core/utils/app_date_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/models/child_profile.dart';

String formatChildAge(
  DateTime dateOfBirth,
  AppLocalizations l10n, {
  DateTime? now,
}) {
  final DateTime today = AppDateUtils.dateOnly(now ?? DateTime.now());
  final DateTime birth = AppDateUtils.dateOnly(dateOfBirth);

  if (birth.isAfter(today)) {
    return l10n.ageDays(0);
  }

  final int days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(birth.year, birth.month, birth.day)).inDays;

  if (days < 31) {
    return l10n.ageDays(days);
  }

  int months = (today.year - birth.year) * 12 + today.month - birth.month;
  if (today.day < birth.day) {
    months--;
  }
  if (months < 1) {
    return l10n.ageDays(days);
  }
  if (months < 24) {
    return l10n.ageMonths(months);
  }

  final int years = months ~/ 12;
  final int remainingMonths = months % 12;
  if (remainingMonths == 0) {
    return l10n.ageYears(years);
  }
  return l10n.ageYearsMonths(years, remainingMonths);
}

String childSexLabel(AppLocalizations l10n, ChildSex sex) {
  return switch (sex) {
    ChildSex.female => l10n.childFormSexFemale,
    ChildSex.male => l10n.childFormSexMale,
    ChildSex.unspecified => l10n.childFormSexUnspecified,
  };
}
