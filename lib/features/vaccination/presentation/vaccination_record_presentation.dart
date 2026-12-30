import '../../../core/utils/app_date_utils.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/models/child_vaccination_record.dart';

String vaccinationRecordDateText(
  AppLocalizations l10n,
  ChildVaccinationRecord record,
) {
  final String? raw = record.administeredOn;
  final DateTime? parsed = raw == null ? null : DateTime.tryParse(raw);
  final String formatted = parsed == null
      ? (raw ?? l10n.vaccinationNoValue)
      : AppDateUtils.formatShortDate(parsed);
  return switch (record.datePrecision) {
    'exact' => l10n.vaccinationRecordDateExact(formatted),
    'estimated' => l10n.vaccinationRecordDateEstimated(formatted),
    _ => l10n.vaccinationRecordDateUnknown,
  };
}

String vaccinationRecordPrecisionText(
  AppLocalizations l10n,
  String rawPrecision,
) {
  return switch (rawPrecision) {
    'exact' => l10n.vaccinationRecordPrecisionExact,
    'estimated' => l10n.vaccinationRecordPrecisionEstimated,
    'unknown' => l10n.vaccinationRecordPrecisionUnknown,
    _ => l10n.vaccinationRecordOriginUnknown,
  };
}

String vaccinationRecordOriginText(AppLocalizations l10n, String rawOrigin) {
  return switch (rawOrigin) {
    'caregiver' => l10n.vaccinationRecordOriginCaregiver,
    'physical_card' => l10n.vaccinationRecordOriginPhysicalCard,
    _ => l10n.vaccinationRecordOriginUnknown,
  };
}
