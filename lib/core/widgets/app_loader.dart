import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

class AppLoader extends StatelessWidget {
  const AppLoader({this.message, this.compact = false, super.key});

  final String? message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: compact ? 20 : 28,
              height: compact ? 20 : 28,
              child: CircularProgressIndicator(
                strokeWidth: compact ? 2.2 : 2.8,
                color: theme.colorScheme.primary,
              ),
            ),
            if (message != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
