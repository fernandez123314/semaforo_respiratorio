import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_view_models.dart';
import 'widgets/vaccination_child_header.dart';
import 'widgets/vaccination_dose_tile.dart';
import 'widgets/vaccination_source_note.dart';

class VaccinationCalendarScreen extends ConsumerStatefulWidget {
  const VaccinationCalendarScreen({super.key});

  @override
  ConsumerState<VaccinationCalendarScreen> createState() =>
      _VaccinationCalendarScreenState();
}

class _VaccinationCalendarScreenState
    extends ConsumerState<VaccinationCalendarScreen> {
  VaccinationCalendarFilter _filter = VaccinationCalendarFilter.all;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return VaccinationActiveChildScaffold(
      title: l10n.vaccinationCalendarTitle,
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
                ref.invalidate(vaccinationScheduleProvider);
              },
            );
          },
          data: (VaccinationChildOverview overview) {
            final bool outside = overview.isOutsideChildCalendarScope;
            final String? scopeNotice = overview.scopeNoticeEs;
            final List<VaccinationDoseView> visibleDoses = outside
                ? overview.doses
                : overview.dosesForFilter(_filter);
            final Map<int, List<VaccinationDoseView>> groups =
                _groupDosesByAgeStart(visibleDoses);
            final List<int> orderedMonths = groups.keys.toList()..sort();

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
                ] else ...<Widget>[
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: <Widget>[
                      _CalendarFilterChip(
                        label: l10n.vaccinationCalendarFilterAll,
                        selected: _filter == VaccinationCalendarFilter.all,
                        onSelected: () => _setFilter(
                          VaccinationCalendarFilter.all,
                        ),
                      ),
                      _CalendarFilterChip(
                        label: l10n.vaccinationCalendarFilterUpcoming,
                        selected: _filter == VaccinationCalendarFilter.upcoming,
                        onSelected: () => _setFilter(
                          VaccinationCalendarFilter.upcoming,
                        ),
                      ),
                      _CalendarFilterChip(
                        label: l10n.vaccinationCalendarFilterRegistered,
                        selected:
                            _filter == VaccinationCalendarFilter.registered,
                        onSelected: () => _setFilter(
                          VaccinationCalendarFilter.registered,
                        ),
                      ),
                      _CalendarFilterChip(
                        label: l10n.vaccinationCalendarFilterReview,
                        selected:
                            _filter == VaccinationCalendarFilter.needsReview,
                        onSelected: () => _setFilter(
                          VaccinationCalendarFilter.needsReview,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (visibleDoses.isEmpty)
                  AppCard(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    child: Text(
                      l10n.vaccinationCalendarEmptyFilter,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  )
                else
                  for (final int months in orderedMonths) ...<Widget>[
                    AppSectionHeader(
                      key: ValueKey<String>('vaccination-age-group-$months'),
                      title: _ageGroupLabel(l10n, months),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    for (final VaccinationDoseView dose in groups[months]!)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: VaccinationDoseTile(
                          key: ValueKey<String>(
                            'vaccination-dose-${dose.id}',
                          ),
                          dose: dose,
                          showStatus: !outside,
                          onTap: () => context.push(
                            AppRoutes.vaccinationDose(dose.id),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
              ],
            );
          },
        );
      },
    );
  }

  void _setFilter(VaccinationCalendarFilter filter) {
    if (_filter == filter) {
      return;
    }
    setState(() {
      _filter = filter;
    });
  }

  Map<int, List<VaccinationDoseView>> _groupDosesByAgeStart(
    List<VaccinationDoseView> doses,
  ) {
    final Map<int, List<VaccinationDoseView>> groups =
        <int, List<VaccinationDoseView>>{};
    for (final VaccinationDoseView dose in doses) {
      groups
          .putIfAbsent(
            dose.dose.recommendedAgeStartMonths,
            () => <VaccinationDoseView>[],
          )
          .add(dose);
    }
    return groups;
  }

  /// Age-group headings are derived in presentation from the source start
  /// month; stored `display_group_es` is never used as a heading.
  String _ageGroupLabel(AppLocalizations l10n, int startMonths) {
    return switch (startMonths) {
      0 => l10n.vaccinationAgeGroupNewborn,
      2 => l10n.vaccinationAgeGroup2Months,
      4 => l10n.vaccinationAgeGroup4Months,
      6 => l10n.vaccinationAgeGroup6Months,
      7 => l10n.vaccinationAgeGroup7Months,
      12 => l10n.vaccinationAgeGroup12Months,
      18 => l10n.vaccinationAgeGroup18To23Months,
      48 => l10n.vaccinationAgeGroup4Years,
      _ => l10n.vaccinationAgeGroupMonths(startMonths),
    };
  }
}

class _CalendarFilterChip extends StatelessWidget {
  const _CalendarFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );
  }
}
