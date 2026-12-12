import 'package:flutter/material.dart';

import '../../../../core/constants/app_modules.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_status_colors.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/generated/app_localizations.dart';

class ModuleGrid extends StatelessWidget {
  const ModuleGrid({required this.onModuleTap, super.key});

  final ValueChanged<AppModule> onModuleTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = switch (constraints.maxWidth) {
          < 360 => 1,
          < 720 => 2,
          _ => 3,
        };
        const double spacing = AppSpacing.sm;
        final double itemWidth =
            (constraints.maxWidth - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: <Widget>[
            for (final AppModule module in dashboardModules)
              SizedBox(
                width: itemWidth,
                child: _ModuleTile(
                  module: module,
                  onTap: () => onModuleTap(module),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.module, required this.onTap});

  final AppModule module;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final (Color background, Color foreground) = _toneColors(
      context,
      module.tone,
    );

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Icon(module.icon, color: foreground, size: 22),
              ),
              const Spacer(),
              Icon(
                Icons.north_east_rounded,
                size: 16,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            module.title(l10n),
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            module.description(l10n),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

(Color, Color) _toneColors(BuildContext context, ModuleTone tone) {
  final ColorScheme scheme = Theme.of(context).colorScheme;
  final AppStatusColors status = context.statusColors;
  return switch (tone) {
    ModuleTone.teal => (scheme.primaryContainer, scheme.onPrimaryContainer),
    ModuleTone.green => (status.successContainer, status.onSuccessContainer),
    ModuleTone.blue => (status.infoContainer, status.onInfoContainer),
    ModuleTone.amber => (status.warningContainer, status.onWarningContainer),
  };
}
