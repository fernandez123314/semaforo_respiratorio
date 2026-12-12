import 'package:flutter/material.dart';

import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';
import '../theme/app_status_colors.dart';

enum AppBadgeTone { neutral, primary, success, warning, danger, info }

class AppBadge extends StatelessWidget {
  const AppBadge({
    required this.label,
    this.icon,
    this.tone = AppBadgeTone.neutral,
    super.key,
  });

  final String label;
  final IconData? icon;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppStatusColors status = context.statusColors;
    final (Color background, Color foreground) = switch (tone) {
      AppBadgeTone.neutral => (
        scheme.surfaceContainer,
        scheme.onSurfaceVariant,
      ),
      AppBadgeTone.primary => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      AppBadgeTone.success => (
        status.successContainer,
        status.onSuccessContainer,
      ),
      AppBadgeTone.warning => (
        status.warningContainer,
        status.onWarningContainer,
      ),
      AppBadgeTone.danger => (status.dangerContainer, status.onDangerContainer),
      AppBadgeTone.info => (status.infoContainer, status.onInfoContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
