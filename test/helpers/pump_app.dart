import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/app/app.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpSemaforoApp(
  WidgetTester tester, {
  bool onboardingCompleted = false,
  Size size = const Size(412, 915),
  double textScaleFactor = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  SharedPreferences.setMockInitialValues(<String, Object>{
    'onboarding_completed': onboardingCompleted,
  });
  final SharedPreferences preferences = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
      ],
      child: const SemaforoApp(),
    ),
  );
  await tester.pumpAndSettle();
}
