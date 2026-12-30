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
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_state.dart';
import '../../../../core/widgets/app_loader.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../family/application/family_controller.dart';
import '../../../family/application/family_state.dart';
import '../../../family/data/models/child_profile.dart';

/// Shared scaffold for child-specific read-only vaccination screens.
///
/// Watches the existing family controller for the active child. With no
/// active child it shows a neutral empty state directing the caregiver to
/// Family; it never creates a child automatically and offers no second
/// selector inside the module.
class VaccinationActiveChildScaffold extends ConsumerWidget {
  const VaccinationActiveChildScaffold({
    required this.title,
    required this.builder,
    this.fallbackLocation = AppRoutes.home,
    this.actions,
    super.key,
  });

  final String title;
  final String fallbackLocation;
  final List<Widget>? actions;
  final Widget Function(
    BuildContext context,
    WidgetRef ref,
    FamilyState state,
    ChildProfile child,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<FamilyState> family = ref.watch(
      familyControllerProvider,
    );

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(fallbackLocation);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: goBack,
          tooltip: l10n.semanticsBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: actions,
      ),
      body: family.when(
        loading: () => AppLoader(message: l10n.vaccinationLoading),
        error: (Object error, StackTrace stackTrace) {
          return AppErrorState(
            title: l10n.vaccinationErrorTitle,
            message: l10n.vaccinationErrorBody,
            retryLabel: l10n.actionRetry,
            onRetry: () {
              ref.read(familyControllerProvider.notifier).refresh();
            },
          );
        },
        data: (FamilyState state) {
          final ChildProfile? child = state.activeChild;
          if (child == null) {
            return SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: AppEmptyState(
                    icon: Icons.vaccines_outlined,
                    title: l10n.vaccinationNoChildTitle,
                    message: l10n.vaccinationNoChildBody,
                    action: AppButton(
                      label: l10n.vaccinationGoFamily,
                      icon: Icons.family_restroom_rounded,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context.go(AppRoutes.family),
                    ),
                  ),
                ),
              ),
            );
          }
          return builder(context, ref, state, child);
        },
      ),
    );
  }
}

/// Compact child header used by the vaccination overview and calendar.
///
/// The active child is always selected through the existing family state;
/// no second child selector is offered inside the module.
class VaccinationChildHeader extends StatelessWidget {
  const VaccinationChildHeader({required this.child, super.key});

  final ChildProfile child;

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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.child_care_rounded,
              size: 26,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  child.fullName,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                AppBadge(
                  label: l10n.vaccinationVersionBadge,
                  icon: Icons.verified_outlined,
                  tone: AppBadgeTone.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared page body container for vaccination screens.
class VaccinationPageBody extends StatelessWidget {
  const VaccinationPageBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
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
            children: children,
          ),
        ),
      ),
    );
  }
}
