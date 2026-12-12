import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preferences_service.dart';

/// Overridden in `main.dart` with the initialized local preferences service.
final Provider<PreferencesService> preferencesServiceProvider =
    Provider<PreferencesService>((ref) {
      throw StateError('PreferencesService must be overridden at startup.');
    });

@immutable
class AppSettings {
  const AppSettings({
    required this.onboardingCompleted,
    required this.themeMode,
    required this.locale,
  });

  final bool onboardingCompleted;
  final ThemeMode themeMode;
  final Locale locale;

  AppSettings copyWith({
    bool? onboardingCompleted,
    ThemeMode? themeMode,
    Locale? locale,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
    );
  }
}

class AppSettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final PreferencesService preferences = ref.watch(
      preferencesServiceProvider,
    );

    return AppSettings(
      onboardingCompleted: preferences.onboardingCompleted,
      themeMode: preferences.themeMode,
      locale: preferences.locale,
    );
  }

  Future<void> completeOnboarding() async {
    final PreferencesService preferences = ref.read(
      preferencesServiceProvider,
    );
    await preferences.setOnboardingCompleted(value: true);
    state = state.copyWith(onboardingCompleted: true);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state.themeMode == mode) {
      return;
    }

    final PreferencesService preferences = ref.read(
      preferencesServiceProvider,
    );
    await preferences.setThemeMode(mode);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setLocale(Locale locale) async {
    // Spanish is the only active language until Quechua is professionally
    // validated in Phase 11.
    if (state.locale == locale || locale.languageCode != 'es') {
      return;
    }

    final PreferencesService preferences = ref.read(
      preferencesServiceProvider,
    );
    await preferences.setLocale(locale);
    state = state.copyWith(locale: locale);
  }
}

final NotifierProvider<AppSettingsController, AppSettings> appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

final Provider<ThemeMode> themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appSettingsProvider).themeMode;
});

final Provider<Locale> localeProvider = Provider<Locale>((ref) {
  return ref.watch(appSettingsProvider).locale;
});
