import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_view_models.dart';
import '../domain/vaccination_progress.dart';
import 'widgets/vaccination_child_header.dart';
import 'widgets/vaccination_dose_tile.dart';
import 'widgets/vaccination_privacy_card.dart';
import 'widgets/vaccination_progress_card.dart';
import 'widgets/vaccination_source_note.dart';

class VaccinationOverviewScreen extends ConsumerWidget {
  const VaccinationOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;

    return VaccinationActiveChildScaffold(
      title: l10n.vaccinationTitle,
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
            final VaccinationProgressSummary? progress = overview.progress;
            final String? scopeNotice = overview.scopeNoticeEs;

            return VaccinationPageBody(
              children: <Widget>[
                VaccinationChildHeader(child: child),
                const SizedBox(height: AppSpacing.md),
                if (scopeNotice != null) ...<Widget>[
                  VaccinationSourceNote(
                    message: scopeNotice,
                    icon: Icons.info_outline_rounded,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ] else if (progress != null) ...<Widget>[
                  VaccinationProgressCard(summary: progress),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (overview.overviewItems.isNotEmpty) ...<Widget>[
                  AppSectionHeader(title: l10n.vaccinationOverviewItemsTitle),
                  const SizedBox(height: AppSpacing.sm),
                  for (final VaccinationDoseView dose in overview.overviewItems)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: VaccinationDoseTile(
                        dose: dose,
                        onTap: () =>
                            context.push(AppRoutes.vaccinationDose(dose.id)),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                AppButton(
                  label: l10n.vaccinationSeeCalendar,
                  icon: Icons.calendar_month_rounded,
                  onPressed: () => context.push(AppRoutes.vaccinationCalendar),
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
                  label: l10n.vaccinationCardPhotosAction,
                  icon: Icons.photo_library_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () =>
                      context.push(AppRoutes.vaccinationCardPhotos),
                  expand: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton(
                  label: l10n.vaccinationSourcesAction,
                  icon: Icons.menu_book_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.push(AppRoutes.vaccinationSources),
                  expand: true,
                ),
                const SizedBox(height: AppSpacing.lg),
                const VaccinationPrivacyCard(),
              ],
            );
          },
        );
      },
    );
  }
}
