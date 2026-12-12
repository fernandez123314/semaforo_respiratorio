import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_status_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../dashboard/presentation/widgets/safety_disclaimer_card.dart';

class TrafficLightPreviewScreen extends StatelessWidget {
  const TrafficLightPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            children: <Widget>[
              AppPageHeader(
                title: context.l10n.trafficTitle,
                subtitle: context.l10n.trafficSubtitle,
                onSettings: () => context.push(AppRoutes.settings),
                settingsTooltip: context.l10n.actionSettings,
              ),
              const SizedBox(height: AppSpacing.xl),
              const _PreviewNotice(),
              const SizedBox(height: AppSpacing.lg),
              _TrafficLevelCard(
                tone: AppBadgeTone.success,
                icon: Icons.shield_outlined,
                title: context.l10n.trafficGreenTitle,
                body: context.l10n.trafficGreenBody,
              ),
              const SizedBox(height: AppSpacing.sm),
              _TrafficLevelCard(
                tone: AppBadgeTone.warning,
                icon: Icons.visibility_outlined,
                title: context.l10n.trafficYellowTitle,
                body: context.l10n.trafficYellowBody,
              ),
              const SizedBox(height: AppSpacing.sm),
              _TrafficLevelCard(
                tone: AppBadgeTone.danger,
                icon: Icons.emergency_rounded,
                title: context.l10n.trafficRedTitle,
                body: context.l10n.trafficRedBody,
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(
                title: context.l10n.trafficActionTitle,
              ),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    _GuideStep(
                      number: '1',
                      title: context.l10n.trafficActionOneTitle,
                      body: context.l10n.trafficActionOneBody,
                    ),
                    Divider(
                      height: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.lg,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    _GuideStep(
                      number: '2',
                      title: context.l10n.trafficActionTwoTitle,
                      body: context.l10n.trafficActionTwoBody,
                    ),
                    Divider(
                      height: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.lg,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    _GuideStep(
                      number: '3',
                      title: context.l10n.trafficActionThreeTitle,
                      body: context.l10n.trafficActionThreeBody,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SafetyDisclaimerCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewNotice extends StatelessWidget {
  const _PreviewNotice();

  @override
  Widget build(BuildContext context) {
    final AppStatusColors status = context.statusColors;

    return AppCard(
      color: status.infoContainer,
      borderColor: status.info.withValues(alpha: 0.2),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: status.info.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(
              Icons.hourglass_top_rounded,
              size: 19,
              color: status.onInfoContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppBadge(
                  label: context.l10n.trafficPreviewBadge,
                  icon: Icons.science_outlined,
                  tone: AppBadgeTone.info,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.trafficPreviewNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: status.onInfoContainer,
                    height: 1.5,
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

class _TrafficLevelCard extends StatelessWidget {
  const _TrafficLevelCard({
    required this.tone,
    required this.icon,
    required this.title,
    required this.body,
  });

  final AppBadgeTone tone;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppStatusColors status = context.statusColors;
    final (Color accent, Color container, Color onContainer) =
        switch (tone) {
          AppBadgeTone.success => (
            status.success,
            status.successContainer,
            status.onSuccessContainer,
          ),
          AppBadgeTone.warning => (
            status.warning,
            status.warningContainer,
            status.onWarningContainer,
          ),
          AppBadgeTone.danger => (
            status.danger,
            status.dangerContainer,
            status.onDangerContainer,
          ),
          _ => (
            theme.colorScheme.primary,
            theme.colorScheme.primaryContainer,
            theme.colorScheme.onPrimaryContainer,
          ),
        };

    return AppCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: accent, width: 5)),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: container,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(icon, color: onContainer, size: 23),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  const _GuideStep({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              number,
              style: theme.textTheme.labelMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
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
