import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../family/application/family_controller.dart';
import '../../../family/application/family_state.dart';
import '../../../family/data/models/child_profile.dart';
import '../../../family/domain/child_presentation.dart';
import '../../../family/presentation/widgets/child_avatar.dart';

class DashboardFamilyCard extends ConsumerWidget {
  const DashboardFamilyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<FamilyState> family = ref.watch(familyControllerProvider);

    return family.when(
      loading: () => const _DashboardFamilyLoadingCard(),
      error: (Object error, StackTrace stackTrace) {
        return _DashboardFamilyErrorCard(
          onRetry: () {
            ref.read(familyControllerProvider.notifier).refresh();
          },
        );
      },
      data: (FamilyState state) {
        final ChildProfile? child = state.activeChild;
        if (child == null) {
          return _DashboardFamilyEmptyCard(
            hasGuardian: state.hasGuardian,
          );
        }
        return _DashboardActiveChildCard(child: child);
      },
    );
  }
}

class _DashboardActiveChildCard extends StatelessWidget {
  const _DashboardActiveChildCard({required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push(AppRoutes.childDetail(child.id)),
      child: Row(
        children: <Widget>[
          ChildAvatar(child: child, size: 54),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: AppSpacing.xxs,
                  runSpacing: AppSpacing.xxs,
                  children: <Widget>[
                    AppBadge(
                      label: l10n.dashboardFamilyActiveBadge,
                      icon: Icons.check_circle_rounded,
                      tone: AppBadgeTone.success,
                    ),
                    AppBadge(
                      label: l10n.familyBadge,
                      tone: AppBadgeTone.primary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  child.fullName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatChildAge(child.dateOfBirth, l10n)} · '
                  '${childSexLabel(l10n, child.sex)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xxs),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 15,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _DashboardFamilyEmptyCard extends StatelessWidget {
  const _DashboardFamilyEmptyCard({required this.hasGuardian});

  final bool hasGuardian;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(
                  Icons.child_care_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 27,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.dashboardChildCardTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      hasGuardian
                          ? l10n.familyChildrenEmptyBody
                          : l10n.dashboardChildCardBody,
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
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xxs,
            runSpacing: AppSpacing.xxs,
            children: <Widget>[
              AppBadge(
                label: l10n.dashboardChildCardBadge,
                icon: Icons.lock_outline_rounded,
                tone: AppBadgeTone.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: hasGuardian
                ? l10n.dashboardFamilyAddChild
                : l10n.dashboardFamilyCta,
            icon: hasGuardian ? Icons.add_rounded : Icons.family_restroom_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () {
              if (hasGuardian) {
                context.push(AppRoutes.childNew);
              } else {
                context.go(AppRoutes.family);
              }
            },
            expand: true,
          ),
        ],
      ),
    );
  }
}

class _DashboardFamilyLoadingCard extends StatelessWidget {
  const _DashboardFamilyLoadingCard();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.familyLoading,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardFamilyErrorCard extends StatelessWidget {
  const _DashboardFamilyErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: scheme.error, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              l10n.dashboardFamilyError,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
        ],
      ),
    );
  }
}
