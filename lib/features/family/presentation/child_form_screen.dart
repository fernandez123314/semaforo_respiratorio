import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_radii.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/family_controller.dart';
import '../application/family_state.dart';
import '../data/models/child_profile.dart';
import '../data/models/guardian.dart';
import '../domain/child_presentation.dart';
import '../domain/family_validators.dart';
import 'widgets/child_avatar.dart';

class ChildFormScreen extends ConsumerWidget {
  const ChildFormScreen({this.childId, super.key});

  final int? childId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<FamilyState> family = ref.watch(familyControllerProvider);

    void goBack() {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.family);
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
          childId == null ? l10n.childFormCreateTitle : l10n.childFormEditTitle,
        ),
      ),
      body: family.when(
        loading: () => AppLoader(message: l10n.familyLoading),
        error: (Object error, StackTrace stackTrace) {
          return AppErrorState(
            title: l10n.familyErrorTitle,
            message: l10n.familyErrorBody,
            retryLabel: l10n.actionRetry,
            onRetry: () {
              ref.read(familyControllerProvider.notifier).refresh();
            },
          );
        },
        data: (FamilyState state) {
          final Guardian? guardian = state.guardian;
          if (guardian == null) {
            return AppErrorState(
              title: l10n.familyNoGuardianTitle,
              message: l10n.familyNoGuardianBody,
              retryLabel: l10n.familyNoGuardianCta,
              onRetry: () => context.go(AppRoutes.guardian),
            );
          }

          ChildProfile? existing;
          if (childId != null) {
            for (final ChildProfile child in state.children) {
              if (child.id == childId) {
                existing = child;
                break;
              }
            }
            if (existing == null) {
              return AppErrorState(
                title: l10n.childDetailNotFoundTitle,
                message: l10n.childDetailNotFoundBody,
                retryLabel: l10n.childDetailBackToFamily,
                onRetry: () => context.go(AppRoutes.family),
              );
            }
          }

          return _ChildForm(guardian: guardian, existing: existing);
        },
      ),
    );
  }
}

class _ChildForm extends ConsumerStatefulWidget {
  const _ChildForm({required this.guardian, this.existing});

  final Guardian guardian;
  final ChildProfile? existing;

  @override
  ConsumerState<_ChildForm> createState() => _ChildFormState();
}

class _ChildFormState extends ConsumerState<_ChildForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _notesController;

  DateTime? _dateOfBirth;
  ChildSex? _sex;
  String? _existingPhotoPath;
  String? _pickedPhotoPath;
  bool _removeExistingPhoto = false;
  bool _submitted = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final ChildProfile? existing = widget.existing;
    _firstNameController = TextEditingController(
      text: existing?.firstName ?? '',
    );
    _lastNameController = TextEditingController(text: existing?.lastName ?? '');
    _weightController = TextEditingController(
      text: existing?.birthWeight == null
          ? ''
          : formatMeasurement(existing!.birthWeight!),
    );
    _heightController = TextEditingController(
      text: existing?.birthHeight == null
          ? ''
          : formatMeasurement(existing!.birthHeight!),
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _dateOfBirth = existing?.dateOfBirth;
    _sex = existing?.sex;
    _existingPhotoPath = existing?.photoPath;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? get _previewPhotoPath {
    if (_pickedPhotoPath != null) {
      return _pickedPhotoPath;
    }
    if (_removeExistingPhoto) {
      return null;
    }
    return _existingPhotoPath;
  }

  bool get _existingPhotoIsMissing {
    final String? path = _existingPhotoPath;
    return path != null &&
        !_removeExistingPhoto &&
        _pickedPhotoPath == null &&
        !File(path).existsSync();
  }

  String get _initials {
    final String first = _firstNameController.text.trim();
    final String last = _lastNameController.text.trim();
    final String firstInitial = first.isEmpty ? '' : first[0];
    final String lastInitial = last.isEmpty ? '' : last[0];
    return '$firstInitial$lastInitial'.toUpperCase();
  }

  String get _previewName {
    final String first = _firstNameController.text.trim();
    final String last = _lastNameController.text.trim();
    final String full = '$first $last'.trim();
    return full.isEmpty ? context.l10n.childFormCreateTitle : full;
  }

  Future<void> _pickPhoto() async {
    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      final XFile? picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 88,
      );
      // A null result means the picker was cancelled; keep the current state.
      if (picked == null || !mounted) {
        return;
      }
      setState(() {
        _pickedPhotoPath = picked.path;
        _removeExistingPhoto = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text(l10n.childFormPhotoError)));
    }
  }

  void _removePhoto() {
    setState(() {
      _pickedPhotoPath = null;
      _removeExistingPhoto = _existingPhotoPath != null;
    });
  }

  Future<DateTime?> _selectDate() async {
    final DateTime today = AppDateUtils.dateOnly(DateTime.now());
    final DateTime firstDate = DateTime(
      today.year - 18,
      today.month,
      today.day,
    );
    final DateTime initialDate = _dateOfBirth ?? today;

    return showDatePicker(
      context: context,
      initialDate: initialDate.isAfter(today) ? today : initialDate,
      firstDate: firstDate,
      lastDate: today,
      locale: Localizations.localeOf(context),
      helpText: context.l10n.childFormDob,
      fieldLabelText: context.l10n.childFormDobHint,
      cancelText: context.l10n.actionCancel,
      confirmText: context.l10n.actionAccept,
    );
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }

    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final DateTime? dateOfBirth = _dateOfBirth;
    final ChildSex? sex = _sex;
    if (dateOfBirth == null || sex == null) {
      return;
    }
    if (validatePersonName(_firstNameController.text) != null ||
        validatePersonName(_lastNameController.text) != null) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);

    try {
      await ref
          .read(familyControllerProvider.notifier)
          .saveChild(
            existing: widget.existing,
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
            dateOfBirth: dateOfBirth,
            sex: sex,
            newPhotoSourcePath: _pickedPhotoPath,
            removePhoto: _removeExistingPhoto && _pickedPhotoPath == null,
            birthWeight: parseMeasurement(_weightController.text),
            birthHeight: parseMeasurement(_heightController.text),
            notes: _notesController.text,
          );

      if (!mounted) {
        return;
      }
      context.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.existing == null
                ? l10n.familyCreateSuccess
                : l10n.familySaveSuccess,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.childFormError)));
    }
  }

  String? _validateName(String? value, {required bool isFirstName}) {
    final AppLocalizations l10n = context.l10n;
    final PersonNameIssue? issue = validatePersonName(value);
    if (issue == null) {
      return null;
    }
    return switch (issue) {
      PersonNameIssue.empty =>
        isFirstName
            ? l10n.childValidationFirstNameRequired
            : l10n.childValidationLastNameRequired,
      PersonNameIssue.tooShort => l10n.childValidationNameTooShort,
      PersonNameIssue.tooLong => l10n.childValidationNameTooLong,
      PersonNameIssue.invalidCharacters => l10n.childValidationNameInvalid,
    };
  }

  String? _validateDate(DateTime? value) {
    final AppLocalizations l10n = context.l10n;
    final BirthDateIssue? issue = validateBirthDate(value);
    return switch (issue) {
      null => null,
      BirthDateIssue.empty => l10n.childValidationDobRequired,
      BirthDateIssue.future => l10n.childValidationDobFuture,
      BirthDateIssue.outOfRange => l10n.childValidationDobOutOfRange,
    };
  }

  String? _validateWeight(String? value) {
    final AppLocalizations l10n = context.l10n;
    return validateBirthWeight(value) == null
        ? null
        : l10n.childValidationWeightInvalid;
  }

  String? _validateHeight(String? value) {
    final AppLocalizations l10n = context.l10n;
    return validateBirthHeight(value) == null
        ? null
        : l10n.childValidationHeightInvalid;
  }

  String? _validateNotes(String? value) {
    return notesExceedLimit(value)
        ? context.l10n.childValidationNotesTooLong
        : null;
  }

  Widget _buildDateField() {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return FormField<DateTime>(
      initialValue: _dateOfBirth,
      validator: _validateDate,
      builder: (FormFieldState<DateTime> field) {
        return InkWell(
          borderRadius: BorderRadius.circular(AppRadii.md),
          onTap: () async {
            final DateTime? picked = await _selectDate();
            if (picked == null || !mounted) {
              return;
            }
            field.didChange(picked);
            setState(() => _dateOfBirth = picked);
          },
          child: InputDecorator(
            isEmpty: field.value == null,
            decoration: InputDecoration(
              labelText: l10n.childFormDob,
              floatingLabelBehavior: FloatingLabelBehavior.always,
              prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
              suffixIcon: const Icon(Icons.expand_more_rounded),
              errorText: field.errorText,
            ),
            child: Text(
              field.value == null
                  ? l10n.childFormDobHint
                  : AppDateUtils.formatShortDate(field.value!),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: field.value == null
                    ? scheme.onSurfaceVariant
                    : scheme.onSurface,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSexField() {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return FormField<ChildSex>(
      initialValue: _sex,
      validator: (ChildSex? value) =>
          value == null ? l10n.childValidationSexRequired : null,
      builder: (FormFieldState<ChildSex> field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(l10n.childFormSex, style: theme.textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final ChildSex sex in ChildSex.values)
                  ChoiceChip(
                    selected: field.value == sex,
                    onSelected: (_) {
                      field.didChange(sex);
                      setState(() => _sex = sex);
                    },
                    label: Text(childSexLabel(l10n, sex)),
                  ),
              ],
            ),
            if (field.hasError) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                field.errorText!,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPhotoField() {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final String? previewPath = _previewPhotoPath;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChildPhoto(
          photoPath: previewPath,
          initials: _initials,
          semanticLabel: l10n.familyAvatarSemantics(_previewName),
          size: 88,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                l10n.childFormPhotoHelper,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
              if (_existingPhotoIsMissing) ...<Widget>[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  l10n.childFormPhotoMissing,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  OutlinedButton.icon(
                    onPressed: _pickPhoto,
                    icon: const Icon(
                      Icons.add_photo_alternate_outlined,
                      size: 18,
                    ),
                    label: Text(
                      previewPath == null
                          ? l10n.childFormPhotoAdd
                          : l10n.childFormPhotoChange,
                    ),
                  ),
                  if (previewPath != null)
                    TextButton(
                      onPressed: _removePhoto,
                      style: TextButton.styleFrom(
                        foregroundColor: scheme.error,
                      ),
                      child: Text(l10n.childFormPhotoRemove),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMeasurements() {
    final AppLocalizations l10n = context.l10n;

    final Widget weightField = AppTextField(
      label: l10n.childFormWeight,
      hintText: l10n.childFormWeightHint,
      controller: _weightController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      ],
      validator: _validateWeight,
    );

    final Widget heightField = AppTextField(
      label: l10n.childFormHeight,
      hintText: l10n.childFormHeightHint,
      controller: _heightController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
      ],
      validator: _validateHeight,
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= 520) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: weightField),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: heightField),
            ],
          );
        }
        return Column(
          children: <Widget>[
            weightField,
            const SizedBox(height: AppSpacing.md),
            heightField,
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
    final List<TextInputFormatter> nameFormatters = <TextInputFormatter>[
      FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ' -]")),
    ];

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
                    l10n.childFormSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppCard(
                    color: scheme.surfaceContainerLow,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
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
                            l10n.childFormLocalNote,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.childFormSectionIdentity,
                    children: <Widget>[
                      AppTextField(
                        label: l10n.childFormFirstName,
                        controller: _firstNameController,
                        prefixIcon: Icons.person_outline_rounded,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        inputFormatters: nameFormatters,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                        validator: (String? value) =>
                            _validateName(value, isFirstName: true),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: l10n.childFormLastName,
                        controller: _lastNameController,
                        prefixIcon: Icons.badge_outlined,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        inputFormatters: nameFormatters,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                        validator: (String? value) =>
                            _validateName(value, isFirstName: false),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _buildDateField(),
                      const SizedBox(height: AppSpacing.md),
                      _buildSexField(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.childFormSectionPhoto,
                    optionalLabel: l10n.childFormOptional,
                    children: <Widget>[_buildPhotoField()],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.childFormSectionBirth,
                    optionalLabel: l10n.childFormOptional,
                    children: <Widget>[_buildMeasurements()],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _FormSection(
                    title: l10n.childFormSectionNotes,
                    optionalLabel: l10n.childFormOptional,
                    children: <Widget>[
                      AppTextField(
                        label: l10n.childFormNotes,
                        hintText: l10n.childFormNotesHint,
                        helperText: l10n.childFormNotesHelper,
                        controller: _notesController,
                        maxLines: 4,
                        maxLength: maxChildNotesLength,
                        textCapitalization: TextCapitalization.sentences,
                        validator: _validateNotes,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: _isSaving
                        ? l10n.childFormSaving
                        : widget.existing == null
                        ? l10n.childFormSaveCreate
                        : l10n.childFormSaveEdit,
                    onPressed: _isSaving ? null : _submit,
                    icon: Icons.check_rounded,
                    isLoading: _isSaving,
                    size: AppButtonSize.large,
                    expand: true,
                  ),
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
  const _FormSection({
    required this.title,
    required this.children,
    this.optionalLabel,
  });

  final String title;
  final List<Widget> children;
  final String? optionalLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
            if (optionalLabel != null)
              AppBadge(label: optionalLabel!, tone: AppBadgeTone.neutral),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ...children,
      ],
    );
  }
}
