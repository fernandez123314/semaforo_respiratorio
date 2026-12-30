import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_controller.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_attachment_event.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_reconciler.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

class _FailingRestoreStorage extends VaccinationCardPhotoStorage {
  _FailingRestoreStorage({super.baseDirectory});

  @override
  Future<void> restoreQuarantinedFile({
    required int childId,
    required String filePath,
  }) {
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

class _FailingPurgeStorage extends VaccinationCardPhotoStorage {
  _FailingPurgeStorage({super.baseDirectory});

  @override
  Future<void> purgeQuarantinedFile({
    required int childId,
    required String filePath,
  }) {
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late VaccinationCardAttachmentRepository repository;
  late ProviderContainer container;
  late VaccinationCardAttachmentController controller;
  late SharedPreferences preferences;

  ProviderContainer createContainer(VaccinationCardPhotoStorage storage) {
    final ProviderContainer next = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(next.dispose);
    return next;
  }

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_deletion_',
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    preferences = await SharedPreferences.getInstance();
    guardian = await createFixtureGuardian(database);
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
    repository = VaccinationCardAttachmentRepository(database);
    container = createContainer(
      VaccinationCardPhotoStorage(baseDirectory: baseDirectory),
    );
    controller = container.read(vaccinationCardAttachmentControllerProvider);
  });

  tearDown(() async {
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test(
    'safe delete removes row, file, and writes deleted audit event',
    () async {
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'vcard_delete_me.png',
      );
      final VaccinationCardAttachment otherAttachment =
          await addStoredAttachment(
            database,
            baseDirectory,
            childId: otherChild.id,
            name: 'vcard_keep.png',
          );
      final File childPhotosSentinel = File(
        p.join(baseDirectory.path, 'child_photos', 'keep.jpg'),
      );
      await childPhotosSentinel.parent.create(recursive: true);
      await childPhotosSentinel.writeAsBytes(<int>[9, 9, 9]);

      final VaccinationCardAttachmentDeleteResult result = await controller
          .deleteAttachment(
            childId: activeChild.id,
            attachmentId: attachment.id,
          );

      expect(result.status, VaccinationCardAttachmentDeleteStatus.deleted);
      expect(result.isDeleted, isTrue);
      expect(result.isFullyDeleted, isTrue);
      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNull,
      );
      expect(
        await repository.getAttachment(otherChild.id, otherAttachment.id),
        isNotNull,
      );
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(await childPhotosSentinel.exists(), isTrue);

      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(2));
      expect(events.first.eventType, VaccinationAttachmentEventType.created);
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(events.last.attachmentId, attachment.id);
    },
  );

  test(
    'cross-child deletion is rejected without touching files or rows',
    () async {
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'vcard_owned.png',
      );

      final VaccinationCardAttachmentDeleteResult result = await controller
          .deleteAttachment(
            childId: otherChild.id,
            attachmentId: attachment.id,
          );

      expect(
        result.status,
        VaccinationCardAttachmentDeleteStatus.ownershipMismatch,
      );
      expect(result.isDeleted, isFalse);
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);
    },
  );

  test('path in another child folder is rejected before mutation', () async {
    final File foreignFile = await writeStoredFile(
      baseDirectory,
      childId: otherChild.id,
      name: 'vcard_wrong_folder.png',
    );
    final VaccinationCardAttachment attachment = await repository.addAttachment(
      VaccinationCardAttachmentDraft(
        childId: activeChild.id,
        filePath: foreignFile.path,
      ),
    );

    final VaccinationCardAttachmentDeleteResult result = await controller
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);

    expect(
      result.status,
      VaccinationCardAttachmentDeleteStatus.invalidStoragePath,
    );
    expect(await foreignFile.exists(), isTrue);
    expect(await File('${foreignFile.path}.deleting').exists(), isFalse);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNotNull,
    );
  });

  test('database failure restores original file and keeps the row', () async {
    final VaccinationCardAttachment attachment = await addStoredAttachment(
      database,
      baseDirectory,
      childId: activeChild.id,
      name: 'vcard_db_fail.png',
    );
    await database.database.execute('''
      CREATE TRIGGER fail_attachment_delete
      BEFORE DELETE ON vaccination_card_attachments
      BEGIN
        SELECT RAISE(ABORT, 'simulated delete failure');
      END;
    ''');

    final VaccinationCardAttachmentDeleteResult result = await controller
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);

    expect(
      result.status,
      VaccinationCardAttachmentDeleteStatus.databaseFailure,
    );
    expect(result.isDeleted, isFalse);
    expect(await File(attachment.filePath).exists(), isTrue);
    expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNotNull,
    );
    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(activeChild.id);
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationAttachmentEventType.created);

    await database.database.execute('DROP TRIGGER fail_attachment_delete');
    final VaccinationCardAttachmentDeleteResult retried = await controller
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);
    expect(retried.status, VaccinationCardAttachmentDeleteStatus.deleted);
    expect(await File(attachment.filePath).exists(), isFalse);
  });

  test('failed restoration stays recoverable for reconciliation', () async {
    final VaccinationCardPhotoStorage failingStorage = _FailingRestoreStorage(
      baseDirectory: baseDirectory,
    );
    final ProviderContainer failingContainer = createContainer(failingStorage);
    final VaccinationCardAttachmentController failingController =
        failingContainer.read(vaccinationCardAttachmentControllerProvider);
    final VaccinationCardAttachment attachment = await addStoredAttachment(
      database,
      baseDirectory,
      childId: activeChild.id,
      name: 'vcard_restore_pending.png',
    );
    await database.database.execute('''
      CREATE TRIGGER fail_attachment_delete
      BEFORE DELETE ON vaccination_card_attachments
      BEGIN
        SELECT RAISE(ABORT, 'simulated delete failure');
      END;
    ''');

    final VaccinationCardAttachmentDeleteResult result = await failingController
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);

    expect(
      result.status,
      VaccinationCardAttachmentDeleteStatus.databaseFailureRecoveryPending,
    );
    expect(result.needsRecovery, isTrue);
    expect(await File(attachment.filePath).exists(), isFalse);
    expect(await File('${attachment.filePath}.deleting').exists(), isTrue);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNotNull,
    );

    final VaccinationCardReconciliationReport report =
        await VaccinationCardAttachmentReconciler(
          database: database,
          storage: VaccinationCardPhotoStorage(baseDirectory: baseDirectory),
        ).reconcile();
    expect(report.quarantinedFilesRestored, 1);
    expect(await File(attachment.filePath).exists(), isTrue);
    expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNotNull,
    );
  });

  test('failed purge after commit is reported and reconciled later', () async {
    final VaccinationCardPhotoStorage failingStorage = _FailingPurgeStorage(
      baseDirectory: baseDirectory,
    );
    final ProviderContainer failingContainer = createContainer(failingStorage);
    final VaccinationCardAttachmentController failingController =
        failingContainer.read(vaccinationCardAttachmentControllerProvider);
    final VaccinationCardAttachment attachment = await addStoredAttachment(
      database,
      baseDirectory,
      childId: activeChild.id,
      name: 'vcard_purge_pending.png',
    );

    final VaccinationCardAttachmentDeleteResult result = await failingController
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);

    expect(
      result.status,
      VaccinationCardAttachmentDeleteStatus.deletedCleanupPending,
    );
    expect(result.isDeleted, isTrue);
    expect(result.isFullyDeleted, isFalse);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNull,
    );
    expect(await File(attachment.filePath).exists(), isFalse);
    expect(await File('${attachment.filePath}.deleting').exists(), isTrue);
    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(activeChild.id);
    expect(events.last.eventType, VaccinationAttachmentEventType.deleted);

    final VaccinationCardReconciliationReport report =
        await VaccinationCardAttachmentReconciler(
          database: database,
          storage: VaccinationCardPhotoStorage(baseDirectory: baseDirectory),
        ).reconcile();
    expect(report.quarantinedFilesPurged, 1);
    expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
  });

  test('missing stored file still removes the metadata row', () async {
    final VaccinationCardAttachment attachment = await addStoredAttachment(
      database,
      baseDirectory,
      childId: activeChild.id,
      name: 'vcard_missing.png',
      createFile: false,
    );

    final VaccinationCardAttachmentDeleteResult result = await controller
        .deleteAttachment(childId: activeChild.id, attachmentId: attachment.id);

    expect(result.status, VaccinationCardAttachmentDeleteStatus.deleted);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNull,
    );
  });
}
