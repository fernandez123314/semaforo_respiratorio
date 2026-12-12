import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/brand_mark.dart';
import '../../../../l10n/generated/app_localizations.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({required this.onSettings, super.key});

  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final int hour = DateTime.now().hour;
    final String greeting = switch (hour) {
      >= 5 && < 12 => l10n.dashboardMorning,
      >= 12 && < 19 => l10n.dashboardAfternoon,
      _ => l10n.dashboardEvening,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: BrandLockup(
                title: l10n.appName,
                subtitle: l10n.appTagline,
                markSize: 42,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton(
              onPressed: onSettings,
              tooltip: l10n.actionSettings,
              icon: const Icon(Icons.tune_rounded),
              style: IconButton.styleFrom(
                backgroundColor: scheme.surfaceContainer,
                foregroundColor: scheme.onSurfaceVariant,
                minimumSize: const Size(46, 46),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(greeting, style: theme.textTheme.displaySmall),
        const SizedBox(height: AppSpacing.xxs),
        Text(
          l10n.dashboardSubtitle,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
