import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import 'vaccination_status_badge.dart';

/// Neutral informational note card (D6 upper-bound note, D18 scope notice,
/// organizational restriction copy).
class VaccinationSourceNote extends StatelessWidget {
  const VaccinationSourceNote({
    required this.message,
    this.title,
    this.icon = Icons.info_outline_rounded,
    super.key,
  });

  final String message;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return AppCard(
      color: scheme.surfaceContainerLow,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: VaccinationNoteText(
        title: title,
        message: message,
        icon: icon,
      ),
    );
  }
}
