import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'widgets/vaccination_child_header.dart';

class ProfessionalReviewScreen extends StatelessWidget {
  const ProfessionalReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.vaccination);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: goBack,
          tooltip: l10n.semanticsBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          l10n.vaccinationReviewTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: VaccinationPageBody(
        children: <Widget>[
          AppCard(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              l10n.vaccinationReviewIntro,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ReviewGuidanceCard(
            icon: Icons.help_outline_rounded,
            title: l10n.vaccinationReviewWhyTitle,
            body: l10n.vaccinationReviewWhyBody,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ReviewGuidanceCard(
            icon: Icons.badge_outlined,
            title: l10n.vaccinationReviewBringTitle,
            body: l10n.vaccinationReviewBringBody,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ReviewGuidanceCard(
            icon: Icons.local_hospital_outlined,
            title: l10n.vaccinationReviewWhereTitle,
            body: l10n.vaccinationReviewWhereBody,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ReviewGuidanceCard(
            icon: Icons.block_rounded,
            title: l10n.vaccinationReviewDoesNotTitle,
            body: l10n.vaccinationReviewDoesNotBody,
          ),
        ],
      ),
    );
  }
}

class _ReviewGuidanceCard extends StatelessWidget {
  const _ReviewGuidanceCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 21, color: scheme.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
