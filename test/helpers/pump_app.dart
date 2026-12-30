import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/app/app.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/photo_storage.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _ffiInitialized = false;

void _ensureFfi() {
  if (_ffiInitialized) {
    return;
  }
  sqfliteFfiInit();
  _ffiInitialized = true;
}

/// Opens an isolated SQLite database for unit and widget tests.
///
/// Widget tests run inside a fake-async zone, so the isolate-backed FFI factory
/// can leave the family provider stuck on its loading future. The no-isolate
/// factory keeps database work on the test event loop.
Future<AppDatabase> openTestDatabase({String? path}) async {
  _ensureFfi();
  return AppDatabase.open(
    factory: databaseFactoryFfiNoIsolate,
    path: path ?? inMemoryDatabasePath,
  );
}

class TestAppHarness {
  const TestAppHarness({
    required this.database,
    required this.preferences,
    required this.photoStorage,
    required this.photoDirectory,
  });

  final AppDatabase database;
  final SharedPreferences preferences;
  final PhotoStorage photoStorage;
  final Directory photoDirectory;
}

Future<TestAppHarness> pumpSemaforoApp(
  WidgetTester tester, {
  bool onboardingCompleted = false,
  Size size = const Size(412, 915),
  double textScaleFactor = 1,
  AppDatabase? database,
  PhotoStorage? photoStorage,
  Map<String, Object> initialPreferences = const <String, Object>{},
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  SharedPreferences.setMockInitialValues(<String, Object>{
    ...initialPreferences,
    'onboarding_completed': onboardingCompleted,
  });
  final SharedPreferences preferences = await SharedPreferences.getInstance();
  final AppDatabase appDatabase = database ?? await openTestDatabase();
  final Directory photoDirectory = Directory.systemTemp.createTempSync(
    'semaforo_respiratorio_test_',
  );
  final PhotoStorage storage =
      photoStorage ?? AppPhotoStorage(baseDirectory: photoDirectory);

  addTearDown(() async {
    await appDatabase.close();
    if (photoDirectory.existsSync()) {
      photoDirectory.deleteSync(recursive: true);
    }
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        appDatabaseProvider.overrideWithValue(appDatabase),
        photoStorageProvider.overrideWithValue(storage),
        ...overrides,
      ],
      child: const SemaforoApp(),
    ),
  );
  await tester.pumpAndSettle();

  return TestAppHarness(
    database: appDatabase,
    preferences: preferences,
    photoStorage: storage,
    photoDirectory: photoDirectory,
  );
}
