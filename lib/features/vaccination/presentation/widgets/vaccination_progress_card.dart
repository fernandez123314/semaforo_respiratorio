import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/vaccination_progress.dart';

/// Approved five-bucket progress summary card.
///
/// No percentages, progress bars or protection indicators are rendered.
/// Children aged 60 months or older receive no progress summary at all, so
/// this widget is only built for an in-scope summary.
class VaccinationProgressCard extends StatelessWidget {
  const VaccinationProgressCard({required this.summary, super.key});

  final VaccinationProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.vaccinationOverviewProgressTitle,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.vaccinationOverviewProgressSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final VaccinationProgressBucket bucket
              in VaccinationProgressBucket.values)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _ProgressBucketRow(
                label: _bucketLabel(l10n, bucket),
                count: summary.countFor(bucket),
              ),
            ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.vaccinationWarningSubset(summary.masAdelanteConAviso),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.vaccinationProgressDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  String _bucketLabel(
    AppLocalizations l10n,
    VaccinationProgressBucket bucket,
  ) {
    return switch (bucket) {
      VaccinationProgressBucket.registradas =>
        l10n.vaccinationBucketRegistradas,
      VaccinationProgressBucket.masAdelante =>
        l10n.vaccinationBucketMasAdelante,
      VaccinationProgressBucket.edadAlcanzada =>
        l10n.vaccinationBucketEdadAlcanzada,
      VaccinationProgressBucket.intervaloOptimo =>
        l10n.vaccinationBucketIntervaloOptimo,
      VaccinationProgressBucket.conRevision =>
        l10n.vaccinationBucketConRevision,
    };
  }
}

class _ProgressBucketRow extends StatelessWidget {
  const _ProgressBucketRow({required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: theme.textTheme.bodyMedium),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$count',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}
