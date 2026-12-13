import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/photo_storage.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/application/family_state.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/guardian_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late SharedPreferences preferences;
  late Directory photoRoot;

  setUp(() async {
    database = await openTestDatabase();
    photoRoot = await Directory.systemTemp.createTemp('semaforo_controller_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
  });

  tearDown(() async {
    await database.close();
    if (await photoRoot.exists()) {
      await photoRoot.delete(recursive: true);
    }
  });

  ProviderContainer createContainer() {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        photoStorageProvider.overrideWithValue(
          AppPhotoStorage(baseDirectory: photoRoot),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<Guardian> createGuardian() {
    return GuardianRepository(database).createGuardian(
      const GuardianDraft(firstName: 'María', lastName: 'Quispe'),
    );
  }

  Future<ChildProfile> createChild(
    Guardian guardian, {
    required String firstName,
    required String lastName,
    String? photoPath,
  }) {
    return ChildRepository(database).createChild(
      ChildProfileDraft(
        guardianId: guardian.id,
        firstName: firstName,
        lastName: lastName,
        dateOfBirth: DateTime(2022, 5, 10),
        sex: ChildSex.female,
        photoPath: photoPath,
      ),
    );
  }

  test('restores the stored active child selection', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile ana = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    await createChild(guardian, firstName: 'Luis', lastName: 'Mamani');
    await SharedPreferencesService(
      preferences,
    ).setActiveChildId(ana.id);

    final ProviderContainer container = createContainer();
    final FamilyState state = await container.read(
      familyControllerProvider.future,
    );

    expect(state.activeChildId, ana.id);
    expect(state.activeChild!.firstName, 'Ana');
  });

  test('falls back to the first child when the stored id is gone', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile ana = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    final ChildProfile luis = await createChild(
      guardian,
      firstName: 'Luis',
      lastName: 'Mamani',
    );
    await SharedPreferencesService(preferences).setActiveChildId(9999);

    final ProviderContainer container = createContainer();
    final FamilyState state = await container.read(
      familyControllerProvider.future,
    );

    // Sorted by last name: Mamani before Quispe.
    expect(state.activeChildId, luis.id);
    expect(state.activeChildId, isNot(ana.id));
    expect(preferences.getInt('active_child_id'), luis.id);
  });

  test('deleting the active child selects a safe fallback', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile ana = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    final ChildProfile luis = await createChild(
      guardian,
      firstName: 'Luis',
      lastName: 'Mamani',
    );
    await SharedPreferencesService(
      preferences,
    ).setActiveChildId(ana.id);

    final ProviderContainer container = createContainer();
    await container.read(familyControllerProvider.future);
    await container
        .read(familyControllerProvider.notifier)
        .deleteChild(ana.id);

    final FamilyState state = container.read(familyControllerProvider).value!;
    expect(state.children, hasLength(1));
    expect(state.activeChildId, luis.id);
    expect(preferences.getInt('active_child_id'), luis.id);
  });

  test('selection is restored by a new provider scope', () async {
    final Guardian guardian = await createGuardian();
    final ChildProfile ana = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    await createChild(guardian, firstName: 'Luis', lastName: 'Mamani');

    final ProviderContainer first = createContainer();
    await first.read(familyControllerProvider.future);
    await first
        .read(familyControllerProvider.notifier)
        .setActiveChild(ana.id);
    expect(preferences.getInt('active_child_id'), ana.id);

    final ProviderContainer second = createContainer();
    final FamilyState restored = await second.read(
      familyControllerProvider.future,
    );
    expect(restored.activeChildId, ana.id);
  });

  test('saving a photo copies it and removing it deletes the private file', () async {
    await createGuardian();
    final ProviderContainer container = createContainer();
    await container.read(familyControllerProvider.future);

    final File source = File('${photoRoot.path}/picked.jpg');
    await source.writeAsBytes(<int>[7, 8, 9]);

    final ChildProfile saved = await container
        .read(familyControllerProvider.notifier)
        .saveChild(
          firstName: 'Eva',
          lastName: 'Rojas',
          dateOfBirth: DateTime(2023, 4, 2),
          sex: ChildSex.female,
          newPhotoSourcePath: source.path,
        );

    expect(saved.photoPath, isNotNull);
    final File stored = File(saved.photoPath!);
    expect(await stored.exists(), isTrue);
    expect(saved.photoPath, contains('child_photos'));

    final ChildProfile updated = await container
        .read(familyControllerProvider.notifier)
        .saveChild(
          existing: saved,
          firstName: saved.firstName,
          lastName: saved.lastName,
          dateOfBirth: saved.dateOfBirth,
          sex: saved.sex,
          removePhoto: true,
        );

    expect(updated.photoPath, isNull);
    expect(await stored.exists(), isFalse);
  });

  test('a shared photo file is kept until the last reference is removed', () async {
    final Guardian guardian = await createGuardian();
    final File shared = File('${photoRoot.path}/shared.jpg');
    await shared.writeAsBytes(<int>[1, 2, 3]);

    final ChildProfile first = await createChild(
      guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
      photoPath: shared.path,
    );
    final ChildProfile second = await createChild(
      guardian,
      firstName: 'Luis',
      lastName: 'Mamani',
      photoPath: shared.path,
    );

    final ProviderContainer container = createContainer();
    await container.read(familyControllerProvider.future);

    await container
        .read(familyControllerProvider.notifier)
        .deleteChild(first.id);
    expect(await shared.exists(), isTrue);

    await container
        .read(familyControllerProvider.notifier)
        .deleteChild(second.id);
    expect(await shared.exists(), isFalse);
  });
}
