import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_modules.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_section_header.dart';
import 'widgets/dashboard_family_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/module_grid.dart';
import 'widgets/respiratory_hero_card.dart';
import 'widgets/safety_disclaimer_card.dart';
import 'widgets/trust_strip.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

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
              DashboardHeader(
                onSettings: () => context.push(AppRoutes.settings),
              ),
              const SizedBox(height: AppSpacing.xl),
              RespiratoryHeroCard(
                onExplore: () => context.go(AppRoutes.trafficLight),
              ),
              const SizedBox(height: AppSpacing.md),
              const DashboardFamilyCard(),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(
                title: context.l10n.dashboardRouteTitle,
                subtitle: context.l10n.dashboardRouteSubtitle,
              ),
              const SizedBox(height: AppSpacing.md),
              ModuleGrid(
                onModuleTap: (AppModule module) {
                  if (module.id == vaccinationModule.id) {
                    context.push(AppRoutes.vaccination);
                    return;
                  }
                  context.push(AppRoutes.modulePath(module.id));
                },
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionHeader(
                title: context.l10n.dashboardTrustTitle,
              ),
              const SizedBox(height: AppSpacing.md),
              const TrustStrip(),
              const SizedBox(height: AppSpacing.lg),
              const SafetyDisclaimerCard(),
              const SizedBox(height: AppSpacing.xl),
              Text(
                context.l10n.appTagline,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.75,
                  ),
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
