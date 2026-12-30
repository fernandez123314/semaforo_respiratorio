import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/database/app_database.dart';
import 'core/database/database_providers.dart';
import 'core/services/app_settings_controller.dart';
import 'core/services/preferences_service.dart';
import 'features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'features/vaccination/application/vaccination_card_lost_data_recovery_providers.dart';
import 'features/vaccination/data/schedule/vaccination_schedule_seeder.dart';
import 'features/vaccination/data/vaccination_card_attachment_coordinator.dart';
import 'features/vaccination/data/vaccination_card_attachment_reconciler.dart';
import 'features/vaccination/data/vaccination_card_photo_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    final SharedPreferences preferences = await SharedPreferences.getInstance();
    final AppDatabase database = await AppDatabase.open();
    await VaccinationScheduleSeeder(database).seed();
    final VaccinationCardAttachmentCoordinator attachmentCoordinator =
        VaccinationCardAttachmentCoordinator();
    final VaccinationCardPhotoStorage cardPhotoStorage =
        VaccinationCardPhotoStorage();

    final ProviderContainer container = ProviderContainer(
      overrides: [
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        appDatabaseProvider.overrideWithValue(database),
        vaccinationCardAttachmentCoordinatorProvider.overrideWithValue(
          attachmentCoordinator,
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(cardPhotoStorage),
      ],
    );

    runApp(
      UncontrolledProviderScope(
        container: container,
        child: const SemaforoApp(),
      ),
    );

    unawaited(
      _reconcileVaccinationCardPhotos(
        database,
        cardPhotoStorage,
        attachmentCoordinator,
      ),
    );
    unawaited(_recoverVaccinationCardLostData(container));
  } catch (_) {
    runApp(const _StartupFailureApp());
  }
}

Future<void> _reconcileVaccinationCardPhotos(
  AppDatabase database,
  VaccinationCardPhotoStorage storage,
  VaccinationCardAttachmentCoordinator coordinator,
) async {
  try {
    await VaccinationCardAttachmentReconciler(
      database: database,
      storage: storage,
      coordinator: coordinator,
    ).reconcile();
  } catch (_) {
    // Startup reconciliation is best-effort and must never block the app.
  }
}

Future<void> _recoverVaccinationCardLostData(
  ProviderContainer container,
) async {
  try {
    await container
        .read(vaccinationCardLostDataRecoveryProvider.notifier)
        .recoverOnStartup();
  } catch (_) {
    // Lost-data recovery is best-effort and must never block startup.
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No pudimos iniciar la aplicación. Reinicia e inténtalo de nuevo.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
