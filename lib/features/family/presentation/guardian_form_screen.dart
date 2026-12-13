import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../core/widgets/app_text_field.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/family_controller.dart';
import '../application/family_state.dart';
import '../data/models/guardian.dart';
import '../domain/family_validators.dart';

class GuardianFormScreen extends ConsumerWidget {
  const GuardianFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<FamilyState> family = ref.watch(familyControllerProvider);
    final Guardian? existing = family.value?.guardian;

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
          existing == null
              ? l10n.guardianFormCreateTitle
              : l10n.guardianFormEditTitle,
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
        data: (FamilyState state) => _GuardianForm(existing: state.guardian),
      ),
    );
  }
}

class _GuardianForm extends ConsumerStatefulWidget {
  const _GuardianForm({this.existing});

  final Guardian? existing;

  @override
  ConsumerState<_GuardianForm> createState() => _GuardianFormState();
}

class _GuardianFormState extends ConsumerState<_GuardianForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  bool _submitted = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(
      text: widget.existing?.firstName ?? '',
    );
    _lastNameController = TextEditingController(
      text: widget.existing?.lastName ?? '',
    );
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) {
      return;
    }

    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final AppLocalizations l10n = context.l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _isSaving = true);

    try {
      await ref
          .read(familyControllerProvider.notifier)
          .saveGuardian(
            existing: widget.existing,
            firstName: _firstNameController.text,
            lastName: _lastNameController.text,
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
      messenger.showSnackBar(SnackBar(content: Text(l10n.guardianFormError)));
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
            ? l10n.guardianValidationFirstNameRequired
            : l10n.guardianValidationLastNameRequired,
      PersonNameIssue.tooShort => l10n.guardianValidationNameTooShort,
      PersonNameIssue.tooLong => l10n.guardianValidationNameTooLong,
      PersonNameIssue.invalidCharacters => l10n.guardianValidationNameInvalid,
    };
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
                    l10n.guardianFormSubtitle,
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
                          Icons.shield_outlined,
                          size: 22,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.guardianFormIntroTitle,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.guardianFormIntroBody,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppBadge(
                          label: l10n.familyGuardianLocal,
                          icon: Icons.lock_outline_rounded,
                          tone: AppBadgeTone.primary,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: l10n.guardianFormFirstName,
                    hintText: l10n.guardianFormFirstNameHint,
                    controller: _firstNameController,
                    prefixIcon: Icons.person_outline_rounded,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    inputFormatters: nameFormatters,
                    autofillHints: const <String>[AutofillHints.givenName],
                    onSubmitted: (_) => FocusScope.of(context).nextFocus(),
                    validator: (String? value) =>
                        _validateName(value, isFirstName: true),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: l10n.guardianFormLastName,
                    hintText: l10n.guardianFormLastNameHint,
                    controller: _lastNameController,
                    prefixIcon: Icons.badge_outlined,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    inputFormatters: nameFormatters,
                    autofillHints: const <String>[AutofillHints.familyName],
                    onSubmitted: (_) => _submit(),
                    validator: (String? value) =>
                        _validateName(value, isFirstName: false),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: _isSaving
                        ? l10n.guardianFormSaving
                        : l10n.guardianFormSave,
                    onPressed: _isSaving ? null : _submit,
                    icon: Icons.check_rounded,
                    isLoading: _isSaving,
                    size: AppButtonSize.large,
                    expand: true,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Flexible(
                        child: Text(
                          l10n.childFormLocalNote,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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
