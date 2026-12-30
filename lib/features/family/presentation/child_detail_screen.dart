import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/child_deletion_outcome.dart';
import '../application/family_controller.dart';
import '../application/family_state.dart';
import '../data/models/child_profile.dart';
import '../domain/child_presentation.dart';
import '../domain/family_validators.dart';
import 'widgets/child_avatar.dart';
import 'widgets/child_delete_dialog.dart';

class ChildDetailScreen extends ConsumerStatefulWidget {
  const ChildDetailScreen({required this.childId, super.key});

  final int childId;

  @override
  ConsumerState<ChildDetailScreen> createState() => _ChildDetailScreenState();
}

class _ChildDetailScreenState extends ConsumerState<ChildDetailScreen> {
  bool _returnToFamilyScheduled = false;

  void _scheduleReturnToFamily() {
    if (_returnToFamilyScheduled) {
      return;
    }
    _returnToFamilyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.family);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<FamilyState> family = ref.watch(familyControllerProvider);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.family);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: goBack,
          tooltip: l10n.semanticsBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(l10n.childDetailTitle),
      ),
      body: family.when(
        loading: () => AppLoader(message: l10n.familyLoading),
        error: (Object error, StackTrace stackTrace) {
          return AppErrorState(
            title: l10n.familyErrorTitle,
            message: l10n.familyErrorBody,
            retryLabel: l10n.actionRetry,
            onRetry: () {
              ref.read(familyControllerProvider.notifier).refresh();
            },
          );
        },
        data: (FamilyState state) {
          ChildProfile? child;
          for (final ChildProfile candidate in state.children) {
            if (candidate.id == widget.childId) {
              child = candidate;
              break;
            }
          }

          if (child == null) {
            // Never keep presenting a removed child as active; return to the
            // family list as soon as the refreshed state no longer contains it.
            _scheduleReturnToFamily();
            return AppLoader(message: l10n.familyLoading);
          }

          return _ChildDetail(
            child: child,
            isActive: state.isActive(child.id),
          );
        },
      ),
    );
  }
}

class _ChildDetail extends ConsumerWidget {
  const _ChildDetail({required this.child, required this.isActive});

  final ChildProfile child;
  final bool isActive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            children: <Widget>[
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: <Widget>[
                    ChildAvatar(child: child, size: 104),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      child.fullName,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.xxs,
                      runSpacing: AppSpacing.xxs,
                      children: <Widget>[
                        AppBadge(
                          label: formatChildAge(child.dateOfBirth, l10n),
                          icon: Icons.cake_outlined,
                          tone: AppBadgeTone.primary,
                        ),
                        AppBadge(
                          label: childSexLabel(l10n, child.sex),
                          tone: AppBadgeTone.neutral,
                        ),
                        if (isActive)
                          AppBadge(
                            label: l10n.childDetailActive,
                            icon: Icons.check_circle_rounded,
                            tone: AppBadgeTone.success,
                          ),
                      ],
                    ),
                    if (!isActive) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: l10n.childDetailSelect,
                        icon: Icons.check_circle_outline_rounded,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _selectChild(context, ref),
                        expand: true,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(title: l10n.childDetailBirthTitle),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    _DetailRow(
                      icon: Icons.calendar_today_outlined,
                      label: l10n.childDetailDob,
                      value: AppDateUtils.formatShortDate(child.dateOfBirth),
                    ),
                    _DetailDivider(color: scheme.outlineVariant),
                    _DetailRow(
                      icon: Icons.person_outline_rounded,
                      label: l10n.childDetailSex,
                      value: childSexLabel(l10n, child.sex),
                    ),
                    if (child.birthWeight != null) ...<Widget>[
                      _DetailDivider(color: scheme.outlineVariant),
                      _DetailRow(
                        icon: Icons.monitor_weight_outlined,
                        label: l10n.childDetailWeight,
                        value: l10n.childDetailWeightValue(
                          formatMeasurement(child.birthWeight!),
                        ),
                      ),
                    ],
                    if (child.birthHeight != null) ...<Widget>[
                      _DetailDivider(color: scheme.outlineVariant),
                      _DetailRow(
                        icon: Icons.straighten_rounded,
                        label: l10n.childDetailHeight,
                        value: l10n.childDetailHeightValue(
                          formatMeasurement(child.birthHeight!),
                        ),
                      ),
                    ],
                    if (child.birthWeight == null &&
                        child.birthHeight == null) ...<Widget>[
                      _DetailDivider(color: scheme.outlineVariant),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              size: 19,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.childDetailNoMeasurements,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(title: l10n.childDetailNotesTitle),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                color: scheme.surfaceContainerLow,
                child: Text(
                  child.notes?.trim().isNotEmpty == true
                      ? child.notes!
                      : l10n.childDetailNoNotes,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(
                title: l10n.vaccinationTitle,
                subtitle: l10n.vaccinationChildDetailSubtitle,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.vaccines_rounded,
                          size: 21,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.vaccinationPrivacyBody,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: l10n.vaccinationChildDetailAction,
                      icon: Icons.vaccines_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => _openVaccination(context, ref),
                      expand: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(
                    child: Text(
                      l10n.childDetailPrivacy,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: l10n.childDetailEdit,
                icon: Icons.edit_outlined,
                onPressed: () => context.push(AppRoutes.childEdit(child.id)),
                size: AppButtonSize.large,
                expand: true,
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton.icon(
                onPressed: () => _deleteChild(context, ref),
                style: TextButton.styleFrom(
                  foregroundColor: scheme.error,
                  minimumSize: const Size(0, 48),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                label: Text(l10n.childDetailDelete),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectChild(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(familyControllerProvider.notifier)
          .setActiveChild(child.id);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyChildSelected(child.fullName))),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyErrorBody)),
      );
    }
  }

  Future<void> _openVaccination(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(familyControllerProvider.notifier)
          .setActiveChild(child.id);
      if (!context.mounted) {
        return;
      }
      context.push(AppRoutes.vaccination);
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyErrorBody)),
      );
    }
  }

  Future<void> _deleteChild(BuildContext context, WidgetRef ref) async {
    final bool confirmed = await confirmChildDeletion(context, child);
    if (!confirmed || !context.mounted) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final ChildDeletionResult result = await ref
          .read(familyControllerProvider.notifier)
          .deleteChild(child.id);
      if (result.isFailed) {
        if (context.mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.familyErrorBody)),
          );
        }
        return;
      }
      if (context.mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.family);
        }
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.isCleanupPending
                ? l10n.familyDeletePendingCleanup
                : l10n.familyDeleteSuccess,
          ),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.familyErrorBody)),
        );
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppRadii.sm),
            ),
            child: Icon(icon, size: 19, color: scheme.primary),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailDivider extends StatelessWidget {
  const _DetailDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: AppSpacing.md,
      endIndent: AppSpacing.md,
      color: color,
    );
  }
}
