import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/l10n_extensions.dart';
import '../core/services/app_settings_controller.dart';
import '../core/theme/app_theme.dart';
import '../features/vaccination/application/vaccination_card_lost_data_recovery.dart';
import '../features/vaccination/application/vaccination_card_lost_data_recovery_providers.dart';
import '../l10n/generated/app_localizations.dart';
import 'router.dart';

class SemaforoApp extends ConsumerStatefulWidget {
  const SemaforoApp({super.key});

  @override
  ConsumerState<SemaforoApp> createState() => _SemaforoAppState();
}

class _SemaforoAppState extends ConsumerState<SemaforoApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  String? _pendingFeedbackMessage;
  VaccinationCardLostDataRecoveryResult? _lastEnqueuedResult;
  int _feedbackRetryCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final VaccinationCardLostDataRecoveryResult? current = ref.read(
        vaccinationCardLostDataRecoveryProvider,
      );
      if (current != null) {
        _enqueueRecoveryFeedback(current, ref.read(appSettingsProvider).locale);
      }
      _flushPendingFeedback();
    });
  }

  void _enqueueRecoveryFeedback(
    VaccinationCardLostDataRecoveryResult result,
    Locale locale,
  ) {
    if (!result.shouldNotify || identical(result, _lastEnqueuedResult)) {
      return;
    }
    _lastEnqueuedResult = result;
    final AppLocalizations l10n = lookupAppLocalizations(locale);
    _pendingFeedbackMessage = _feedbackMessage(l10n, result);
    _feedbackRetryCount = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushPendingFeedback();
    });
  }

  void _flushPendingFeedback() {
    final String? message = _pendingFeedbackMessage;
    if (message == null || !mounted) {
      return;
    }
    final ScaffoldMessengerState? messenger =
        _scaffoldMessengerKey.currentState;
    if (messenger == null) {
      if (_feedbackRetryCount < 5) {
        _feedbackRetryCount++;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _flushPendingFeedback();
        });
      }
      return;
    }
    _pendingFeedbackMessage = null;
    _feedbackRetryCount = 0;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  String _feedbackMessage(
    AppLocalizations l10n,
    VaccinationCardLostDataRecoveryResult result,
  ) {
    final String primary;
    switch (result.status) {
      case VaccinationCardLostDataRecoveryStatus.noLostData:
        return '';
      case VaccinationCardLostDataRecoveryStatus.recovered:
        primary = result.recoveredCount == 1
            ? l10n.vaccinationCardLostDataRecoveredOne
            : l10n.vaccinationCardLostDataRecoveredMany(result.recoveredCount);
      case VaccinationCardLostDataRecoveryStatus.partialRecovery:
        primary = l10n.vaccinationCardLostDataPartial(
          result.recoveredCount,
          result.inputCount,
        );
      case VaccinationCardLostDataRecoveryStatus.capacityReached:
        primary = l10n.vaccinationCardLostDataCapacityReached;
      case VaccinationCardLostDataRecoveryStatus.invalidFiles:
        primary = l10n.vaccinationCardLostDataInvalid;
      case VaccinationCardLostDataRecoveryStatus.childUnavailable:
        primary = l10n.vaccinationCardLostDataChildUnavailable;
      case VaccinationCardLostDataRecoveryStatus.pickerException:
        primary = l10n.vaccinationCardLostDataPickerException;
      case VaccinationCardLostDataRecoveryStatus.unexpectedFailure:
        primary = l10n.vaccinationCardLostDataFailure;
    }
    if (result.hasPendingCleanup) {
      return '$primary ${l10n.vaccinationCardLostDataCleanupPendingNotice}';
    }
    return primary;
  }

  @override
  Widget build(BuildContext context) {
    final AppSettings settings = ref.watch(appSettingsProvider);
    final GoRouter router = ref.watch(appRouterProvider);

    ref.listen<VaccinationCardLostDataRecoveryResult?>(
      vaccinationCardLostDataRecoveryProvider,
      (
        VaccinationCardLostDataRecoveryResult? previous,
        VaccinationCardLostDataRecoveryResult? next,
      ) {
        if (next == null) {
          return;
        }
        _enqueueRecoveryFeedback(next, ref.read(appSettingsProvider).locale);
      },
    );

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      onGenerateTitle: (BuildContext context) => context.l10n.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: Curves.easeOutCubic,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final bool isDark = theme.brightness == Brightness.dark;
        final SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: theme.colorScheme.surface,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
          systemNavigationBarDividerColor: theme.colorScheme.surface,
        );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
