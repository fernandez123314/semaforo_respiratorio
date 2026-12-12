import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<ProviderContainer> createContainer() async {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('onboarding completion is persisted locally', () async {
    final ProviderContainer container = await createContainer();
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    expect(container.read(appSettingsProvider).onboardingCompleted, isFalse);

    await container.read(appSettingsProvider.notifier).completeOnboarding();

    expect(container.read(appSettingsProvider).onboardingCompleted, isTrue);
    expect(preferences.getBool('onboarding_completed'), isTrue);
  });

  test('theme mode is persisted and restored', () async {
    final ProviderContainer container = await createContainer();
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    await container
        .read(appSettingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);

    expect(container.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(preferences.getString('theme_mode'), 'dark');
  });

  test('quechua is not activated before validation', () async {
    final ProviderContainer container = await createContainer();
    final SharedPreferences preferences = await SharedPreferences.getInstance();

    await container
        .read(appSettingsProvider.notifier)
        .setLocale(const Locale('qu'));

    expect(container.read(appSettingsProvider).locale.languageCode, 'es');
    expect(preferences.getString('locale'), isNull);
  });
}
