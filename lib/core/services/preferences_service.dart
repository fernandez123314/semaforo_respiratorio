import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local preference access used by the presentation layer.
abstract interface class PreferencesService {
  bool get onboardingCompleted;
  ThemeMode get themeMode;
  Locale get locale;

  Future<void> setOnboardingCompleted({required bool value});
  Future<void> setThemeMode(ThemeMode value);
  Future<void> setLocale(Locale value);
}

/// Small, local-only preferences service.
///
/// Only onboarding progress, appearance and language are stored in Phase 1.
/// No child or guardian data is collected yet.
final class SharedPreferencesService implements PreferencesService {
  SharedPreferencesService(this._preferences);

  final SharedPreferences _preferences;

  static const String _onboardingCompletedKey = 'onboarding_completed';
  static const String _themeModeKey = 'theme_mode';
  static const String _localeKey = 'locale';

  @override
  bool get onboardingCompleted {
    return _preferences.getBool(_onboardingCompletedKey) ?? false;
  }

  @override
  ThemeMode get themeMode {
    return switch (_preferences.getString(_themeModeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  @override
  Locale get locale {
    final String? stored = _preferences.getString(_localeKey);
    if (stored == null || stored.isEmpty) {
      return const Locale('es');
    }
    return Locale(stored);
  }

  @override
  Future<void> setOnboardingCompleted({required bool value}) {
    return _preferences.setBool(_onboardingCompletedKey, value);
  }

  @override
  Future<void> setThemeMode(ThemeMode value) {
    return _preferences.setString(_themeModeKey, value.name);
  }

  @override
  Future<void> setLocale(Locale value) {
    return _preferences.setString(_localeKey, value.languageCode);
  }
}
