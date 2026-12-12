import 'package:flutter/material.dart';

import '../theme/app_radii.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.borderColor,
    this.elevated = false,
    this.borderRadius,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final bool elevated;
  final BorderRadius? borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final BorderRadius radius =
        borderRadius ?? BorderRadius.circular(AppRadii.lg);
    final Color background = color ?? scheme.surfaceContainerLowest;
    final List<BoxShadow>? shadows = elevated
        ? (theme.brightness == Brightness.dark
              ? AppShadows.darkSoft
              : AppShadows.soft)
        : null;

    final Widget content = Padding(padding: padding, child: child);

    final Widget card = Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? scheme.outlineVariant.withValues(alpha: 0.7),
        ),
        boxShadow: shadows,
      ),
      child: onTap == null
          ? content
          : ClipRRect(
              borderRadius: radius,
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap, child: content),
              ),
            ),
    );

    if (semanticLabel == null) {
      return card;
    }

    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: card,
    );
  }
}
