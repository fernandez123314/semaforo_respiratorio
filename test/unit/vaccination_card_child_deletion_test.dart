import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/photo_storage.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:semaforo_respiratorio/features/family/application/child_deletion_outcome.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/application/family_state.dart';
import 'package:semaforo_respiratorio/features/family/application/pending_child_photo_cleanup_controller.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_child_photo_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

class _FlakyCleanupStorage extends VaccinationCardPhotoStorage {
  _FlakyCleanupStorage({super.baseDirectory, this.failuresRemaining = 1});

  int failuresRemaining;
  int deleteAttempts = 0;

  @override
  Future<void> deleteChildDirectory(int childId) async {
    deleteAttempts++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const VaccinationCardPhotoStorageFailureException();
    }
    await super.deleteChildDirectory(childId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory photoRoot;
  late Directory vaccinationBase;
  late SharedPreferences preferences;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late File childPhoto;
  late File otherChildPhoto;
  late VaccinationCardAttachmentRepository attachmentRepository;
  late ProviderContainer container;
  late VaccinationCardPhotoStorage storage;

  ProviderContainer createContainer(VaccinationCardPhotoStorage storageToUse) {
    final ProviderContainer next = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        photoStorageProvider.overrideWithValue(
          AppPhotoStorage(baseDirectory: photoRoot),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(storageToUse),
      ],
    );
    addTearDown(next.dispose);
    return next;
  }

  setUp(() async {
    database = await openTestDatabase();
    photoRoot = await Directory.systemTemp.createTemp('semaforo_child_photo_');
    vaccinationBase = await Directory.systemTemp.createTemp(
      'semaforo_child_vcard_',
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    guardian = await createFixtureGuardian(database);
    final ChildRepository childRepository = ChildRepository(database);
    activeChild = await createFixtureChild(
      database,
      guardian: guardian,
      firstName: 'Ana',
      lastName: 'Quispe',
    );
    otherChild = await createFixtureChild(
      database,
      guardian: guardian,
      firstName: 'Luis',
      lastName: 'Mamani',
    );
    final Directory profilePhotoDirectory = Directory(
      p.join(photoRoot.path, 'child_photos'),
    );
    await profilePhotoDirectory.create(recursive: true);
    childPhoto = File(p.join(profilePhotoDirectory.path, 'ana-profile.jpg'));
    await childPhoto.writeAsBytes(<int>[5, 6, 7]);
    otherChildPhoto = File(
      p.join(profilePhotoDirectory.path, 'luis-profile.jpg'),
    );
    await otherChildPhoto.writeAsBytes(<int>[8, 9, 10]);
    activeChild = await childRepository.updateChild(
      activeChild.copyWith(photoPath: childPhoto.path),
    );
    otherChild = await childRepository.updateChild(
      otherChild.copyWith(photoPath: otherChildPhoto.path),
    );
    await SharedPreferencesService(preferences)
        .setActiveChildId(activeChild.id);
    attachmentRepository = VaccinationCardAttachmentRepository(database);
    storage = VaccinationCardPhotoStorage(baseDirectory: vaccinationBase);
    container = createContainer(storage);
    await container.read(familyControllerProvider.future);
  });

  tearDown(() async {
    await database.close();
    if (await photoRoot.exists()) {
      await photoRoot.delete(recursive: true);
    }
    if (await vaccinationBase.exists()) {
      await vaccinationBase.delete(recursive: true);
    }
  });

  test(
    'child deletion removes only that child vaccination-card directory',
    () async {
      final VaccinationCardAttachment ownAttachment = await addStoredAttachment(
        database,
        vaccinationBase,
        childId: activeChild.id,
        name: 'vcard_own.png',
      );
      final VaccinationCardAttachment otherAttachment =
          await addStoredAttachment(
            database,
            vaccinationBase,
            childId: otherChild.id,
            name: 'vcard_other.png',
          );

      final ChildDeletionResult result = await container
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);

      expect(result.status, ChildDeletionStatus.deleted);
      expect(result.isDeleted, isTrue);
      expect(result.isCleanupPending, isFalse);
      expect(result.pendingPhotoCleanup, isNull);
      expect(container.read(pendingChildPhotoCleanupProvider), isEmpty);

      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      await expectLater(
        attachmentRepository.listEventsForChild(activeChild.id),
        throwsA(isA<VaccinationAttachmentChildNotFoundException>()),
      );
      final List<Map<String, Object?>> activeRows = await database.database
          .query(
            'vaccination_card_attachments',
            where: 'child_id = ?',
            whereArgs: <Object?>[activeChild.id],
          );
      expect(activeRows, isEmpty);
      final List<Map<String, Object?>> activeEvents = await database.database
          .query(
            'vaccination_card_attachment_events',
            where: 'child_id = ?',
            whereArgs: <Object?>[activeChild.id],
          );
      expect(activeEvents, isEmpty);
      expect(await File(ownAttachment.filePath).exists(), isFalse);
      expect(
        Directory(p.dirname(ownAttachment.filePath)).existsSync(),
        isFalse,
      );
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(
        await attachmentRepository.getAttachment(
          otherChild.id,
          otherAttachment.id,
        ),
        isNotNull,
      );
      expect(
        await ChildRepository(database).getChild(otherChild.id),
        isNotNull,
      );
      expect(await childPhoto.exists(), isFalse);
      expect(await otherChildPhoto.exists(), isTrue);
      expect(
        Directory(p.join(photoRoot.path, 'child_photos')).existsSync(),
        isTrue,
      );
      final FamilyState state = container.read(familyControllerProvider).value!;
      expect(state.children.map((ChildProfile child) => child.id), <int>[
        otherChild.id,
      ]);
      expect(state.activeChildId, otherChild.id);
    },
  );

  test(
    'failed database delete preserves child, rows, files, and typed outcome',
    () async {
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        vaccinationBase,
        childId: activeChild.id,
        name: 'vcard_db_rollback.png',
      );
      await database.database.execute('''
      CREATE TRIGGER fail_child_delete
      BEFORE DELETE ON children
      BEGIN
        SELECT RAISE(ABORT, 'simulated child delete failure');
      END;
    ''');

      final ChildDeletionResult result = await container
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);

      expect(result.status, ChildDeletionStatus.failed);
      expect(result.isFailed, isTrue);
      expect(result.isDeleted, isFalse);
      expect(result.isCleanupPending, isFalse);
      expect(result.cause, isA<DatabaseException>());
      expect(container.read(pendingChildPhotoCleanupProvider), isEmpty);

      expect(
        await ChildRepository(database).getChild(activeChild.id),
        isNotNull,
      );
      expect(
        await attachmentRepository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(await childPhoto.exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);
      final FamilyState state = container.read(familyControllerProvider).value!;
      expect(
        state.children.map((ChildProfile child) => child.id),
        unorderedEquals(<int>[activeChild.id, otherChild.id]),
      );
      expect(state.activeChildId, activeChild.id);
    },
  );

  test('cleanup failure after DB commit returns typed pending outcome and retry succeeds safely', () async {
    final _FlakyCleanupStorage flakyStorage = _FlakyCleanupStorage(
      baseDirectory: vaccinationBase,
    );
    final ProviderContainer flakyContainer = createContainer(flakyStorage);
    await flakyContainer.read(familyControllerProvider.future);
    final VaccinationCardAttachment attachment = await addStoredAttachment(
      database,
      vaccinationBase,
      childId: activeChild.id,
      name: 'vcard_retry_cleanup.png',
    );
    final VaccinationCardAttachment otherAttachment = await addStoredAttachment(
      database,
      vaccinationBase,
      childId: otherChild.id,
      name: 'vcard_keep_other.png',
    );

    final ChildDeletionResult result = await flakyContainer
        .read(familyControllerProvider.notifier)
        .deleteChild(activeChild.id);

    expect(result.status, ChildDeletionStatus.deletedCleanupPending);
    expect(result.isDeleted, isTrue);
    expect(result.isCleanupPending, isTrue);
    expect(result.pendingPhotoCleanup, isNotNull);
    expect(result.pendingPhotoCleanup!.childId, activeChild.id);
    expect(result.pendingPhotoCleanup!.attachmentPaths, <String>[
      attachment.filePath,
    ]);
    expect(result.cause, isA<VaccinationCardChildPhotoCleanupException>());
    final List<PendingChildPhotoCleanup> pending = flakyContainer.read(
      pendingChildPhotoCleanupProvider,
    );
    expect(pending, hasLength(1));
    expect(pending.single.childId, activeChild.id);
    expect(pending.single.attachmentPaths, <String>[attachment.filePath]);

    expect(await ChildRepository(database).getChild(activeChild.id), isNull);
    expect(
      await database.database.query(
        'vaccination_card_attachments',
        where: 'child_id = ?',
        whereArgs: <Object?>[activeChild.id],
      ),
      isEmpty,
    );
    expect(await File(attachment.filePath).exists(), isTrue);
    final Directory childDirectory = Directory(p.dirname(attachment.filePath));
    expect(childDirectory.existsSync(), isTrue);
    expect(await childPhoto.exists(), isFalse);
    expect(flakyStorage.deleteAttempts, 1);
    final FamilyState state = flakyContainer
        .read(familyControllerProvider)
        .value!;
    expect(state.children.map((ChildProfile child) => child.id), <int>[
      otherChild.id,
    ]);
    expect(state.activeChildId, otherChild.id);
    expect(await File(otherAttachment.filePath).exists(), isTrue);
    expect(
      await attachmentRepository.getAttachment(
        otherChild.id,
        otherAttachment.id,
      ),
      isNotNull,
    );
    expect(await otherChildPhoto.exists(), isTrue);

    final ChildPhotoCleanupRetryResult retried = await flakyContainer
        .read(familyControllerProvider.notifier)
        .retryVaccinationCardPhotoCleanup(activeChild.id);

    expect(retried.status, ChildPhotoCleanupRetryStatus.completed);
    expect(retried.isCompleted, isTrue);
    expect(childDirectory.existsSync(), isFalse);
    expect(flakyContainer.read(pendingChildPhotoCleanupProvider), isEmpty);
    expect(flakyStorage.deleteAttempts, 2);
    expect(await ChildRepository(database).getChild(activeChild.id), isNull);
    expect(
      await database.database.query(
        'vaccination_card_attachments',
        where: 'child_id = ?',
        whereArgs: <Object?>[activeChild.id],
      ),
      isEmpty,
    );
    expect(await ChildRepository(database).getChild(otherChild.id), isNotNull);
    expect(await File(otherAttachment.filePath).exists(), isTrue);
    expect(await otherChildPhoto.exists(), isTrue);

    final ChildPhotoCleanupRetryResult repeated = await flakyContainer
        .read(familyControllerProvider.notifier)
        .retryVaccinationCardPhotoCleanup(activeChild.id);
    expect(repeated.status, ChildPhotoCleanupRetryStatus.notPending);
    expect(repeated.isCompleted, isFalse);
    expect(flakyStorage.deleteAttempts, 2);
    expect(childDirectory.existsSync(), isFalse);
    expect(flakyContainer.read(pendingChildPhotoCleanupProvider), isEmpty);
    expect(await File(otherAttachment.filePath).exists(), isTrue);
    expect(await otherChildPhoto.exists(), isTrue);
  });

  test(
    'repeated cleanup retries keep pending state until cleanup succeeds',
    () async {
      final _FlakyCleanupStorage flakyStorage = _FlakyCleanupStorage(
        baseDirectory: vaccinationBase,
        failuresRemaining: 3,
      );
      final ProviderContainer flakyContainer = createContainer(flakyStorage);
      await flakyContainer.read(familyControllerProvider.future);
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        vaccinationBase,
        childId: activeChild.id,
        name: 'vcard_repeated_retry.png',
      );
      final VaccinationCardAttachment otherAttachment =
          await addStoredAttachment(
            database,
            vaccinationBase,
            childId: otherChild.id,
            name: 'vcard_repeated_other.png',
          );

      final ChildDeletionResult result = await flakyContainer
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);
      expect(result.status, ChildDeletionStatus.deletedCleanupPending);
      expect(flakyStorage.deleteAttempts, 1);

      final Directory childDirectory = Directory(
        p.dirname(attachment.filePath),
      );

      for (int attempt = 0; attempt < 2; attempt++) {
        final ChildPhotoCleanupRetryResult retry = await flakyContainer
            .read(familyControllerProvider.notifier)
            .retryVaccinationCardPhotoCleanup(activeChild.id);
        expect(retry.status, ChildPhotoCleanupRetryStatus.pending);
        expect(retry.isPending, isTrue);
        expect(retry.cause, isA<VaccinationCardChildPhotoCleanupException>());
        expect(childDirectory.existsSync(), isTrue);
        expect(await File(attachment.filePath).exists(), isTrue);
        expect(
          flakyContainer.read(pendingChildPhotoCleanupProvider),
          hasLength(1),
        );
        expect(flakyStorage.deleteAttempts, attempt + 2);
        expect(
          await ChildRepository(database).getChild(activeChild.id),
          isNull,
        );
      }

      final ChildPhotoCleanupRetryResult finalRetry = await flakyContainer
          .read(familyControllerProvider.notifier)
          .retryVaccinationCardPhotoCleanup(activeChild.id);
      expect(finalRetry.status, ChildPhotoCleanupRetryStatus.completed);
      expect(flakyStorage.deleteAttempts, 4);
      expect(childDirectory.existsSync(), isFalse);
      expect(flakyContainer.read(pendingChildPhotoCleanupProvider), isEmpty);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(
        await database.database.query(
          'vaccination_card_attachments',
          where: 'child_id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        isEmpty,
      );
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);
    },
  );

  test('retry tolerates partial cleanup and already missing files', () async {
    final _FlakyCleanupStorage flakyStorage = _FlakyCleanupStorage(
      baseDirectory: vaccinationBase,
    );
    final ProviderContainer flakyContainer = createContainer(flakyStorage);
    await flakyContainer.read(familyControllerProvider.future);
    final VaccinationCardAttachment first = await addStoredAttachment(
      database,
      vaccinationBase,
      childId: activeChild.id,
      name: 'vcard_partial_first.png',
    );
    final VaccinationCardAttachment second = await addStoredAttachment(
      database,
      vaccinationBase,
      childId: activeChild.id,
      name: 'vcard_partial_second.png',
    );

    final ChildDeletionResult result = await flakyContainer
        .read(familyControllerProvider.notifier)
        .deleteChild(activeChild.id);
    expect(result.status, ChildDeletionStatus.deletedCleanupPending);
    expect(result.pendingPhotoCleanup!.attachmentPaths, <String>[
      first.filePath,
      second.filePath,
    ]);

    // Simulate a previous partial cleanup and a file that is already gone.
    await File(first.filePath).delete();

    final ChildPhotoCleanupRetryResult retried = await flakyContainer
        .read(familyControllerProvider.notifier)
        .retryVaccinationCardPhotoCleanup(activeChild.id);
    expect(retried.status, ChildPhotoCleanupRetryStatus.completed);
    expect(Directory(p.dirname(second.filePath)).existsSync(), isFalse);
    expect(flakyContainer.read(pendingChildPhotoCleanupProvider), isEmpty);

    // Another pending cleanup whose entire directory is already missing
    // still resolves idempotently.
    final _FlakyCleanupStorage secondStorage = _FlakyCleanupStorage(
      baseDirectory: vaccinationBase,
    );
    final ProviderContainer secondContainer = createContainer(secondStorage);
    await secondContainer.read(familyControllerProvider.future);
    final VaccinationCardAttachment missingFile = await addStoredAttachment(
      database,
      vaccinationBase,
      childId: otherChild.id,
      name: 'vcard_missing_dir.png',
    );
    final ChildDeletionResult secondResult = await secondContainer
        .read(familyControllerProvider.notifier)
        .deleteChild(otherChild.id);
    expect(secondResult.status, ChildDeletionStatus.deletedCleanupPending);
    final Directory missingDirectory = Directory(
      p.dirname(missingFile.filePath),
    );
    await missingDirectory.delete(recursive: true);
    expect(missingDirectory.existsSync(), isFalse);

    final ChildPhotoCleanupRetryResult secondRetry = await secondContainer
        .read(familyControllerProvider.notifier)
        .retryVaccinationCardPhotoCleanup(otherChild.id);
    expect(secondRetry.status, ChildPhotoCleanupRetryStatus.completed);
    expect(secondContainer.read(pendingChildPhotoCleanupProvider), isEmpty);
  });

  test(
    'invalid child storage path stays pending safely and can recover',
    () async {
      final Directory storageRoot = Directory(
        p.join(
          vaccinationBase.path,
          VaccinationCardPhotoStorage.rootFolderName,
        ),
      );
      await storageRoot.create(recursive: true);
      final File invalidChildPath = File(
        p.join(storageRoot.path, 'child_${activeChild.id}'),
      );
      await invalidChildPath.writeAsBytes(<int>[1, 2, 3]);
      final String capturedPath = p.join(
        invalidChildPath.path,
        'vcard_invalid.png',
      );
      final VaccinationCardAttachment invalidAttachment =
          await attachmentRepository.addAttachment(
            VaccinationCardAttachmentDraft(
              childId: activeChild.id,
              filePath: capturedPath,
            ),
          );
      final VaccinationCardAttachment otherAttachment =
          await addStoredAttachment(
            database,
            vaccinationBase,
            childId: otherChild.id,
            name: 'vcard_invalid_other.png',
          );

      final ChildDeletionResult result = await container
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);
      expect(result.status, ChildDeletionStatus.deletedCleanupPending);
      expect(result.pendingPhotoCleanup!.attachmentPaths, <String>[
        invalidAttachment.filePath,
      ]);
      expect(
        result.cause,
        isA<VaccinationCardChildPhotoCleanupException>().having(
          (VaccinationCardChildPhotoCleanupException error) => error.cause,
          'cause',
          isA<VaccinationCardPhotoInvalidPathException>(),
        ),
      );
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(invalidChildPath.existsSync(), isTrue);
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);
      expect(container.read(pendingChildPhotoCleanupProvider), hasLength(1));

      final ChildPhotoCleanupRetryResult retry = await container
          .read(familyControllerProvider.notifier)
          .retryVaccinationCardPhotoCleanup(activeChild.id);
      expect(retry.status, ChildPhotoCleanupRetryStatus.pending);
      expect(invalidChildPath.existsSync(), isTrue);
      expect(container.read(pendingChildPhotoCleanupProvider), hasLength(1));
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);

      await invalidChildPath.delete();
      final ChildPhotoCleanupRetryResult recovered = await container
          .read(familyControllerProvider.notifier)
          .retryVaccinationCardPhotoCleanup(activeChild.id);
      expect(recovered.status, ChildPhotoCleanupRetryStatus.completed);
      expect(container.read(pendingChildPhotoCleanupProvider), isEmpty);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);
    },
  );

  test(
    'retry does nothing without pending cleanup or while child still exists',
    () async {
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        vaccinationBase,
        childId: activeChild.id,
        name: 'vcard_not_pending.png',
      );

      final ChildPhotoCleanupRetryResult beforePending = await container
          .read(familyControllerProvider.notifier)
          .retryVaccinationCardPhotoCleanup(activeChild.id);
      expect(beforePending.status, ChildPhotoCleanupRetryStatus.notPending);
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(
        await ChildRepository(database).getChild(activeChild.id),
        isNotNull,
      );

      container
          .read(pendingChildPhotoCleanupProvider.notifier)
          .markPending(
            PendingChildPhotoCleanup(
              childId: activeChild.id,
              attachmentPaths: <String>[attachment.filePath],
            ),
          );
      final ChildPhotoCleanupRetryResult guarded = await container
          .read(familyControllerProvider.notifier)
          .retryVaccinationCardPhotoCleanup(activeChild.id);
      expect(guarded.status, ChildPhotoCleanupRetryStatus.pending);
      expect(guarded.cause, isA<StateError>());
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(
        await ChildRepository(database).getChild(activeChild.id),
        isNotNull,
      );
      expect(
        await attachmentRepository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );
      expect(container.read(pendingChildPhotoCleanupProvider), hasLength(1));
      expect(await childPhoto.exists(), isTrue);
      expect(await otherChildPhoto.exists(), isTrue);
    },
  );
}
