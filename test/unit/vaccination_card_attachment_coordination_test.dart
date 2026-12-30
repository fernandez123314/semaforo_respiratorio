import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/database/database_providers.dart';
import 'package:semaforo_respiratorio/core/services/app_settings_controller.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_controller.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_coordinator.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_reconciler.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

const Duration _timeout = Duration(seconds: 5);

class _GatedSaveStorage extends VaccinationCardPhotoStorage {
  _GatedSaveStorage({super.baseDirectory});

  final Completer<void> saveReached = Completer<void>();
  final Completer<void> saveGate = Completer<void>();
  String? savedPath;

  @override
  Future<String> saveFromPath({
    required int childId,
    required String sourcePath,
  }) async {
    final String storedPath = await super.saveFromPath(
      childId: childId,
      sourcePath: sourcePath,
    );
    savedPath = storedPath;
    if (!saveReached.isCompleted) {
      saveReached.complete();
    }
    await saveGate.future;
    return storedPath;
  }
}

class _GatedQuarantineStorage extends VaccinationCardPhotoStorage {
  _GatedQuarantineStorage({super.baseDirectory});

  final Completer<void> quarantined = Completer<void>();
  final Completer<void> quarantineGate = Completer<void>();

  @override
  Future<bool> quarantineForDeletion({
    required int childId,
    required String filePath,
  }) async {
    final bool result = await super.quarantineForDeletion(
      childId: childId,
      filePath: filePath,
    );
    if (!quarantined.isCompleted) {
      quarantined.complete();
    }
    await quarantineGate.future;
    return result;
  }
}

class _FailOncePurgeStorage extends VaccinationCardPhotoStorage {
  _FailOncePurgeStorage({super.baseDirectory});

  bool failOnce = true;

  @override
  Future<void> purgeQuarantinedFile({
    required int childId,
    required String filePath,
  }) async {
    if (failOnce) {
      failOnce = false;
      throw const VaccinationCardPhotoStorageFailureException();
    }
    await super.purgeQuarantinedFile(childId: childId, filePath: filePath);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Directory sourceDirectory;
  late SharedPreferences preferences;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late FakeVaccinationCardPhotoPicker picker;
  late VaccinationCardAttachmentCoordinator coordinator;
  late VaccinationCardAttachmentRepository repository;

  ProviderContainer createContainer(VaccinationCardPhotoStorage storage) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          VaccinationCardPhotoPickerTempCleanup(enabled: false),
        ),
        vaccinationCardAttachmentCoordinatorProvider.overrideWithValue(
          coordinator,
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<VaccinationCardAttachmentController> readyController(
    ProviderContainer container,
  ) async {
    await container.read(familyControllerProvider.future);
    return container.read(vaccinationCardAttachmentControllerProvider);
  }

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_coordination_',
    );
    sourceDirectory = Directory(p.join(baseDirectory.path, 'sources'))
      ..createSync(recursive: true);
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
    await SharedPreferencesService(preferences)
        .setActiveChildId(activeChild.id);
    picker = FakeVaccinationCardPhotoPicker();
    coordinator = VaccinationCardAttachmentCoordinator();
    repository = VaccinationCardAttachmentRepository(database);
  });

  tearDown(() async {
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test(
    'addition in progress is not treated as an orphan by reconciliation',
    () async {
      final _GatedSaveStorage storage = _GatedSaveStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer container = createContainer(storage);
      final VaccinationCardAttachmentController controller =
          await readyController(container);
      picker.cameraPath = (await writeSourcePng(
        sourceDirectory,
        'concurrent_add.png',
      )).path;

      final Future<VaccinationCardAttachmentAddResult> addFuture = controller
          .addFromCamera();
      await storage.saveReached.future.timeout(_timeout);
      final String storedPath = storage.savedPath!;

      expect(File(storedPath).existsSync(), isTrue);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );

      final VaccinationCardAttachmentReconciler reconciler =
          VaccinationCardAttachmentReconciler(
            database: database,
            storage: storage,
            coordinator: coordinator,
          );
      bool reconcileFinished = false;
      final Future<VaccinationCardReconciliationReport> reconcileFuture =
          reconciler.reconcile();
      unawaited(
        reconcileFuture.then<void>(
          (_) => reconcileFinished = true,
          onError: (Object _, StackTrace _) {},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(reconcileFinished, isFalse);
      expect(File(storedPath).existsSync(), isTrue);

      storage.saveGate.complete();
      final VaccinationCardAttachmentAddResult addResult = await addFuture
          .timeout(_timeout);
      final VaccinationCardReconciliationReport report = await reconcileFuture
          .timeout(_timeout);

      expect(addResult.status, VaccinationCardAttachmentAddStatus.success);
      expect(addResult.added, hasLength(1));
      expect(addResult.added.single.filePath, storedPath);
      expect(report.completed, isTrue);
      expect(report.orphanFilesRemoved, 0);
      expect(File(storedPath).existsSync(), isTrue);
      final List<Map<String, Object?>> rows = await database.database.query(
        'vaccination_card_attachments',
      );
      expect(rows, hasLength(1));
      expect(rows.single['file_path'], storedPath);
    },
  );

  test(
    'deletion in progress is not restored or purged by reconciliation',
    () async {
      final _GatedQuarantineStorage storage = _GatedQuarantineStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer container = createContainer(storage);
      final VaccinationCardAttachmentController controller =
          await readyController(container);
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'concurrent_delete.png',
      );

      final Future<VaccinationCardAttachmentDeleteResult> deleteFuture =
          controller.deleteAttachment(
            childId: activeChild.id,
            attachmentId: attachment.id,
          );
      await storage.quarantined.future.timeout(_timeout);

      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isTrue);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );

      final VaccinationCardAttachmentReconciler reconciler =
          VaccinationCardAttachmentReconciler(
            database: database,
            storage: storage,
            coordinator: coordinator,
          );
      bool reconcileFinished = false;
      final Future<VaccinationCardReconciliationReport> reconcileFuture =
          reconciler.reconcile();
      unawaited(
        reconcileFuture.then<void>(
          (_) => reconcileFinished = true,
          onError: (Object _, StackTrace _) {},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(reconcileFinished, isFalse);
      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isTrue);

      storage.quarantineGate.complete();
      final VaccinationCardAttachmentDeleteResult deleteResult =
          await deleteFuture.timeout(_timeout);
      final VaccinationCardReconciliationReport report = await reconcileFuture
          .timeout(_timeout);

      expect(deleteResult.status, VaccinationCardAttachmentDeleteStatus.deleted);
      expect(report.completed, isTrue);
      expect(report.quarantinedFilesRestored, 0);
      expect(report.quarantinedFilesPurged, 0);
      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNull,
      );
    },
  );

  test(
    'child deletion waits for an in-progress attachment addition',
    () async {
      final _GatedSaveStorage storage = _GatedSaveStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer container = createContainer(storage);
      final VaccinationCardAttachmentController controller =
          await readyController(container);
      final VaccinationCardAttachment otherAttachment =
          await addStoredAttachment(
            database,
            baseDirectory,
            childId: otherChild.id,
            name: 'other_child_keep.png',
          );
      picker.cameraPath = (await writeSourcePng(
        sourceDirectory,
        'child_delete_add.png',
      )).path;

      final Future<VaccinationCardAttachmentAddResult> addFuture = controller
          .addFromCamera();
      await storage.saveReached.future.timeout(_timeout);

      bool deleteFinished = false;
      final Future<void> deleteFuture = container
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);
      unawaited(
        deleteFuture.then<void>(
          (_) => deleteFinished = true,
          onError: (Object _, StackTrace _) {},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(deleteFinished, isFalse);
      expect(
        await database.database.query(
          'children',
          where: 'id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        hasLength(1),
      );
      expect(await File(storage.savedPath!).exists(), isTrue);

      storage.saveGate.complete();
      final VaccinationCardAttachmentAddResult addResult = await addFuture
          .timeout(_timeout);
      await deleteFuture.timeout(_timeout);

      expect(addResult.status, VaccinationCardAttachmentAddStatus.success);
      final VaccinationCardAttachment added = addResult.added.single;
      expect(added.childId, activeChild.id);
      expect(
        await database.database.query(
          'children',
          where: 'id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        isEmpty,
      );
      expect(
        await database.database.query(
          'vaccination_card_attachments',
          where: 'child_id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        isEmpty,
      );
      expect(await File(added.filePath).exists(), isFalse);
      expect(Directory(p.dirname(added.filePath)).existsSync(), isFalse);
      expect(await File(otherAttachment.filePath).exists(), isTrue);
      expect(
        await repository.getAttachment(otherChild.id, otherAttachment.id),
        isNotNull,
      );
    },
  );

  test(
    'database failure after quarantine restores the file and releases coordination',
    () async {
      final VaccinationCardPhotoStorage storage = VaccinationCardPhotoStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer container = createContainer(storage);
      final VaccinationCardAttachmentController controller =
          await readyController(container);
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'db_failure_restore.png',
      );
      await database.database.execute('''
        CREATE TRIGGER fail_attachment_delete
        BEFORE DELETE ON vaccination_card_attachments
        BEGIN
          SELECT RAISE(ABORT, 'simulated delete failure');
        END;
      ''');

      final VaccinationCardAttachmentDeleteResult failed = await controller
          .deleteAttachment(
            childId: activeChild.id,
            attachmentId: attachment.id,
          );
      expect(
        failed.status,
        VaccinationCardAttachmentDeleteStatus.databaseFailure,
      );
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );

      final VaccinationCardReconciliationReport report =
          await VaccinationCardAttachmentReconciler(
            database: database,
            storage: storage,
            coordinator: coordinator,
          ).reconcile().timeout(_timeout);
      expect(report.completed, isTrue);
      expect(report.quarantinedFilesRestored, 0);
      expect(report.quarantinedFilesPurged, 0);
      expect(await File(attachment.filePath).exists(), isTrue);

      await database.database.execute('DROP TRIGGER fail_attachment_delete');
      final VaccinationCardAttachmentDeleteResult retried = await controller
          .deleteAttachment(
            childId: activeChild.id,
            attachmentId: attachment.id,
          )
          .timeout(_timeout);
      expect(retried.status, VaccinationCardAttachmentDeleteStatus.deleted);
      expect(await File(attachment.filePath).exists(), isFalse);
    },
  );

  test(
    'cleanup failure after commit stays recoverable and reconciliation resolves it',
    () async {
      final _FailOncePurgeStorage storage = _FailOncePurgeStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer container = createContainer(storage);
      final VaccinationCardAttachmentController controller =
          await readyController(container);
      final VaccinationCardAttachment attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'purge_failure_recover.png',
      );

      final VaccinationCardAttachmentDeleteResult result = await controller
          .deleteAttachment(
            childId: activeChild.id,
            attachmentId: attachment.id,
          );
      expect(
        result.status,
        VaccinationCardAttachmentDeleteStatus.deletedCleanupPending,
      );
      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isTrue);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNull,
      );

      final VaccinationCardReconciliationReport report =
          await VaccinationCardAttachmentReconciler(
            database: database,
            storage: storage,
            coordinator: coordinator,
          ).reconcile().timeout(_timeout);
      expect(report.completed, isTrue);
      expect(report.quarantinedFilesPurged, 1);
      expect(await File(attachment.filePath).exists(), isFalse);
      expect(await File('${attachment.filePath}.deleting').exists(), isFalse);
    },
  );

  test('coordinator releases child and reconciliation locks after errors', () async {
    final VaccinationCardAttachmentCoordinator direct =
        VaccinationCardAttachmentCoordinator();

    await expectLater(
      direct.runForChild<void>(7, () async {
        throw StateError('child operation failure');
      }),
      throwsStateError,
    );
    expect(
      await direct.runForChild<String>(7, () async => 'child-ok').timeout(_timeout),
      'child-ok',
    );

    await expectLater(
      direct.runReconciliation<void>(() async {
        throw StateError('reconciliation failure');
      }),
      throwsStateError,
    );
    expect(
      await direct
          .runReconciliation<String>(() async => 'reconcile-ok')
          .timeout(_timeout),
      'reconcile-ok',
    );
  });

  test(
    'coordinator overlaps different children and serializes the same child',
    () async {
      final VaccinationCardAttachmentCoordinator direct =
          VaccinationCardAttachmentCoordinator();
      final Completer<void> firstStarted = Completer<void>();
      final Completer<void> releaseFirst = Completer<void>();
      final List<String> events = <String>[];

      final Future<void> first = direct.runForChild<void>(1, () async {
        events.add('first-start');
        firstStarted.complete();
        await releaseFirst.future;
        events.add('first-end');
      });
      await firstStarted.future.timeout(_timeout);

      final Future<void> second = direct.runForChild<void>(2, () async {
        events.add('second-child');
      });
      await second.timeout(_timeout);
      expect(events, contains('second-child'));

      final Future<void> queuedSameChild = direct.runForChild<void>(1, () async {
        events.add('queued-same-child');
      });
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(events, isNot(contains('queued-same-child')));

      releaseFirst.complete();
      await Future.wait<void>(<Future<void>>[
        first,
        queuedSameChild,
      ]).timeout(_timeout);
      expect(
        events.indexOf('first-end'),
        lessThan(events.indexOf('queued-same-child')),
      );
    },
  );

  test(
    'reconciliation waits for active operations and blocks new ones',
    () async {
      final VaccinationCardAttachmentCoordinator direct =
          VaccinationCardAttachmentCoordinator();
      final Completer<void> activeStarted = Completer<void>();
      final Completer<void> releaseActive = Completer<void>();
      final List<String> order = <String>[];

      final Future<void> active = direct.runForChild<void>(1, () async {
        order.add('active-child');
        activeStarted.complete();
        await releaseActive.future;
      });
      await activeStarted.future.timeout(_timeout);

      final Future<String> reconciliation = direct.runReconciliation<String>(
        () async {
          order.add('reconciliation');
          return 'report';
        },
      );
      final Future<String> queuedChild = direct.runForChild<String>(
        2,
        () async {
          order.add('queued-child');
          return 'child';
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(order, <String>['active-child']);

      releaseActive.complete();
      await active.timeout(_timeout);
      expect(await reconciliation.timeout(_timeout), 'report');
      expect(await queuedChild.timeout(_timeout), 'child');
      expect(order, <String>[
        'active-child',
        'reconciliation',
        'queued-child',
      ]);
    },
  );
}
