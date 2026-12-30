import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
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
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_lost_data_recovery.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_lost_data_recovery_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_attachment_event.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_reconciler.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

const Duration _timeout = Duration(seconds: 5);

class _ControllableTempCleanup extends VaccinationCardPhotoPickerTempCleanup {
  _ControllableTempCleanup({required super.temporaryDirectoryProvider});

  bool shouldFailDelete = false;
  bool deleteSucceedsBeforeThrow = false;
  bool shouldFailInspection = false;
  int deleteAttempts = 0;

  @override
  Future<void> deleteTemporaryFile(String filePath) async {
    deleteAttempts++;
    if (shouldFailDelete) {
      if (deleteSucceedsBeforeThrow) {
        await super.deleteTemporaryFile(filePath);
      }
      throw StateError('simulated temporary cleanup failure');
    }
    return super.deleteTemporaryFile(filePath);
  }

  @override
  Future<bool> hasRemainingTemporaryFile(String filePath) async {
    if (shouldFailInspection) {
      throw StateError('simulated temporary inspection failure');
    }
    return super.hasRemainingTemporaryFile(filePath);
  }
}

class _GatedRecoveryStorage extends VaccinationCardPhotoStorage {
  _GatedRecoveryStorage({super.baseDirectory});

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Directory sourceDirectory;
  late Directory pickerTempDirectory;
  late _ControllableTempCleanup tempCleanup;
  late FakeVaccinationCardPhotoPicker picker;
  late SharedPreferences sharedPreferences;
  late PreferencesService preferences;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late VaccinationCardPhotoStorage storage;
  late ProviderContainer container;
  late VaccinationCardAttachmentRepository repository;
  late VaccinationCardLostDataRecovery recovery;

  ProviderContainer createContainer({
    VaccinationCardPhotoStorage? storageOverride,
    FakeVaccinationCardPhotoPicker? pickerOverride,
    VaccinationCardPhotoPickerTempCleanup? cleanupOverride,
  }) {
    final ProviderContainer next = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(preferences),
        vaccinationCardPhotoStorageProvider.overrideWithValue(
          storageOverride ?? storage,
        ),
        vaccinationCardPhotoPickerProvider.overrideWithValue(
          pickerOverride ?? picker,
        ),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          cleanupOverride ?? tempCleanup,
        ),
      ],
    );
    return next;
  }

  Future<String> writeLostPng(String name) async {
    final File file = await writeSourcePng(
      Directory(p.join(pickerTempDirectory.path, 'lost_session')),
      name,
    );
    return file.path;
  }

  void setLostData(
    List<String> paths, {
    VaccinationCardLostDataKind? kind = VaccinationCardLostDataKind.image,
    Object? pluginException,
  }) {
    picker.lostDataResponse = VaccinationCardLostDataResponse(
      paths: paths,
      kind: kind,
      pluginException: pluginException,
    );
  }

  Future<void> setContext(int childId, {String token = 'launch-token'}) {
    return preferences.setPendingPhotoPickerContext(
      PendingPhotoPickerContext(childId: childId, token: token),
    );
  }

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_lost_recovery_',
    );
    sourceDirectory = Directory(p.join(baseDirectory.path, 'sources'))
      ..createSync(recursive: true);
    pickerTempDirectory = Directory(p.join(baseDirectory.path, 'picker_cache'))
      ..createSync(recursive: true);
    tempCleanup = _ControllableTempCleanup(
      temporaryDirectoryProvider: () async => pickerTempDirectory,
    );
    SharedPreferences.setMockInitialValues(<String, Object>{});
    sharedPreferences = await SharedPreferences.getInstance();
    preferences = SharedPreferencesService(sharedPreferences);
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
    await preferences.setActiveChildId(activeChild.id);
    picker = FakeVaccinationCardPhotoPicker();
    storage = VaccinationCardPhotoStorage(baseDirectory: baseDirectory);
    container = createContainer();
    addTearDown(container.dispose);
    await container.read(familyControllerProvider.future);
    repository = container.read(vaccinationCardAttachmentRepositoryProvider);
    recovery = container.read(vaccinationCardLostDataRecoveryServiceProvider);
  });

  tearDown(() async {
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test('recovers one lost file into the initiating child private storage and cleans picker temp', () async {
    final String tempPath = await writeLostPng('single.png');
    await setContext(activeChild.id);
    setLostData(<String>[tempPath]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.recovered);
    expect(result.inputCount, 1);
    expect(result.recoveredCount, 1);
    expect(result.failedCount, 0);
    expect(result.childId, activeChild.id);
    expect(result.hasPendingCleanup, isFalse);
    expect(result.shouldNotify, isTrue);
    final List<VaccinationCardAttachment> attachments = await repository
        .listAttachments(activeChild.id);
    expect(attachments, hasLength(1));
    final String storedPath = attachments.single.filePath;
    expect(storedPath, isNot(tempPath));
    expect(await File(storedPath).exists(), isTrue);
    expect(await storage.exists(storedPath), isTrue);
    expect(
      p.isWithin(
        p.join(baseDirectory.path, VaccinationCardPhotoStorage.rootFolderName),
        storedPath,
      ),
      isTrue,
    );
    expect(await File(tempPath).exists(), isFalse);
    expect(preferences.pendingPhotoPickerContext, isNull);
    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(activeChild.id);
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationAttachmentEventType.created);
  });

  test(
    'recovers multiple lost files and cleans every picker temp file',
    () async {
      final String first = await writeLostPng('multi_one.png');
      final String second = await writeLostPng('multi_two.png');
      await setContext(activeChild.id);
      setLostData(<String>[first, second]);

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(result.status, VaccinationCardLostDataRecoveryStatus.recovered);
      expect(result.inputCount, 2);
      expect(result.recoveredCount, 2);
      expect(result.failedCount, 0);
      expect(await repository.listAttachments(activeChild.id), hasLength(2));
      expect(await File(first).exists(), isFalse);
      expect(await File(second).exists(), isFalse);
      expect(preferences.pendingPhotoPickerContext, isNull);
    },
  );

  test('no lost data returns noLostData and clears stale context', () async {
    await setContext(activeChild.id);
    picker.lostDataResponse = const VaccinationCardLostDataResponse.empty();

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.noLostData);
    expect(result.isNoLostData, isTrue);
    expect(result.shouldNotify, isFalse);
    expect(result.inputCount, 0);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(preferences.pendingPhotoPickerContext, isNull);
    expect(picker.retrieveLostDataCalls, 1);
  });

  test(
    'plugin lost-data exception returns pickerException and clears context',
    () async {
      await setContext(activeChild.id);
      setLostData(
        const <String>[],
        pluginException: PlatformException(
          code: 'picker_error',
          message: 'secret /tmp/private/lost.jpg',
        ),
      );

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(
        result.status,
        VaccinationCardLostDataRecoveryStatus.pickerException,
      );
      expect(result.recoveredCount, 0);
      expect(result.toString(), isNot(contains('/tmp/private')));
      expect(await repository.listAttachments(activeChild.id), isEmpty);
      expect(preferences.pendingPhotoPickerContext, isNull);
    },
  );

  test('retrieval throw returns pickerException, caches result, and does not crash', () async {
    await setContext(activeChild.id);
    picker.retrieveLostDataError = VaccinationCardLostDataPickerException(
      cause: PlatformException(code: 'retrieve_failed'),
    );

    final VaccinationCardLostDataRecoveryResult first = await recovery
        .recover();
    final VaccinationCardLostDataRecoveryResult second = await recovery
        .recover();

    expect(first.status, VaccinationCardLostDataRecoveryStatus.pickerException);
    expect(identical(first, second), isTrue);
    expect(picker.retrieveLostDataCalls, 1);
    expect(preferences.pendingPhotoPickerContext, isNull);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
  });

  test(
    'plugin exception with a temporary path cleans only app-owned temp files',
    () async {
      final String tempPath = await writeLostPng('exception_temp.png');
      final File original = await writeSourcePng(
        sourceDirectory,
        'original.png',
      );
      await setContext(activeChild.id);
      setLostData(<String>[
        tempPath,
        original.path,
      ], pluginException: PlatformException(code: 'picker_error'));

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(
        result.status,
        VaccinationCardLostDataRecoveryStatus.pickerException,
      );
      expect(result.pendingCleanup, isEmpty);
      expect(await File(tempPath).exists(), isFalse);
      expect(await original.exists(), isTrue);
      expect(await repository.listAttachments(activeChild.id), isEmpty);
    },
  );

  test('invalid file returns invalidFiles and cleans picker temp', () async {
    final File invalid = File(
      p.join(pickerTempDirectory.path, 'lost_session', 'corrupt.png'),
    );
    await invalid.parent.create(recursive: true);
    await invalid.writeAsBytes(<int>[1, 2, 3, 4], flush: true);
    await setContext(activeChild.id);
    setLostData(<String>[invalid.path]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.invalidFiles);
    expect(result.inputCount, 1);
    expect(result.recoveredCount, 0);
    expect(result.failedCount, 1);
    expect(result.pendingCleanup, isEmpty);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(await invalid.exists(), isFalse);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test('unsupported video lost data is rejected and cleaned', () async {
    final String tempPath = await writeLostPng('not_an_image.png');
    await setContext(activeChild.id);
    setLostData(<String>[tempPath], kind: VaccinationCardLostDataKind.video);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.invalidFiles);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(await File(tempPath).exists(), isFalse);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test(
    'capacity reached leaves existing photos intact and cleans picker temp',
    () async {
      for (int i = 0; i < 12; i++) {
        await addStoredAttachment(
          database,
          baseDirectory,
          childId: activeChild.id,
          name: 'existing_$i.png',
        );
      }
      final String tempPath = await writeLostPng('over_capacity.png');
      await setContext(activeChild.id);
      setLostData(<String>[tempPath]);

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(
        result.status,
        VaccinationCardLostDataRecoveryStatus.capacityReached,
      );
      expect(result.inputCount, 1);
      expect(result.recoveredCount, 0);
      expect(result.failedCount, 1);
      expect(await repository.listAttachments(activeChild.id), hasLength(12));
      expect(await File(tempPath).exists(), isFalse);
      expect(preferences.pendingPhotoPickerContext, isNull);
    },
  );

  test('partial recovery keeps fitting files and reports remaining capacity failure', () async {
    for (int i = 0; i < 11; i++) {
      await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'existing_$i.png',
      );
    }
    final String first = await writeLostPng('partial_one.png');
    final String second = await writeLostPng('partial_two.png');
    await setContext(activeChild.id);
    setLostData(<String>[first, second]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(
      result.status,
      VaccinationCardLostDataRecoveryStatus.partialRecovery,
    );
    expect(result.inputCount, 2);
    expect(result.recoveredCount, 1);
    expect(result.failedCount, 1);
    expect(await repository.listAttachments(activeChild.id), hasLength(12));
    expect(await File(first).exists(), isFalse);
    expect(await File(second).exists(), isFalse);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test('active child change after restart cannot redirect recovery', () async {
    await preferences.setActiveChildId(otherChild.id);
    final String tempPath = await writeLostPng('initiating_child.png');
    await setContext(activeChild.id, token: 'original-launch');
    setLostData(<String>[tempPath]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.recovered);
    expect(result.childId, activeChild.id);
    expect(await repository.listAttachments(activeChild.id), hasLength(1));
    expect(await repository.listAttachments(otherChild.id), isEmpty);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test('deleted initiating child does not attach elsewhere and cleans only app temp', () async {
    await container.read(familyControllerProvider.future);
    await container
        .read(familyControllerProvider.notifier)
        .deleteChild(otherChild.id);
    final String tempPath = await writeLostPng('deleted_child_temp.png');
    final File original = await writeSourcePng(
      sourceDirectory,
      'deleted_child_original.png',
    );
    final List<int> originalBytes = await original.readAsBytes();
    await setContext(otherChild.id, token: 'deleted-launch');
    setLostData(<String>[tempPath, original.path]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(
      result.status,
      VaccinationCardLostDataRecoveryStatus.childUnavailable,
    );
    expect(result.childId, otherChild.id);
    expect(result.shouldNotify, isTrue);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(await repository.childExists(otherChild.id), isFalse);
    expect(await File(tempPath).exists(), isFalse);
    expect(await original.exists(), isTrue);
    expect(await original.readAsBytes(), originalBytes);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test(
    'missing context never attaches to active child and cleans only app temp',
    () async {
      final String tempPath = await writeLostPng('missing_context_temp.png');
      final File original = await writeSourcePng(
        sourceDirectory,
        'missing_context_original.png',
      );
      setLostData(<String>[tempPath, original.path]);

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(
        result.status,
        VaccinationCardLostDataRecoveryStatus.childUnavailable,
      );
      expect(result.childId, isNull);
      expect(result.failedCount, 2);
      expect(await repository.listAttachments(activeChild.id), isEmpty);
      expect(await File(tempPath).exists(), isFalse);
      expect(await original.exists(), isTrue);
      expect(preferences.pendingPhotoPickerContext, isNull);
    },
  );

  test('malformed context is invalid, cleared, and never attaches', () async {
    final String tempPath = await writeLostPng('malformed_context.png');
    await sharedPreferences.setString(
      SharedPreferencesService.pendingPhotoPickerContextKey,
      'malformed-context-without-separator',
    );
    setLostData(<String>[tempPath]);

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(
      result.status,
      VaccinationCardLostDataRecoveryStatus.childUnavailable,
    );
    expect(result.childId, isNull);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(await File(tempPath).exists(), isFalse);
    expect(
      sharedPreferences.getString(
        SharedPreferencesService.pendingPhotoPickerContextKey,
      ),
      isNull,
    );
  });

  test(
    'non-positive child context is invalid, cleared, and never attaches',
    () async {
      final String tempPath = await writeLostPng('invalid_child_id.png');
      await sharedPreferences.setString(
        SharedPreferencesService.pendingPhotoPickerContextKey,
        'token:-5',
      );
      setLostData(<String>[tempPath]);

      final VaccinationCardLostDataRecoveryResult result = await recovery
          .recover();

      expect(
        result.status,
        VaccinationCardLostDataRecoveryStatus.childUnavailable,
      );
      expect(result.childId, isNull);
      expect(await repository.listAttachments(activeChild.id), isEmpty);
      expect(await File(tempPath).exists(), isFalse);
      expect(preferences.pendingPhotoPickerContext, isNull);
    },
  );

  test('cleanup failure preserves successful recovery outcome and reports pending cleanup', () async {
    final String tempPath = await writeLostPng('cleanup_failure.png');
    await setContext(activeChild.id);
    setLostData(<String>[tempPath]);
    tempCleanup.shouldFailDelete = true;

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(result.status, VaccinationCardLostDataRecoveryStatus.recovered);
    expect(result.recoveredCount, 1);
    expect(result.failedCount, 0);
    expect(result.hasPendingCleanup, isTrue);
    expect(result.pendingCleanupCount, 1);
    expect(
      result.pendingCleanup.single.kind,
      VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
    );
    expect(await File(tempPath).exists(), isTrue);
    expect(await repository.listAttachments(activeChild.id), hasLength(1));
  });

  test('cleanup failure preserves childUnavailable outcome', () async {
    final String tempPath = await writeLostPng('cleanup_failure_no_child.png');
    setLostData(<String>[tempPath]);
    tempCleanup.shouldFailDelete = true;

    final VaccinationCardLostDataRecoveryResult result = await recovery
        .recover();

    expect(
      result.status,
      VaccinationCardLostDataRecoveryStatus.childUnavailable,
    );
    expect(result.hasPendingCleanup, isTrue);
    expect(result.pendingCleanupCount, 1);
    expect(await File(tempPath).exists(), isTrue);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
  });

  test('repeated calls and reinitialization are idempotent and never duplicate imports', () async {
    final String tempPath = await writeLostPng('idempotent.png');
    await setContext(activeChild.id, token: 'idempotent-launch');
    setLostData(<String>[tempPath]);

    final List<VaccinationCardLostDataRecoveryResult> concurrent =
        await Future.wait(<Future<VaccinationCardLostDataRecoveryResult>>[
          recovery.recover(),
          recovery.recover(),
        ]);
    final VaccinationCardLostDataRecoveryResult repeated = await recovery
        .recover();

    expect(
      concurrent.first.status,
      VaccinationCardLostDataRecoveryStatus.recovered,
    );
    expect(identical(concurrent.first, concurrent.last), isTrue);
    expect(identical(concurrent.first, repeated), isTrue);
    expect(picker.retrieveLostDataCalls, 1);
    expect(await repository.listAttachments(activeChild.id), hasLength(1));
    expect(preferences.pendingPhotoPickerContext, isNull);

    final ProviderContainer secondContainer = createContainer();
    addTearDown(secondContainer.dispose);
    await secondContainer.read(familyControllerProvider.future);
    final VaccinationCardLostDataRecovery secondRecovery = secondContainer.read(
      vaccinationCardLostDataRecoveryServiceProvider,
    );

    final VaccinationCardLostDataRecoveryResult secondResult =
        await secondRecovery.recover();

    expect(
      secondResult.status,
      VaccinationCardLostDataRecoveryStatus.childUnavailable,
    );
    expect(await repository.listAttachments(activeChild.id), hasLength(1));
    expect(picker.retrieveLostDataCalls, 2);
    expect(preferences.pendingPhotoPickerContext, isNull);
  });

  test(
    'recovery does not race with reconciliation and its file is not orphaned',
    () async {
      final _GatedRecoveryStorage gatedStorage = _GatedRecoveryStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer gatedContainer = createContainer(
        storageOverride: gatedStorage,
      );
      addTearDown(gatedContainer.dispose);
      await gatedContainer.read(familyControllerProvider.future);
      final String tempPath = await writeLostPng('reconcile_race.png');
      await setContext(activeChild.id);
      setLostData(<String>[tempPath]);
      final VaccinationCardLostDataRecovery gatedRecovery = gatedContainer.read(
        vaccinationCardLostDataRecoveryServiceProvider,
      );

      final Future<VaccinationCardLostDataRecoveryResult> recoveryFuture =
          gatedRecovery.recover();
      await gatedStorage.saveReached.future.timeout(_timeout);
      final String storedPath = gatedStorage.savedPath!;
      expect(await File(storedPath).exists(), isTrue);

      final VaccinationCardAttachmentReconciler reconciler = gatedContainer
          .read(vaccinationCardAttachmentReconcilerProvider);
      bool reconciliationFinished = false;
      final Future<VaccinationCardReconciliationReport> reconciliationFuture =
          reconciler.reconcile();
      unawaited(
        reconciliationFuture.then<void>(
          (_) => reconciliationFinished = true,
          onError: (Object _, StackTrace _) {},
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(reconciliationFinished, isFalse);
      expect(await File(storedPath).exists(), isTrue);

      gatedStorage.saveGate.complete();
      final VaccinationCardLostDataRecoveryResult recoveryResult =
          await recoveryFuture.timeout(_timeout);
      final VaccinationCardReconciliationReport report =
          await reconciliationFuture.timeout(_timeout);

      expect(
        recoveryResult.status,
        VaccinationCardLostDataRecoveryStatus.recovered,
      );
      expect(recoveryResult.recoveredCount, 1);
      expect(report.completed, isTrue);
      expect(report.orphanFilesRemoved, 0);
      expect(await File(storedPath).exists(), isTrue);
      final List<VaccinationCardAttachment> attachments = await repository
          .listAttachments(activeChild.id);
      expect(attachments, hasLength(1));
      expect(attachments.single.filePath, storedPath);
    },
  );

  test(
    'recovery is serialized with child deletion and leaves no orphan',
    () async {
      final _GatedRecoveryStorage gatedStorage = _GatedRecoveryStorage(
        baseDirectory: baseDirectory,
      );
      final ProviderContainer gatedContainer = createContainer(
        storageOverride: gatedStorage,
      );
      addTearDown(gatedContainer.dispose);
      await gatedContainer.read(familyControllerProvider.future);
      final String tempPath = await writeLostPng('delete_race.png');
      await setContext(activeChild.id);
      setLostData(<String>[tempPath]);
      final VaccinationCardLostDataRecovery gatedRecovery = gatedContainer.read(
        vaccinationCardLostDataRecoveryServiceProvider,
      );

      final Future<VaccinationCardLostDataRecoveryResult> recoveryFuture =
          gatedRecovery.recover();
      await gatedStorage.saveReached.future.timeout(_timeout);
      final String storedPath = gatedStorage.savedPath!;

      final Future<Object?> deletionFuture = gatedContainer
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(await repository.childExists(activeChild.id), isTrue);

      gatedStorage.saveGate.complete();
      final VaccinationCardLostDataRecoveryResult recoveryResult =
          await recoveryFuture.timeout(_timeout);
      final Object? deletionResult = await deletionFuture.timeout(_timeout);

      expect(
        recoveryResult.status,
        VaccinationCardLostDataRecoveryStatus.recovered,
      );
      expect(deletionResult, isNotNull);
      expect(await repository.childExists(activeChild.id), isFalse);
      expect(await repository.hasAttachmentsForChild(activeChild.id), isFalse);
      expect(await File(storedPath).exists(), isFalse);
    },
  );
}
