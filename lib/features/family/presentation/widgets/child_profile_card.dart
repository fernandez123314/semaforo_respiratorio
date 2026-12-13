import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_badge.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/models/child_profile.dart';
import '../../domain/child_presentation.dart';
import 'child_avatar.dart';

class ChildProfileCard extends StatelessWidget {
  const ChildProfileCard({
    required this.child,
    required this.isActive,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
    required this.onSelect,
    super.key,
  });

  final ChildProfile child;
  final bool isActive;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ChildAvatar(child: child, size: 58),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        child.fullName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatChildAge(child.dateOfBirth, l10n),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xxs,
                        runSpacing: AppSpacing.xxs,
                        children: <Widget>[
                          AppBadge(
                            label: childSexLabel(l10n, child.sex),
                            tone: AppBadgeTone.neutral,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: isActive
                      ? Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.check_circle_outline_rounded,
                                size: 18,
                                color: scheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Flexible(
                                child: Text(
                                  l10n.familyActiveChild,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : TextButton.icon(
                          onPressed: onSelect,
                          icon: const Icon(
                            Icons.radio_button_unchecked_rounded,
                            size: 18,
                          ),
                          label: Text(l10n.familySelectChild),
                        ),
                ),
                IconButton(
                  onPressed: onEdit,
                  tooltip: l10n.familyEditProfile,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  onPressed: onDelete,
                  tooltip: l10n.familyDeleteProfile,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: scheme.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
