import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/child_profile.dart';

/// Explicit confirmation before deleting a profile and its private photo.
Future<bool> confirmChildDeletion(
  BuildContext context,
  ChildProfile child,
) async {
  final AppLocalizations l10n = context.l10n;
  final bool? confirmed = await AppDialog.show(
    context,
    title: l10n.familyDeleteTitle,
    message: l10n.familyDeleteBody(child.fullName),
    confirmLabel: l10n.familyDeleteConfirm,
    cancelLabel: l10n.actionCancel,
    isDestructive: true,
  );
  return confirmed ?? false;
}
