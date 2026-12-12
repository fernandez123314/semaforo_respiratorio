import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/illustrations/learning_illustration.dart';
import '../../dashboard/presentation/widgets/safety_disclaimer_card.dart';

class LearnHomeScreen extends StatelessWidget {
  const LearnHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<String> topics = <String>[
      context.l10n.learnTopicPneumonia,
      context.l10n.learnTopicInfections,
      context.l10n.learnTopicBreastfeeding,
      context.l10n.learnTopicHygiene,
      context.l10n.learnTopicVentilation,
      context.l10n.learnTopicVaccination,
      context.l10n.learnTopicDevelopment,
    ];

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
                title: context.l10n.learnTitle,
                subtitle: context.l10n.learnSubtitle,
                onSettings: () => context.push(AppRoutes.settings),
                settingsTooltip: context.l10n.actionSettings,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: LayoutBuilder(
                  builder:
                      (BuildContext context, BoxConstraints constraints) {
                        final bool wide = constraints.maxWidth >= 560;
                        final Widget illustration = ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: wide ? 230 : 300,
                          ),
                          child: LearningIllustration(
                            semanticLabel: context.l10n.learnIllustrationSemantics,
                          ),
                        );
                        final Widget content = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppBadge(
                              label: context.l10n.comingSoon,
                              icon: Icons.schedule_rounded,
                              tone: AppBadgeTone.warning,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              context.l10n.learnEmptyTitle,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              context.l10n.learnEmptyBody,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.55,
                                  ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.source_outlined,
                                  size: 16,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: Text(
                                    context.l10n.learnSourceNote,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.onSurfaceVariant,
                                          height: 1.45,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );

                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: <Widget>[
                              illustration,
                              const SizedBox(width: AppSpacing.xl),
                              Expanded(child: content),
                            ],
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Center(child: illustration),
                            const SizedBox(height: AppSpacing.md),
                            content,
                          ],
                        );
                      },
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(title: context.l10n.learnTopicsTitle),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final String topic in topics)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.outlineVariant,
                          ),
                        ),
                        child: Text(
                          topic,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: context.l10n.learnCta,
                onPressed: () => context.go(AppRoutes.trafficLight),
                variant: AppButtonVariant.secondary,
                icon: Icons.traffic_rounded,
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
