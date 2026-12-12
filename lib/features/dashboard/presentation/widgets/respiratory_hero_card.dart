import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/illustrations/semaphore_illustration.dart';
import '../../../../l10n/generated/app_localizations.dart';

class RespiratoryHeroCard extends StatelessWidget {
  const RespiratoryHeroCard({required this.onExplore, super.key});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool showArt = constraints.maxWidth >= 340;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.xxl),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[AppColors.teal600, AppColors.teal900],
            ),
            boxShadow: AppShadows.lifted,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: <Widget>[
              Positioned(
                right: showArt ? -14 : -52,
                top: -18,
                width: showArt ? 196 : 150,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: showArt ? 0.32 : 0.14,
                      child: SemaphoreIllustration(
                        semanticLabel: '',
                        showBackdrop: false,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.dashboardSemaphoreEyebrow,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: AppColors.sand50.withValues(alpha: 0.72),
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Text(
                        l10n.dashboardSemaphoreTitle,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: AppColors.sand50,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: Text(
                        l10n.dashboardSemaphoreBody,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.sand50.withValues(alpha: 0.8),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: l10n.dashboardSemaphoreCta,
                      onPressed: onExplore,
                      variant: AppButtonVariant.inverse,
                      icon: Icons.arrow_forward_rounded,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      height: 1,
                      color: AppColors.sand50.withValues(alpha: 0.14),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        _LevelLabel(
                          color: AppColors.darkSuccess,
                          label: l10n.dashboardSemaphoreGreen,
                        ),
                        _LevelLabel(
                          color: AppColors.darkWarning,
                          label: l10n.dashboardSemaphoreYellow,
                        ),
                        _LevelLabel(
                          color: AppColors.darkDanger,
                          label: l10n.dashboardSemaphoreRed,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LevelLabel extends StatelessWidget {
  const _LevelLabel({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.sand50.withValues(alpha: 0.82),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
