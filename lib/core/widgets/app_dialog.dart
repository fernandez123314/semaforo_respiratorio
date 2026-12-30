import 'package:flutter/material.dart';

import '../theme/app_radii.dart';
import '../theme/app_spacing.dart';

class AppDialog extends StatefulWidget {
  const AppDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel,
    this.isDestructive = false,
    super.key,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String? cancelLabel;
  final bool isDestructive;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    bool isDestructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AppDialog(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
          isDestructive: isDestructive,
        );
      },
    );
  }

  @override
  State<AppDialog> createState() => _AppDialogState();
}

class _AppDialogState extends State<AppDialog> {
  bool _resolved = false;

  void _resolve(bool value) {
    // Repeated taps on the same dialog must never pop the route underneath.
    if (_resolved) {
      return;
    }
    _resolved = true;
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return AlertDialog(
      insetPadding: const EdgeInsets.all(AppSpacing.xl),
      title: Text(widget.title, style: theme.textTheme.titleLarge),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          widget.message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      actions: <Widget>[
        if (widget.cancelLabel != null)
          TextButton(
            onPressed: () => _resolve(false),
            child: Text(widget.cancelLabel!),
          ),
        FilledButton(
          onPressed: () => _resolve(true),
          style: FilledButton.styleFrom(
            backgroundColor: widget.isDestructive
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
            foregroundColor: widget.isDestructive
                ? theme.colorScheme.onError
                : theme.colorScheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
