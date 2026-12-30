import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_view_models.dart';
import '../data/models/child_vaccination_record.dart';
import '../domain/review_reason.dart';
import '../domain/vaccination_dose_rule.dart';
import '../domain/vaccination_record_rules.dart';
import '../domain/vaccination_status.dart';
import 'vaccination_record_presentation.dart';
import 'widgets/vaccination_child_header.dart';
import 'widgets/vaccination_source_note.dart';
import 'widgets/vaccination_status_badge.dart';

class VaccinationDoseDetailScreen extends ConsumerWidget {
  const VaccinationDoseDetailScreen({required this.doseId, super.key});

  final String doseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    return VaccinationActiveChildScaffold(
      title: l10n.vaccinationDoseDetailTitle,
      fallbackLocation: AppRoutes.vaccinationCalendar,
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
                ref.invalidate(vaccinationScheduleProvider);
              },
            );
          },
          data: (VaccinationChildOverview overview) {
            final VaccinationDoseView? dose = overview.doseById(doseId);
            if (dose == null) {
              return AppErrorState(
                title: l10n.vaccinationDoseNotFoundTitle,
                message: l10n.vaccinationDoseNotFoundBody,
                retryLabel: l10n.vaccinationSeeCalendar,
                onRetry: () => context.push(AppRoutes.vaccinationCalendar),
              );
            }

            final bool outside = overview.isOutsideChildCalendarScope;
            final String? scopeNotice = overview.scopeNoticeEs;
            final VaccinationStatus? status = dose.result.status;
            final DoseBlockReason? blockReason = dose.blockReason;
            final String? upperBound = dose.dose.upperBoundTextSource?.trim();
            final bool showUpperBound =
                upperBound != null && upperBound.isNotEmpty;
            final bool registrationRestricted =
                isNewVaccinationRecordRestricted(
                  dateOfBirth: child.dateOfBirth,
                  today: ref.watch(todayProvider),
                );

            return VaccinationPageBody(
              children: <Widget>[
                VaccinationChildHeader(child: child),
                const SizedBox(height: AppSpacing.md),
                if (outside && scopeNotice != null) ...<Widget>[
                  VaccinationSourceNote(
                    message: scopeNotice,
                    icon: Icons.info_outline_rounded,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        dose.vaccineName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        dose.doseLabel,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (status != null) ...<Widget>[
                        VaccinationStatusBadge(status: status),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          vaccinationStatusExplanation(l10n, status),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.55,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (dose.isRestricted && blockReason != null) ...<Widget>[
                        Text(
                          l10n.vaccinationDisplayOnlyRestrictionLabel,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          doseBlockReasonText(l10n, blockReason),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          l10n.vaccinationDisplayOnlyRestrictionNote,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                                height: 1.55,
                              ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _DetailField(
                        label: l10n.vaccinationFieldRule,
                        value: _ruleText(
                          l10n,
                          dose.dose.calculationPermission,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(title: l10n.vaccinationFieldSource),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _DetailField(
                        label: l10n.vaccinationFieldVaccine,
                        value: dose.sourceRow?.vaccineNameSource ?? dose.vaccineName,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailField(
                        label: l10n.vaccinationFieldDose,
                        value: dose.sourceRow?.doseLabelSource ?? dose.doseLabel,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailField(
                        label: l10n.vaccinationFieldAge,
                        value: dose.ageTextSource,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailField(
                        label: l10n.vaccinationFieldInterval,
                        value: dose.intervalTextSource?.trim().isNotEmpty == true
                            ? dose.intervalTextSource!
                            : l10n.vaccinationNoValue,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetailField(
                        label: l10n.vaccinationFieldConsiderations,
                        value:
                            dose.considerationsTextSource?.trim().isNotEmpty ==
                                true
                            ? dose.considerationsTextSource!
                            : l10n.vaccinationNoValue,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.vaccinationDoseSourceVersion,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (dose.sourcePage != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          l10n.vaccinationDoseSourcePage(dose.sourcePage!),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showUpperBound) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppSectionHeader(title: l10n.vaccinationUpperBoundLabel),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          upperBound,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(height: 1.5),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        VaccinationNoteText(
                          message: l10n.vaccinationUpperBoundNote,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(
                  title: l10n.vaccinationDoseDependencyTitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    _dependencyText(l10n, dose),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      height: 1.5,
                    ),
                  ),
                ),
                if (dose.result.reasons.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  AppSectionHeader(
                    title: l10n.vaccinationReviewDoseReasonsTitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        for (final ReviewReason reason in dose.result.reasons)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.xs,
                            ),
                            child: VaccinationNoteText(
                              message: reviewReasonText(l10n, reason),
                              icon: Icons.fact_check_outlined,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppSectionHeader(
                  title: dose.record == null
                      ? l10n.vaccinationDoseNoRecordTitle
                      : l10n.vaccinationDoseRecordedTitle,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (dose.record == null)
                  AppCard(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: Text(
                      l10n.vaccinationDoseNoRecordBody,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.55,
                      ),
                    ),
                  )
                else
                  _RecordedDataCard(record: dose.record!),
                const SizedBox(height: AppSpacing.sm),
                if (dose.record != null)
                  AppButton(
                    label: l10n.vaccinationRecordEditAction,
                    icon: Icons.edit_outlined,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.push(
                      AppRoutes.vaccinationRecordEdit(dose.record!.id),
                    ),
                    expand: true,
                  )
                else if (registrationRestricted)
                  VaccinationSourceNote(
                    message: l10n.vaccinationRecordRestrictedBody,
                    icon: Icons.info_outline_rounded,
                  )
                else
                  AppButton(
                    label: l10n.vaccinationRecordRegisterAction,
                    icon: Icons.add_task_rounded,
                    onPressed: () => context.push(
                      AppRoutes.vaccinationRecordNewForDose(dose.id),
                    ),
                    expand: true,
                  ),
                const SizedBox(height: AppSpacing.xl),
                if (dose.hasReviewReason) ...<Widget>[
                  AppButton(
                    label: l10n.vaccinationReviewAction,
                    icon: Icons.fact_check_outlined,
                    onPressed: () => context.push(AppRoutes.vaccinationReview),
                    expand: true,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                AppButton(
                  label: l10n.vaccinationSourcesAction,
                  icon: Icons.menu_book_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.push(AppRoutes.vaccinationSources),
                  expand: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: l10n.vaccinationHistoryAction,
                  icon: Icons.history_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.push(AppRoutes.vaccinationHistory),
                  expand: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: l10n.vaccinationSeeCalendar,
                  icon: Icons.calendar_month_rounded,
                  variant: AppButtonVariant.ghost,
                  onPressed: () => context.push(AppRoutes.vaccinationCalendar),
                  expand: true,
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _ruleText(AppLocalizations l10n, String? rawPermission) {
    return switch (DoseCalculationPermission.fromStorage(rawPermission)) {
      DoseCalculationPermission.ageOnly => l10n.vaccinationRuleAgeOnly,
      DoseCalculationPermission.ageAndInterval =>
        l10n.vaccinationRuleAgeAndInterval,
      DoseCalculationPermission.displayOnly => l10n.vaccinationRuleDisplayOnly,
      null => l10n.vaccinationRuleUnavailable,
    };
  }

  String _dependencyText(AppLocalizations l10n, VaccinationDoseView dose) {
    final dependency = dose.dependency;
    if (dependency != null) {
      final String interval = dependency.intervalTextSource
          .trim()
          .replaceFirst(RegExp(r'\.+$'), '');
      return l10n.vaccinationDoseDependencyLine(
        dose.previousVaccineName,
        dose.previousDoseLabel,
        interval,
      );
    }
    if (dose.dose.requiresPreviousDose) {
      return l10n.vaccinationDoseDependencyUnavailable;
    }
    return l10n.vaccinationDoseNoDependency;
  }
}

class _RecordedDataCard extends StatelessWidget {
  const _RecordedDataCard({required this.record});

  final ChildVaccinationRecord record;

  @override
  Widget build(BuildContext context) {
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
          _DetailField(
            label: l10n.vaccinationRecordDate,
            value: vaccinationRecordDateText(l10n, record),
          ),
          const SizedBox(height: AppSpacing.sm),
          _DetailField(
            label: l10n.vaccinationRecordPrecision,
            value: vaccinationRecordPrecisionText(l10n, record.datePrecision),
          ),
          const SizedBox(height: AppSpacing.sm),
          _DetailField(
            label: l10n.vaccinationRecordFacility,
            value: facility.isEmpty ? l10n.vaccinationRecordFacilityEmpty : facility,
          ),
          const SizedBox(height: AppSpacing.sm),
          _DetailField(
            label: l10n.vaccinationRecordNotes,
            value: notes.isEmpty ? l10n.vaccinationRecordNotesEmpty : notes,
          ),
          const SizedBox(height: AppSpacing.sm),
          _DetailField(
            label: l10n.vaccinationRecordOrigin,
            value: vaccinationRecordOriginText(l10n, record.origin),
          ),
        ],
      ),
    );
  }
}

class _DetailField extends StatelessWidget {
  const _DetailField({required this.label, required this.value});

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
