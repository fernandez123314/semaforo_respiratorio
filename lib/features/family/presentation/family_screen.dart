import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_page_header.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/illustrations/family_protection_illustration.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/child_deletion_outcome.dart';
import '../application/family_controller.dart';
import '../application/family_state.dart';
import '../application/pending_child_photo_cleanup_controller.dart';
import '../data/models/child_profile.dart';
import '../data/models/guardian.dart';
import 'widgets/child_avatar.dart';
import 'widgets/child_delete_dialog.dart';
import 'widgets/child_profile_card.dart';
import 'widgets/family_privacy_card.dart';

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<FamilyState> family = ref.watch(familyControllerProvider);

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
                title: l10n.familyTitle,
                subtitle: l10n.familySubtitle,
                onSettings: () => context.push(AppRoutes.settings),
                settingsTooltip: l10n.actionSettings,
              ),
              const SizedBox(height: AppSpacing.xl),
              family.when(
                loading: () => Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.huge,
                  ),
                  child: AppLoader(message: l10n.familyLoading),
                ),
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
                data: (FamilyState state) => _FamilyContent(state: state),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FamilyContent extends ConsumerWidget {
  const _FamilyContent({required this.state});

  final FamilyState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final Guardian? guardian = state.guardian;
    final List<PendingChildPhotoCleanup> pendingCleanups = ref.watch(
      pendingChildPhotoCleanupProvider,
    );

    if (guardian == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (pendingCleanups.isNotEmpty) ...<Widget>[
            _PendingPhotoCleanupSection(pendingCleanups: pendingCleanups),
            const SizedBox(height: AppSpacing.lg),
          ],
          const _GuardianSetupCard(),
          const SizedBox(height: AppSpacing.lg),
          const FamilyPrivacyCard(),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (pendingCleanups.isNotEmpty) ...<Widget>[
          _PendingPhotoCleanupSection(pendingCleanups: pendingCleanups),
          const SizedBox(height: AppSpacing.lg),
        ],
        _GuardianSummaryCard(guardian: guardian),
        const SizedBox(height: AppSpacing.xxl),
        AppSectionHeader(
          title: l10n.familyChildrenSectionTitle,
          subtitle: l10n.familyChildrenSectionSubtitle,
          actionLabel: state.hasChildren ? l10n.familyAddChild : null,
          actionIcon: Icons.add_rounded,
          onAction: state.hasChildren
              ? () => context.push(AppRoutes.childNew)
              : null,
        ),
        const SizedBox(height: AppSpacing.md),
        if (!state.hasChildren)
          const _ChildrenEmptyCard()
        else
          _ChildrenGrid(state: state),
        const SizedBox(height: AppSpacing.xl),
        const FamilyPrivacyCard(),
      ],
    );
  }
}

class _PendingPhotoCleanupSection extends StatelessWidget {
  const _PendingPhotoCleanupSection({required this.pendingCleanups});

  final List<PendingChildPhotoCleanup> pendingCleanups;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int index = 0; index < pendingCleanups.length; index++) ...<Widget>[
          if (index > 0) const SizedBox(height: AppSpacing.sm),
          _PendingPhotoCleanupCard(
            key: ValueKey<int>(pendingCleanups[index].childId),
            pending: pendingCleanups[index],
          ),
        ],
      ],
    );
  }
}

class _PendingPhotoCleanupCard extends ConsumerStatefulWidget {
  const _PendingPhotoCleanupCard({required this.pending, super.key});

  final PendingChildPhotoCleanup pending;

  @override
  ConsumerState<_PendingPhotoCleanupCard> createState() =>
      _PendingPhotoCleanupCardState();
}

class _PendingPhotoCleanupCardState
    extends ConsumerState<_PendingPhotoCleanupCard> {
  bool _retrying = false;

  Future<void> _retry() async {
    if (_retrying) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() {
      _retrying = true;
    });

    final ChildPhotoCleanupRetryResult result = await ref
        .read(familyControllerProvider.notifier)
        .retryVaccinationCardPhotoCleanup(widget.pending.childId);

    if (mounted) {
      setState(() {
        _retrying = false;
      });
    }
    if (result.isCompleted) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyPendingCleanupSuccess)),
      );
    } else if (result.isPending) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyPendingCleanupRetryError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      borderColor: scheme.error.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.warning_amber_rounded,
                size: 22,
                color: scheme.error,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.familyPendingCleanupTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.familyPendingCleanupBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l10n.familyPendingCleanupRetry,
            icon: Icons.refresh_rounded,
            variant: AppButtonVariant.secondary,
            isLoading: _retrying,
            onPressed: _retrying ? null : _retry,
            expand: true,
          ),
        ],
      ),
    );
  }
}

class _GuardianSetupCard extends StatelessWidget {
  const _GuardianSetupCard();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: FamilyProtectionIllustration(
              semanticLabel: l10n.familyIllustrationSemantics,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppBadge(
            label: l10n.familyBadge,
            icon: Icons.lock_outline_rounded,
            tone: AppBadgeTone.primary,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.familyNoGuardianTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Text(
              l10n.familyNoGuardianBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: l10n.familyNoGuardianCta,
            icon: Icons.person_add_alt_1_rounded,
            onPressed: () => context.push(AppRoutes.guardian),
            expand: true,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            l10n.familyNoAccount,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuardianSummaryCard extends StatelessWidget {
  const _GuardianSummaryCard({required this.guardian});

  final Guardian guardian;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: <Widget>[
          GuardianAvatar(
            initials: guardian.initials,
            semanticLabel: guardian.fullName,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  guardian.fullName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.familyGuardianRole} · ${l10n.familyGuardianLocal}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            onPressed: () => context.push(AppRoutes.guardian),
            tooltip: l10n.familyEditGuardian,
            icon: const Icon(Icons.edit_outlined, size: 21),
          ),
        ],
      ),
    );
  }
}

class _ChildrenEmptyCard extends StatelessWidget {
  const _ChildrenEmptyCard();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: <Widget>[
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.xl),
            ),
            child: Icon(
              Icons.child_care_rounded,
              size: 30,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.familyChildrenEmptyTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xxs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              l10n.familyChildrenEmptyBody,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: l10n.familyAddFirstChild,
            icon: Icons.add_rounded,
            onPressed: () => context.push(AppRoutes.childNew),
            expand: true,
          ),
        ],
      ),
    );
  }
}

class _ChildrenGrid extends ConsumerWidget {
  const _ChildrenGrid({required this.state});

  final FamilyState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double textScale = MediaQuery.textScalerOf(context).scale(1);
        final bool twoColumns =
            constraints.maxWidth >= 720 && textScale <= 1.3;
        const double gap = AppSpacing.sm;
        final double itemWidth = twoColumns
            ? (constraints.maxWidth - gap) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final ChildProfile child in state.children)
              SizedBox(
                width: itemWidth,
                child: ChildProfileCard(
                  child: child,
                  isActive: state.isActive(child.id),
                  onOpen: () => context.push(AppRoutes.childDetail(child.id)),
                  onEdit: () => context.push(AppRoutes.childEdit(child.id)),
                  onDelete: () => _deleteChild(context, ref, child),
                  onSelect: () => _selectChild(context, ref, child),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _deleteChild(
    BuildContext context,
    WidgetRef ref,
    ChildProfile child,
  ) async {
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
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.isDeleted
                ? (result.isCleanupPending
                      ? l10n.familyDeletePendingCleanup
                      : l10n.familyDeleteSuccess)
                : l10n.familyErrorBody,
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.familyErrorBody)),
      );
    }
  }

  Future<void> _selectChild(
    BuildContext context,
    WidgetRef ref,
    ChildProfile child,
  ) async {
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
}
