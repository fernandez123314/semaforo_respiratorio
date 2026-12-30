import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_view_models.dart';
import '../data/models/schedule_version.dart';
import '../data/models/scheduled_dose.dart';
import '../data/models/source_table_row.dart';
import '../domain/vaccination_dose_rule.dart';
import 'widgets/vaccination_child_header.dart';
import 'widgets/vaccination_status_badge.dart';

class VaccinationSourcesScreen extends ConsumerWidget {
  const VaccinationSourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<VaccinationScheduleData> scheduleAsync = ref.watch(
      vaccinationScheduleProvider,
    );

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.vaccination);
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: goBack,
          tooltip: l10n.semanticsBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(
          l10n.vaccinationSourcesTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: scheduleAsync.when(
        loading: () => AppLoader(message: l10n.vaccinationLoading),
        error: (Object error, StackTrace stackTrace) {
          return AppErrorState(
            title: l10n.vaccinationErrorTitle,
            message: l10n.vaccinationErrorBody,
            retryLabel: l10n.actionRetry,
            onRetry: () => ref.invalidate(vaccinationScheduleProvider),
          );
        },
        data: (VaccinationScheduleData schedule) {
          final ScheduleVersion active = schedule.activeVersion;
          final List<ScheduleVersion> announced = schedule.versions
              .where((ScheduleVersion version) => !version.isActive)
              .toList(growable: false);
          final Map<DoseBlockReason, int> restrictionCounts =
              <DoseBlockReason, int>{};
          for (final ScheduledDose dose in schedule.doses) {
            final DoseBlockReason? reason = DoseBlockReason.fromStorage(
              dose.calculationBlockReason,
            );
            if (reason != null && reason != DoseBlockReason.none) {
              restrictionCounts[reason] = (restrictionCounts[reason] ?? 0) + 1;
            }
          }

          return VaccinationPageBody(
            children: <Widget>[
              Text(
                l10n.vaccinationSourcesIntro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _VersionCard(
                version: active,
                badgeLabel: l10n.vaccinationSourcesActiveBadge,
                badgeIcon: Icons.verified_outlined,
                badgeTone: AppBadgeTone.success,
              ),
              for (final ScheduleVersion version in announced) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                _VersionCard(
                  version: version,
                  badgeLabel: l10n.vaccinationSourcesAnnouncedBadge,
                  badgeIcon: Icons.schedule_rounded,
                  badgeTone: AppBadgeTone.warning,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.vaccinationSourcesCounts,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(
                title: l10n.vaccinationSourcesRestrictionsTitle,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.vaccinationSourcesRestrictionsBody,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final DoseBlockReason reason
                        in DoseBlockReason.values)
                      if (reason != DoseBlockReason.none &&
                          restrictionCounts[reason] != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.xs,
                          ),
                          child: Text(
                            l10n.vaccinationSourcesRestrictionCount(
                              doseBlockReasonText(l10n, reason).replaceFirst(
                                RegExp(r'\.+$'),
                                '',
                              ),
                              restrictionCounts[reason]!,
                            ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(height: 1.45),
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionHeader(title: l10n.vaccinationSourcesRowsTitle),
              const SizedBox(height: AppSpacing.sm),
              for (final VaccinationSourceGroup group
                  in schedule.sourceGroups) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        group.vaccineName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (int index = 0; index < group.rows.length; index++)
                        _SourceRowBlock(
                          row: group.rows[index],
                          dose: schedule.dosesBySourceRowId[group.rows[index].id],
                          showDivider: index > 0,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.version,
    required this.badgeLabel,
    required this.badgeIcon,
    required this.badgeTone,
  });

  final ScheduleVersion version;
  final String badgeLabel;
  final IconData badgeIcon;
  final AppBadgeTone badgeTone;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final String effective;
    if (version.effectiveFrom == null && version.effectiveTo == null) {
      effective = l10n.vaccinationSourcesVersionNotEffective;
    } else if (version.effectiveTo == null) {
      effective = version.effectiveFrom!;
    } else if (version.effectiveFrom == null) {
      effective = version.effectiveTo!;
    } else {
      effective = '${version.effectiveFrom} – ${version.effectiveTo}';
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      borderColor: badgeTone == AppBadgeTone.warning
          ? scheme.outlineVariant
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              AppBadge(label: badgeLabel, icon: badgeIcon, tone: badgeTone),
              Text(
                version.id,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(version.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.vaccinationSourcesVersionIssuer,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            version.issuer,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          const SizedBox(height: AppSpacing.xs),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionTitle,
            value: version.title,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionEdition,
            value: version.edition ?? l10n.vaccinationNoValue,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionYear,
            value: version.publicationYear?.toString() ?? l10n.vaccinationNoValue,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionReference,
            value: version.regulatoryReference ?? l10n.vaccinationNoValue,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionDocument,
            value: version.sourceDocumentPath ?? l10n.vaccinationNoValue,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionPublication,
            value: version.publicationDate ?? l10n.vaccinationNoValue,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionEffective,
            value: effective,
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionStatus,
            value: _verificationText(l10n, version.verificationStatus),
          ),
          _MetadataPair(
            label: l10n.vaccinationSourcesVersionNotes,
            value: version.notes ?? l10n.vaccinationNoValue,
          ),
          if (!version.isActive) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            VaccinationNoteText(
              message: l10n.vaccinationSourcesNotSelectable,
              icon: Icons.block_rounded,
            ),
          ],
        ],
      ),
    );
  }

  String _verificationText(AppLocalizations l10n, String rawStatus) {
    return switch (rawStatus) {
      'verified_transcription' =>
        l10n.vaccinationSourcesStatusVerifiedTranscription,
      'announced_not_effective' =>
        l10n.vaccinationSourcesStatusAnnouncedNotEffective,
      _ => l10n.vaccinationSourcesTranscriptionNeedsReview,
    };
  }
}

class _MetadataPair extends StatelessWidget {
  const _MetadataPair({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Column(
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
          Text(value, style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}

class _SourceRowBlock extends StatelessWidget {
  const _SourceRowBlock({
    required this.row,
    required this.dose,
    required this.showDivider,
  });

  final SourceTableRow row;
  final ScheduledDose? dose;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final DoseBlockReason? blockReason = dose == null
        ? null
        : DoseBlockReason.fromStorage(dose!.calculationBlockReason);
    final bool hasRestriction =
        blockReason != null && blockReason != DoseBlockReason.none;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showDivider) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(
          l10n.vaccinationSourcesRowTitle(
            row.sourceRowIndex,
            row.doseLabelSource,
            row.sourcePage,
          ),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        AppBadge(
          label: row.inChildCalendar
              ? l10n.vaccinationSourcesRowInCalendar
              : l10n.vaccinationSourcesRowOutsideCalendar,
          icon: row.inChildCalendar
              ? Icons.check_circle_outline_rounded
              : Icons.info_outline_rounded,
          tone: row.inChildCalendar
              ? AppBadgeTone.neutral
              : AppBadgeTone.warning,
        ),
        if (hasRestriction) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.vaccinationSourcesRowRestriction(
              doseBlockReasonText(l10n, blockReason),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        _MetadataPair(label: l10n.vaccinationSourcesRowAge, value: row.ageTextSource),
        _MetadataPair(
          label: l10n.vaccinationSourcesRowInterval,
          value:
              row.intervalTextSource?.trim().isNotEmpty == true
              ? row.intervalTextSource!
              : l10n.vaccinationNoValue,
        ),
        _MetadataPair(
          label: l10n.vaccinationSourcesRowConsiderations,
          value:
              row.considerationsTextSource?.trim().isNotEmpty == true
              ? row.considerationsTextSource!
              : l10n.vaccinationNoValue,
        ),
        if (row.notes?.trim().isNotEmpty == true) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            row.notes!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}
