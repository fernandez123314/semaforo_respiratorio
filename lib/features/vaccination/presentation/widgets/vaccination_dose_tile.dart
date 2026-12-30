import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../application/vaccination_view_models.dart';
import '../../domain/review_reason.dart';
import '../../domain/vaccination_status.dart';
import 'vaccination_status_badge.dart';

/// One operational dose row with exact source vaccine, dose and age text.
///
/// When [showStatus] is false, or the derived status is `null` (children
/// aged 60+ months), the row renders informational source text without any
/// calculated status badge.
class VaccinationDoseTile extends StatelessWidget {
  const VaccinationDoseTile({
    required this.dose,
    required this.onTap,
    this.showStatus = true,
    super.key,
  });

  final VaccinationDoseView dose;
  final VoidCallback onTap;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final VaccinationStatus? status = showStatus
        ? dose.result.status
        : null;
    final String? interval = dose.intervalTextSource?.trim();
    final bool showInterval = interval != null && interval.isNotEmpty;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      semanticLabel: '${dose.vaccineName}. ${dose.doseLabel}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  dose.vaccineName,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            dose.doseLabel,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            dose.ageTextSource,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          if (showInterval) ...<Widget>[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              interval,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
          if (status != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            VaccinationStatusBadge(status: status, compact: true),
          ],
          if (showStatus && dose.result.hasRuleWarning) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            for (final ReviewReason reason in dose.result.reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                child: VaccinationNoteText(
                  message: reviewReasonText(l10n, reason),
                  icon: Icons.warning_amber_rounded,
                ),
              ),
          ],
        ],
      ),
    );
  }
}
