import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../family/application/family_state.dart';
import '../../family/data/models/child_profile.dart';
import '../application/vaccination_providers.dart';
import '../application/vaccination_record_controller.dart';
import '../application/vaccination_view_models.dart';
import '../data/models/child_vaccination_record.dart';
import '../data/models/vaccination_record_mutation.dart';
import '../domain/calendar_date.dart';
import '../domain/vaccination_record_rules.dart';
import 'widgets/vaccination_child_header.dart';

class VaccinationRecordFormScreen extends ConsumerWidget {
  const VaccinationRecordFormScreen({this.doseId, this.recordId, super.key});

  final String? doseId;
  final int? recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final bool isEditing = recordId != null;

    return VaccinationActiveChildScaffold(
      title: isEditing
          ? l10n.vaccinationRecordFormEditTitle
          : l10n.vaccinationRecordFormRegisterTitle,
      fallbackLocation: AppRoutes.vaccination,
      builder:
          (
            BuildContext context,
            WidgetRef ref,
            FamilyState state,
            ChildProfile child,
          ) {
            final VaccinationChildQuery query = VaccinationChildQuery(
              childId: child.id,
              dateOfBirth: child.dateOfBirth,
            );
            final AsyncValue<VaccinationChildOverview> overviewAsync = ref
                .watch(vaccinationChildOverviewProvider(query));

            return overviewAsync.when(
              loading: () => AppLoader(message: l10n.vaccinationLoading),
              error: (Object error, StackTrace stackTrace) {
                return AppErrorState(
                  title: l10n.vaccinationErrorTitle,
                  message: l10n.vaccinationErrorBody,
                  retryLabel: l10n.actionRetry,
                  onRetry: () {
                    ref.invalidate(vaccinationChildOverviewProvider(query));
                    ref.invalidate(
                      childVaccinationRecordsProvider(child.id),
                    );
                  },
                );
              },
              data: (VaccinationChildOverview overview) {
                return _buildContent(context, ref, l10n, child, overview);
              },
            );
          },
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ChildProfile child,
    VaccinationChildOverview overview,
  ) {
    if (recordId != null) {
      ChildVaccinationRecord? existing;
      for (final ChildVaccinationRecord record
          in overview.recordsByDoseId.values) {
        if (record.id == recordId) {
          existing = record;
          break;
        }
      }
      if (existing == null) {
        return AppErrorState(
          title: l10n.vaccinationRecordNotFoundTitle,
          message: l10n.vaccinationRecordNotFoundBody,
          retryLabel: l10n.vaccinationHistoryAction,
          onRetry: () =>
              context.pushReplacement(AppRoutes.vaccinationHistory),
        );
      }
      return _VaccinationRecordForm(
        key: ValueKey<int>(existing.id),
        child: child,
        dose: overview.doseById(existing.scheduledDoseId),
        existing: existing,
      );
    }

    final String? requestedDoseId = doseId;
    final VaccinationDoseView? dose = requestedDoseId == null
        ? null
        : overview.doseById(requestedDoseId);
    if (dose == null) {
      return AppErrorState(
        title: l10n.vaccinationDoseNotFoundTitle,
        message: l10n.vaccinationDoseNotFoundBody,
        retryLabel: l10n.vaccinationSeeCalendar,
        onRetry: () => context.pushReplacement(AppRoutes.vaccinationCalendar),
      );
    }

    final ChildVaccinationRecord? existingForDose = dose.record;
    if (existingForDose != null) {
      return AppErrorState(
        title: l10n.vaccinationRecordDuplicateTitle,
        message: l10n.vaccinationRecordDuplicateBody,
        retryLabel: l10n.vaccinationRecordEditAction,
        onRetry: () => context.pushReplacement(
          AppRoutes.vaccinationRecordEdit(existingForDose.id),
        ),
      );
    }

    final CalendarDate today = ref.watch(todayProvider);
    if (isNewVaccinationRecordRestricted(
      dateOfBirth: child.dateOfBirth,
      today: today,
    )) {
      return AppErrorState(
        title: l10n.vaccinationRecordRestrictedTitle,
        message: l10n.vaccinationRecordRestrictedBody,
        retryLabel: l10n.vaccinationHistoryAction,
        onRetry: () =>
            context.pushReplacement(AppRoutes.vaccinationHistory),
      );
    }

    return _VaccinationRecordForm(
      key: ValueKey<String>('new-${dose.id}'),
      child: child,
      dose: dose,
    );
  }
}

class _VaccinationRecordForm extends ConsumerStatefulWidget {
  const _VaccinationRecordForm({
    required this.child,
    required this.dose,
    this.existing,
    super.key,
  });

  final ChildProfile child;
  final VaccinationDoseView? dose;
  final ChildVaccinationRecord? existing;

  @override
  ConsumerState<_VaccinationRecordForm> createState() =>
      _VaccinationRecordFormState();
}

class _VaccinationRecordFormState
    extends ConsumerState<_VaccinationRecordForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _facilityController;
  late final TextEditingController _notesController;
  late VaccinationRecordDatePrecision _precision;
  late VaccinationRecordOrigin _origin;
  CalendarDate? _date;
  bool _submitted = false;
  bool _isSaving = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    final ChildVaccinationRecord? existing = widget.existing;
    if (existing != null) {
      _precision =
          VaccinationRecordDatePrecision.tryFromStorage(
            existing.datePrecision,
          ) ??
          VaccinationRecordDatePrecision.unknown;
      _origin =
          VaccinationRecordOrigin.tryFromStorage(existing.origin) ??
          VaccinationRecordOrigin.caregiver;
      _date = recordCalendarDate(existing);
      _facilityController = TextEditingController(
        text: existing.healthFacility ?? '',
      );
      _notesController = TextEditingController(text: existing.notes ?? '');
    } else {
      _precision = VaccinationRecordDatePrecision.exact;
      _origin = VaccinationRecordOrigin.caregiver;
      _date = null;
      _facilityController = TextEditingController();
      _notesController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _facilityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _dateIssueText(
    AppLocalizations l10n,
    CalendarDate? date,
    CalendarDate today,
  ) {
    final VaccinationRecordDateIssue? issue = validateVaccinationRecordDate(
      precision: _precision,
      date: date,
      dateOfBirth: CalendarDate.fromDateTime(widget.child.dateOfBirth),
      today: today,
    );
    return switch (issue) {
      null => null,
      VaccinationRecordDateIssue.required =>
        l10n.vaccinationRecordValidationDateRequired,
      VaccinationRecordDateIssue.beforeDateOfBirth =>
        l10n.vaccinationRecordValidationDateBeforeBirth,
      VaccinationRecordDateIssue.afterToday =>
        l10n.vaccinationRecordValidationDateAfterToday,
    };
  }

  String _precisionLabel(
    AppLocalizations l10n,
    VaccinationRecordDatePrecision precision,
  ) {
    return switch (precision) {
      VaccinationRecordDatePrecision.exact =>
        l10n.vaccinationRecordFormPrecisionExact,
      VaccinationRecordDatePrecision.estimated =>
        l10n.vaccinationRecordFormPrecisionEstimated,
      VaccinationRecordDatePrecision.unknown =>
        l10n.vaccinationRecordFormPrecisionUnknown,
    };
  }

  String _originLabel(
    AppLocalizations l10n,
    VaccinationRecordOrigin origin,
  ) {
    return switch (origin) {
      VaccinationRecordOrigin.caregiver =>
        l10n.vaccinationRecordOriginCaregiver,
      VaccinationRecordOrigin.physicalCard =>
        l10n.vaccinationRecordOriginPhysicalCard,
    };
  }

  String get _doseVaccineName {
    return widget.dose?.vaccineName ?? widget.existing?.vaccineId ?? '';
  }

  String get _doseLabel {
    return widget.dose?.doseLabel ?? widget.existing?.scheduledDoseId ?? '';
  }

  Future<CalendarDate?> _selectDate({
    required CalendarDate today,
  }) async {
    final DateTime lastDate = DateTime(today.year, today.month, today.day);
    DateTime firstDate = AppDateUtils.dateOnly(widget.child.dateOfBirth);
    if (firstDate.isAfter(lastDate)) {
      firstDate = lastDate;
    }

    final CalendarDate? selected = _date;
    DateTime initialDate = selected == null
        ? lastDate
        : DateTime(selected.year, selected.month, selected.day);
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    }
    if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final AppLocalizations l10n = context.l10n;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      currentDate: lastDate,
      locale: Localizations.localeOf(context),
      helpText: l10n.vaccinationRecordFormDateLabel,
      fieldLabelText: l10n.vaccinationRecordFormDateLabel,
      cancelText: l10n.actionCancel,
      confirmText: l10n.actionAccept,
    );
    return picked == null ? null : CalendarDate.fromDateTime(picked);
  }

  Future<void> _submit() async {
    if (_isSaving || _isDeleting) {
      return;
    }
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final CalendarDate? administeredOn =
        _precision == VaccinationRecordDatePrecision.unknown ? null : _date;
    if (_precision != VaccinationRecordDatePrecision.unknown &&
        administeredOn == null) {
      return;
    }

    final VaccinationRecordUpdate update = VaccinationRecordUpdate(
      administeredOn: administeredOn,
      datePrecision: _precision,
      healthFacility: _facilityController.text,
      notes: _notesController.text,
      origin: _origin,
    );
    setState(() => _isSaving = true);

    try {
      if (widget.existing == null) {
        final VaccinationDoseView? dose = widget.dose;
        if (dose == null) {
          throw StateError('Dose data unavailable.');
        }
        await ref
            .read(vaccinationRecordControllerProvider)
            .createRecord(
              VaccinationRecordDraft(
                childId: widget.child.id,
                scheduleVersionId: dose.dose.scheduleVersionId,
                scheduledDoseId: dose.id,
                vaccineId: dose.dose.vaccineId,
                administeredOn: administeredOn,
                datePrecision: _precision,
                healthFacility: _facilityController.text,
                notes: _notesController.text,
                origin: _origin,
              ),
            );
        if (!mounted) {
          return;
        }
        context.pop();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.vaccinationRecordSaveSuccess)),
        );
      } else {
        await ref
            .read(vaccinationRecordControllerProvider)
            .updateRecord(existing: widget.existing!, update: update);
        if (!mounted) {
          return;
        }
        context.pop();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.vaccinationRecordUpdateSuccess)),
        );
      }
    } on VaccinationRecordCreationRestrictedException {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordRestrictedBody)),
      );
    } on DuplicateVaccinationRecordException {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordDuplicateBody)),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordSaveError)),
      );
    }
  }

  Future<void> _delete() async {
    final ChildVaccinationRecord? existing = widget.existing;
    if (existing == null || _isSaving || _isDeleting) {
      return;
    }
    final AppLocalizations l10n = context.l10n;
    final bool? confirmed = await AppDialog.show(
      context,
      title: l10n.vaccinationRecordDeleteConfirmTitle,
      message: l10n.vaccinationRecordDeleteConfirmBody,
      confirmLabel: l10n.vaccinationRecordDeleteConfirmAction,
      cancelLabel: l10n.actionCancel,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isDeleting = true);
    try {
      await ref
          .read(vaccinationRecordControllerProvider)
          .deleteRecord(existing);
      if (!mounted) {
        return;
      }
      context.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordDeleteSuccess)),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.vaccinationRecordDeleteError)),
      );
    }
  }

  Widget _buildDateField(AppLocalizations l10n, CalendarDate today) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return FormField<CalendarDate>(
      initialValue: _date,
      validator: (CalendarDate? value) => _dateIssueText(l10n, value, today),
      builder: (FormFieldState<CalendarDate> field) {
        final bool isUnknown =
            _precision == VaccinationRecordDatePrecision.unknown;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.vaccinationRecordFormPrecisionLabel,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final VaccinationRecordDatePrecision precision
                    in VaccinationRecordDatePrecision.values)
                  ChoiceChip(
                    label: Text(_precisionLabel(l10n, precision)),
                    selected: _precision == precision,
                    onSelected: (_) {
                      setState(() {
                        _precision = precision;
                        if (precision ==
                            VaccinationRecordDatePrecision.unknown) {
                          _date = null;
                        }
                      });
                      field.didChange(
                        precision == VaccinationRecordDatePrecision.unknown
                            ? null
                            : _date,
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (isUnknown)
              AppCard(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  l10n.vaccinationRecordFormDateUnknownNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(AppRadii.md),
                onTap: () async {
                  final CalendarDate? picked = await _selectDate(
                    today: today,
                  );
                  if (picked == null || !mounted) {
                    return;
                  }
                  setState(() => _date = picked);
                  field.didChange(picked);
                },
                child: InputDecorator(
                  isEmpty: _date == null,
                  decoration: InputDecoration(
                    labelText: l10n.vaccinationRecordFormDateLabel,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    prefixIcon: const Icon(
                      Icons.calendar_today_outlined,
                      size: 20,
                    ),
                    suffixIcon: const Icon(Icons.expand_more_rounded),
                    errorText: field.errorText,
                  ),
                  child: Text(
                    _date == null
                        ? l10n.vaccinationRecordFormDateHint
                        : AppDateUtils.formatShortDate(
                            DateTime(_date!.year, _date!.month, _date!.day),
                          ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: _date == null
                          ? scheme.onSurfaceVariant
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AppLocalizations l10n = context.l10n;
    final CalendarDate today = ref.watch(todayProvider);
    final bool busy = _isSaving || _isDeleting;

    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            autovalidateMode: _submitted
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.vaccinationRecordFormSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    color: scheme.surfaceContainerLow,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _doseVaccineName,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          _doseLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 20,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.vaccinationRecordFormLocalNote,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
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
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.vaccinationRecordFormSectionDate,
                    children: <Widget>[_buildDateField(l10n, today)],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.vaccinationRecordFormSectionDetails,
                    children: <Widget>[
                      Text(
                        l10n.vaccinationRecordFormOriginLabel,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          for (final VaccinationRecordOrigin origin
                              in VaccinationRecordOrigin.values)
                            ChoiceChip(
                              label: Text(_originLabel(l10n, origin)),
                              selected: _origin == origin,
                              onSelected: (_) =>
                                  setState(() => _origin = origin),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        l10n.vaccinationRecordFormOriginHelper,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.vaccinationRecordFormFacilityLabel,
                        hintText: l10n.vaccinationRecordFormFacilityHint,
                        controller: _facilityController,
                        prefixIcon: Icons.local_hospital_outlined,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) =>
                            FocusScope.of(context).nextFocus(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.vaccinationRecordFormNotesLabel,
                        hintText: l10n.vaccinationRecordFormNotesHint,
                        helperText: l10n.vaccinationRecordFormNotesHelper,
                        controller: _notesController,
                        maxLines: 4,
                        maxLength: maxVaccinationRecordNotesLength,
                        textCapitalization: TextCapitalization.sentences,
                        validator: (String? value) =>
                            exceedsVaccinationRecordNotesLimit(value)
                            ? l10n.vaccinationRecordValidationNotesTooLong
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: _isSaving
                        ? l10n.vaccinationRecordFormSaving
                        : widget.existing == null
                        ? l10n.vaccinationRecordFormSaveCreate
                        : l10n.vaccinationRecordFormSaveEdit,
                    onPressed: busy ? null : _submit,
                    icon: Icons.check_rounded,
                    isLoading: _isSaving,
                    size: AppButtonSize.large,
                    expand: true,
                  ),
                  if (widget.existing != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: l10n.vaccinationRecordDeleteAction,
                      icon: Icons.delete_outline_rounded,
                      variant: AppButtonVariant.danger,
                      onPressed: busy ? null : _delete,
                      isLoading: _isDeleting,
                      expand: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...children,
      ],
    );
  }
}
