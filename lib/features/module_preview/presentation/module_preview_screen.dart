import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_modules.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_status_colors.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../l10n/generated/app_localizations.dart';

class ModulePreviewScreen extends StatelessWidget {
  const ModulePreviewScreen({required this.moduleId, super.key});

  final String moduleId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppModule? module = moduleById(moduleId);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.home);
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
          module?.title(l10n) ?? l10n.errorTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: module == null
          ? AppErrorState(
              title: l10n.errorTitle,
              message: l10n.errorBody,
              retryLabel: l10n.actionGoHome,
              onRetry: () => context.go(AppRoutes.home),
            )
          : SafeArea(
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
                      Center(
                        child: _ModuleIcon(module: module),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Center(
                        child: AppBadge(
                          label: l10n.modulePreviewBadge,
                          icon: Icons.schedule_rounded,
                          tone: AppBadgeTone.warning,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        module.title(l10n),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        module.description(l10n),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(
                            context,
                          ).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppCard(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerLow,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              l10n.modulePreviewIncludes,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l10n.modulePreviewBody,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.55,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.traffic_rounded,
                              size: 21,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.modulePreviewSafety,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      height: 1.5,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: l10n.modulePreviewCta,
                        onPressed: () => context.go(AppRoutes.trafficLight),
                        variant: AppButtonVariant.secondary,
                        icon: Icons.arrow_forward_rounded,
                        expand: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _ModuleIcon extends StatelessWidget {
  const _ModuleIcon({required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStatusColors status = context.statusColors;
    final (Color background, Color foreground) = switch (module.tone) {
      ModuleTone.teal => (scheme.primaryContainer, scheme.onPrimaryContainer),
      ModuleTone.green => (status.successContainer, status.onSuccessContainer),
      ModuleTone.blue => (status.infoContainer, status.onInfoContainer),
      ModuleTone.amber => (
        status.warningContainer,
        status.onWarningContainer,
      ),
    };

    return Container(
      width: 82,
      height: 82,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.xl),
      ),
      child: Icon(module.icon, color: foreground, size: 38),
    );
  }
}
