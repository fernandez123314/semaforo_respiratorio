import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/review_reason.dart';
import '../../domain/vaccination_dose_rule.dart';
import '../../domain/vaccination_status.dart';

/// Localized short label for one derived organizational status.
String vaccinationStatusLabel(
  AppLocalizations l10n,
  VaccinationStatus status,
) {
  return switch (status) {
    VaccinationStatus.insufficientInformation =>
      l10n.vaccinationStatusInsufficientInformation,
    VaccinationStatus.upcoming => l10n.vaccinationStatusUpcoming,
    VaccinationStatus.ageReached => l10n.vaccinationStatusAgeReached,
    VaccinationStatus.intervalPending => l10n.vaccinationStatusIntervalPending,
    VaccinationStatus.intervalValidated =>
      l10n.vaccinationStatusIntervalValidated,
    VaccinationStatus.requiresProfessionalReview =>
      l10n.vaccinationStatusRequiresProfessionalReview,
    VaccinationStatus.completed => l10n.vaccinationStatusCompleted,
    VaccinationStatus.completedNeedsReview =>
      l10n.vaccinationStatusCompletedNeedsReview,
  };
}

/// Approved explanatory copy for one derived organizational status.
String vaccinationStatusExplanation(
  AppLocalizations l10n,
  VaccinationStatus status,
) {
  return switch (status) {
    VaccinationStatus.insufficientInformation =>
      l10n.vaccinationInsufficientInformationExplanation,
    VaccinationStatus.upcoming => l10n.vaccinationUpcomingExplanation,
    VaccinationStatus.ageReached => l10n.vaccinationAgeReachedExplanation,
    VaccinationStatus.intervalPending =>
      l10n.vaccinationIntervalPendingExplanation,
    VaccinationStatus.intervalValidated =>
      l10n.vaccinationIntervalValidatedExplanation,
    VaccinationStatus.requiresProfessionalReview =>
      l10n.vaccinationRequiresProfessionalReviewExplanation,
    VaccinationStatus.completed => l10n.vaccinationCompletedExplanation,
    VaccinationStatus.completedNeedsReview =>
      l10n.vaccinationCompletedNeedsReviewExplanation,
  };
}

AppBadgeTone vaccinationStatusTone(VaccinationStatus status) {
  return switch (status) {
    VaccinationStatus.insufficientInformation => AppBadgeTone.neutral,
    VaccinationStatus.upcoming => AppBadgeTone.info,
    VaccinationStatus.ageReached => AppBadgeTone.primary,
    VaccinationStatus.intervalPending => AppBadgeTone.info,
    VaccinationStatus.intervalValidated => AppBadgeTone.primary,
    VaccinationStatus.requiresProfessionalReview => AppBadgeTone.warning,
    VaccinationStatus.completed => AppBadgeTone.success,
    VaccinationStatus.completedNeedsReview => AppBadgeTone.warning,
  };
}

IconData vaccinationStatusIcon(VaccinationStatus status) {
  return switch (status) {
    VaccinationStatus.insufficientInformation => Icons.info_outline_rounded,
    VaccinationStatus.upcoming => Icons.schedule_rounded,
    VaccinationStatus.ageReached => Icons.cake_outlined,
    VaccinationStatus.intervalPending => Icons.hourglass_bottom_rounded,
    VaccinationStatus.intervalValidated => Icons.hourglass_full_rounded,
    VaccinationStatus.requiresProfessionalReview =>
      Icons.fact_check_outlined,
    VaccinationStatus.completed => Icons.check_circle_outline_rounded,
    VaccinationStatus.completedNeedsReview => Icons.help_outline_rounded,
  };
}

/// Approved neutral user-facing text for each canonical review reason.
String reviewReasonText(AppLocalizations l10n, ReviewReason reason) {
  return switch (reason) {
    ReviewReason.dateOfBirthUnavailable =>
      l10n.vaccinationReasonDateOfBirthUnavailable,
    ReviewReason.scheduleDataUnavailable =>
      l10n.vaccinationReasonScheduleDataUnavailable,
    ReviewReason.recordDateUnknown => l10n.vaccinationReasonRecordDateUnknown,
    ReviewReason.recordDateEstimated =>
      l10n.vaccinationReasonRecordDateEstimated,
    ReviewReason.recordDateIncoherent =>
      l10n.vaccinationReasonRecordDateIncoherent,
    ReviewReason.recordIntervalBeforeOptimal =>
      l10n.vaccinationReasonRecordIntervalBeforeOptimal,
    ReviewReason.previousDoseNotDocumented =>
      l10n.vaccinationReasonPreviousDoseNotDocumented,
    ReviewReason.previousDoseDateUnknown =>
      l10n.vaccinationReasonPreviousDoseDateUnknown,
    ReviewReason.previousDoseDateEstimated =>
      l10n.vaccinationReasonPreviousDoseDateEstimated,
    ReviewReason.previousDoseDateIncoherent =>
      l10n.vaccinationReasonPreviousDoseDateIncoherent,
    ReviewReason.previousDoseSequenceNotDocumented =>
      l10n.vaccinationReasonPreviousDoseSequenceNotDocumented,
    ReviewReason.missingDoseSequence =>
      l10n.vaccinationReasonMissingDoseSequence,
    ReviewReason.productLimitUnverified =>
      l10n.vaccinationReasonProductLimitUnverified,
    ReviewReason.campaignRelationshipUnverified =>
      l10n.vaccinationReasonCampaignRelationshipUnverified,
    ReviewReason.coadministrationGuidanceUnverified =>
      l10n.vaccinationReasonCoadministrationGuidanceUnverified,
    ReviewReason.intervalAssignmentUnconfirmed =>
      l10n.vaccinationReasonIntervalAssignmentUnconfirmed,
  };
}

/// Organizational (never clinical) label for a stored block reason.
String doseBlockReasonText(AppLocalizations l10n, DoseBlockReason reason) {
  return switch (reason) {
    DoseBlockReason.none => l10n.vaccinationBlockNone,
    DoseBlockReason.missingDoseSequence =>
      l10n.vaccinationBlockMissingDoseSequence,
    DoseBlockReason.productLimitUnverified =>
      l10n.vaccinationBlockProductLimitUnverified,
    DoseBlockReason.campaignRelationshipUnverified =>
      l10n.vaccinationBlockCampaignRelationshipUnverified,
    DoseBlockReason.intervalAssignmentUnconfirmed =>
      l10n.vaccinationBlockIntervalAssignmentUnconfirmed,
    DoseBlockReason.coadministrationGuidanceUnverified =>
      l10n.vaccinationBlockCoadministrationGuidanceUnverified,
  };
}

/// Icon + text status badge that always carries the approved organizational
/// disclaimer ("Estado organizativo, no indicación clínica").
class VaccinationStatusBadge extends StatelessWidget {
  const VaccinationStatusBadge({
    required this.status,
    this.compact = false,
    super.key,
  });

  final VaccinationStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = context.l10n;
    final String label = vaccinationStatusLabel(l10n, status);
    final String note = l10n.vaccinationStatusOrganizationalNote;

    return Semantics(
      container: true,
      label: '$label. $note',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppBadge(
              label: label,
              icon: vaccinationStatusIcon(status),
              tone: vaccinationStatusTone(status),
            ),
            const SizedBox(height: 3),
            Text(
              note,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: compact ? 10 : null,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small helper row showing an organizational note with an icon.
class VaccinationNoteText extends StatelessWidget {
  const VaccinationNoteText({
    required this.message,
    this.title,
    this.icon = Icons.info_outline_rounded,
    super.key,
  });

  final String message;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 19, color: scheme.onSurfaceVariant),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (title != null) ...<Widget>[
                Text(
                  title!,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
