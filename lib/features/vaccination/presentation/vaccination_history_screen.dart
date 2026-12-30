import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_record_controller.dart';
import '../application/vaccination_view_models.dart';
import '../data/models/child_vaccination_record.dart';
import '../data/models/vaccination_record_mutation.dart';
import '../domain/vaccination_record_rules.dart';
import 'vaccination_record_presentation.dart';
import 'widgets/vaccination_child_header.dart';

class VaccinationHistoryScreen extends ConsumerWidget {
  const VaccinationHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    return VaccinationActiveChildScaffold(
      title: l10n.vaccinationHistoryTitle,
      fallbackLocation: AppRoutes.vaccination,
      builder: (context, ref, state, child) {
        final VaccinationChildQuery query = VaccinationChildQuery(
          childId: child.id,
          dateOfBirth: child.dateOfBirth,
        );
        final AsyncValue<VaccinationChildOverview> overviewAsync = ref.watch(
          vaccinationChildOverviewProvider(query),
        );

        return overviewAsync.when(
          loading: () => AppLoader(message: l10n.vaccinationLoading),
          error: (Object error, StackTrace stackTrace) {
            return AppErrorState(
              title: l10n.vaccinationErrorTitle,
              message: l10n.vaccinationErrorBody,
              retryLabel: l10n.actionRetry,
              onRetry: () {
                ref.invalidate(vaccinationChildOverviewProvider(query));
                ref.invalidate(childVaccinationRecordsProvider(child.id));
              },
            );
          },
          data: (VaccinationChildOverview overview) {
            final List<ChildVaccinationRecord> records =
                sortVaccinationRecordsForHistory(
                  overview.recordsByDoseId.values,
                );

            return VaccinationPageBody(
              children: <Widget>[
                VaccinationChildHeader(child: child),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.vaccinationHistorySubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.vaccinationHistoryScopeNote,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (records.isEmpty)
                  AppEmptyState(
                    icon: Icons.vaccines_outlined,
                    title: l10n.vaccinationHistoryEmptyTitle,
                    message: l10n.vaccinationHistoryEmptyBody,
                  )
                else ...<Widget>[
                  AppSectionHeader(
                    title: l10n.vaccinationDoseRecordedTitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final ChildVaccinationRecord record in records)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _VaccinationHistoryRecordCard(
                        childId: child.id,
                        record: record,
                        dose: overview.doseById(record.scheduledDoseId),
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: l10n.vaccinationSeeCalendar,
                  icon: Icons.calendar_month_rounded,
                  onPressed: () =>
                      context.push(AppRoutes.vaccinationCalendar),
                  expand: true,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _VaccinationHistoryRecordCard extends ConsumerWidget {
  const _VaccinationHistoryRecordCard({
    required this.childId,
    required this.record,
    required this.dose,
  });

  final int childId;
  final ChildVaccinationRecord record;
  final VaccinationDoseView? dose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String facility = record.healthFacility?.trim() ?? '';
    final String notes = record.notes?.trim() ?? '';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            dose?.vaccineName ?? record.vaccineId,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            dose?.doseLabel ?? record.scheduledDoseId,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppBadge(
            label: l10n.vaccinationRecordUnverifiedBadge,
            icon: Icons.verified_user_outlined,
            tone: AppBadgeTone.warning,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.vaccinationRecordUnverifiedNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _HistoryField(
            label: l10n.vaccinationRecordDate,
            value: vaccinationRecordDateText(l10n, record),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HistoryField(
            label: l10n.vaccinationRecordPrecision,
            value: vaccinationRecordPrecisionText(l10n, record.datePrecision),
          ),
          if (facility.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _HistoryField(
              label: l10n.vaccinationRecordFacility,
              value: facility,
            ),
          ],
          if (notes.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _HistoryField(label: l10n.vaccinationRecordNotes, value: notes),
          ],
          const SizedBox(height: AppSpacing.sm),
          _HistoryField(
            label: l10n.vaccinationRecordOrigin,
            value: vaccinationRecordOriginText(l10n, record.origin),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              AppButton(
                label: l10n.vaccinationRecordEditAction,
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.push(
                  AppRoutes.vaccinationRecordEdit(record.id),
                ),
              ),
              AppButton(
                label: l10n.vaccinationRecordDeleteAction,
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.danger,
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? confirmed = await AppDialog.show(
      context,
      title: l10n.vaccinationRecordDeleteConfirmTitle,
      message: l10n.vaccinationRecordDeleteConfirmBody,
      confirmLabel: l10n.vaccinationRecordDeleteConfirmAction,
      cancelLabel: l10n.actionCancel,
      isDestructive: true,
    );
    if (confirmed != true) {
      return;
    }
    try {
      await ref
          .read(vaccinationRecordControllerProvider)
          .deleteRecord(record);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordDeleteSuccess)),
      );
    } on VaccinationRecordNotFoundException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordNotFoundBody)),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordDeleteError)),
      );
    }
  }
}

class _HistoryField extends StatelessWidget {
  const _HistoryField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
      ],
    );
  }
}
