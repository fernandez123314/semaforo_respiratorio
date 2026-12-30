import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_attachment_event.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Directory sourceDirectory;
  late Directory pickerTempDirectory;
  late _ControllableTempCleanup pickerTempCleanup;
  late FakeVaccinationCardPhotoPicker picker;
  late SharedPreferences preferences;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late ProviderContainer container;
  late VaccinationCardAttachmentRepository repository;
  late VaccinationCardAttachmentController controller;
  late VaccinationCardPhotoStorage storage;

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_controller_',
    );
    sourceDirectory = Directory(p.join(baseDirectory.path, 'sources'))
      ..createSync(recursive: true);
    pickerTempDirectory = Directory(p.join(baseDirectory.path, 'picker_cache'))
      ..createSync(recursive: true);
    pickerTempCleanup = _ControllableTempCleanup(
      temporaryDirectoryProvider: () async => pickerTempDirectory,
    );
    picker = FakeVaccinationCardPhotoPicker();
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
    storage = VaccinationCardPhotoStorage(baseDirectory: baseDirectory);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          pickerTempCleanup,
        ),
      ],
    );
    addTearDown(container.dispose);
    await container.read(familyControllerProvider.future);
    repository = container.read(vaccinationCardAttachmentRepositoryProvider);
    controller = container.read(vaccinationCardAttachmentControllerProvider);
  });

  tearDown(() async {
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test(
    'camera add stores private copy and persists metadata and audit',
    () async {
      final File source = await writeSourcePng(sourceDirectory, 'camera.png');
      picker.cameraPath = source.path;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.isSuccess, isTrue);
      expect(result.failures, isEmpty);
      expect(result.added, hasLength(1));
      expect(result.inputCount, 1);
      expect(result.succeededCount, 1);
      expect(result.failedCount, 0);
      expect(result.pendingCleanup, isEmpty);
      expect(result.hasPendingCleanup, isFalse);
      final VaccinationCardAttachment attachment = result.added.single;
      expect(attachment.childId, activeChild.id);
      expect(attachment.filePath, isNot(source.path));
      expect(await source.exists(), isTrue);
      expect(
        p.basename(p.dirname(attachment.filePath)),
        'child_${activeChild.id}',
      );
      expect(
        p.isWithin(
          p.join(
            baseDirectory.path,
            VaccinationCardPhotoStorage.rootFolderName,
          ),
          attachment.filePath,
        ),
        isTrue,
      );
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(await storage.exists(attachment.filePath), isTrue);
      expect(picker.cameraCalls, 1);

      final List<Map<String, Object?>> rows = await database.database.query(
        'vaccination_card_attachments',
      );
      expect(rows, hasLength(1));
      expect(rows.single['child_id'], activeChild.id);
      expect(rows.single['file_path'], attachment.filePath);
      expect(rows.single['file_path'], isNot(source.path));

      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);
      expect(events.single.attachmentId, attachment.id);

      final List<Map<String, Object?>> otherRows = await database.database
          .query(
            'vaccination_card_attachments',
            where: 'child_id = ?',
            whereArgs: <Object?>[otherChild.id],
          );
      expect(otherRows, isEmpty);
      expect(
        Directory(p.join(baseDirectory.path, 'child_photos')).existsSync(),
        isFalse,
      );
    },
  );

  test(
    'camera cancellation returns cancelled without records or errors',
    () async {
      picker.cameraPath = null;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(result.status, VaccinationCardAttachmentAddStatus.cancelled);
      expect(result.isCancelled, isTrue);
      expect(result.added, isEmpty);
      expect(result.failures, isEmpty);
      expect(result.inputCount, 0);
      expect(result.pendingCleanup, isEmpty);
      expect(picker.cameraCalls, 1);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
    },
  );

  test('gallery cancellation returns cancelled without records', () async {
    picker.galleryPaths = const <String>[];

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromGallery();

    expect(result.status, VaccinationCardAttachmentAddStatus.cancelled);
    expect(result.added, isEmpty);
    expect(result.failures, isEmpty);
    expect(result.inputCount, 0);
    expect(result.pendingCleanup, isEmpty);
    expect(picker.galleryCalls, 1);
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
  });

  test(
    'gallery forwards remaining capacity and keeps successful photos',
    () async {
      for (int i = 0; i < 3; i++) {
        await addStoredAttachment(
          database,
          baseDirectory,
          childId: activeChild.id,
          name: 'vcard_existing_$i.png',
        );
      }
      final File good1 = await writeSourcePng(sourceDirectory, 'good1.png');
      final File bad = File(p.join(sourceDirectory.path, 'bad.jpg'));
      await bad.writeAsString('not an image');
      final File good2 = await writeSourcePng(sourceDirectory, 'good2.png');
      picker.galleryPaths = <String>[good1.path, bad.path, good2.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(picker.lastGalleryLimit, 9);
      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(2));
      expect(result.failures, hasLength(1));
      expect(result.inputCount, 3);
      expect(result.succeededCount, 2);
      expect(result.failedCount, 1);
      expect(result.pendingCleanup, isEmpty);
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.validation,
      );
      expect(result.hasPartialFailures, isTrue);
      for (final VaccinationCardAttachment attachment in result.added) {
        expect(await File(attachment.filePath).exists(), isTrue);
        expect(attachment.filePath, isNot(good1.path));
        expect(attachment.filePath, isNot(good2.path));
      }

      final List<VaccinationCardAttachment> stored = await repository
          .listAttachments(activeChild.id);
      expect(stored, hasLength(5));
      expect(
        stored.map((VaccinationCardAttachment a) => a.filePath),
        isNot(contains(bad.path)),
      );
      expect(
        stored.map((VaccinationCardAttachment a) => a.filePath),
        isNot(contains(good1.path)),
      );
      expect(
        stored.map((VaccinationCardAttachment a) => a.filePath),
        isNot(contains(good2.path)),
      );
      expect(await bad.exists(), isTrue);
    },
  );

  test(
    'gallery enforces remaining capacity even when picker returns extra',
    () async {
      for (int i = 0; i < 11; i++) {
        await addStoredAttachment(
          database,
          baseDirectory,
          childId: activeChild.id,
          name: 'vcard_full_$i.png',
        );
      }
      final List<String> sources = <String>[];
      for (int i = 0; i < 3; i++) {
        sources.add(
          (await writeSourcePng(sourceDirectory, 'extra_$i.png')).path,
        );
      }
      picker.galleryPaths = sources;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(picker.lastGalleryLimit, 1);
      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(1));
      expect(result.failures, hasLength(2));
      expect(result.inputCount, 3);
      expect(result.succeededCount, 1);
      expect(result.failedCount, 2);
      expect(result.pendingCleanup, isEmpty);
      expect(
        result.failures.every(
          (VaccinationCardAttachmentAddFailure failure) =>
              failure.kind == VaccinationCardAttachmentAddFailureKind.capacity,
        ),
        isTrue,
      );
      expect(
        await repository.listAttachments(activeChild.id),
        hasLength(VaccinationCardAttachmentRepository.maxAttachmentsPerChild),
      );
      final List<FileSystemEntity> files = Directory(
        p.join(
          baseDirectory.path,
          VaccinationCardPhotoStorage.rootFolderName,
          'child_${activeChild.id}',
        ),
      ).listSync();
      expect(files, hasLength(12));
    },
  );

  test('capacity reached is reported before invoking the picker', () async {
    for (int i = 0; i < 12; i++) {
      await addStoredAttachment(
        database,
        baseDirectory,
        childId: activeChild.id,
        name: 'vcard_max_$i.png',
      );
    }
    picker.cameraPath = (await writeSourcePng(sourceDirectory, 'one.png')).path;
    picker.galleryPaths = <String>[picker.cameraPath!];

    final VaccinationCardAttachmentAddResult camera = await controller
        .addFromCamera();
    final VaccinationCardAttachmentAddResult gallery = await controller
        .addFromGallery();

    expect(camera.status, VaccinationCardAttachmentAddStatus.capacityReached);
    expect(gallery.status, VaccinationCardAttachmentAddStatus.capacityReached);
    expect(camera.inputCount, 0);
    expect(gallery.inputCount, 0);
    expect(camera.failures, hasLength(1));
    expect(gallery.failures, hasLength(1));
    expect(camera.pendingCleanup, isEmpty);
    expect(gallery.pendingCleanup, isEmpty);
    expect(picker.cameraCalls, 0);
    expect(picker.galleryCalls, 0);
  });

  test('invalid source reports validation failure without records', () async {
    final File missing = File(p.join(sourceDirectory.path, 'missing.png'));
    picker.cameraPath = missing.path;

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.validationFailure);
    expect(result.added, isEmpty);
    expect(result.inputCount, 1);
    expect(result.failedCount, 1);
    expect(result.pendingCleanup, isEmpty);
    expect(
      result.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.validation,
    );
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
  });

  test('database failure removes the newly copied private file', () async {
    final File source = await writeSourcePng(sourceDirectory, 'db-fail.png');
    picker.cameraPath = source.path;
    await database.database.execute('''
      CREATE TRIGGER fail_attachment_insert
      BEFORE INSERT ON vaccination_card_attachments
      BEGIN
        SELECT RAISE(ABORT, 'simulated insert failure');
      END;
    ''');

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.unexpectedFailure);
    expect(result.added, isEmpty);
    expect(result.inputCount, 1);
    expect(result.failedCount, 1);
    expect(result.failures, hasLength(1));
    expect(result.pendingCleanup, isEmpty);
    expect(result.hasPendingCleanup, isFalse);
    expect(
      result.failures.map(
        (VaccinationCardAttachmentAddFailure failure) => failure.kind,
      ),
      contains(VaccinationCardAttachmentAddFailureKind.database),
    );
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
    expect(await repository.listEventsForChild(activeChild.id), isEmpty);
    final Directory childDirectory = Directory(
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_${activeChild.id}',
      ),
    );
    if (childDirectory.existsSync()) {
      expect(childDirectory.listSync(), isEmpty);
    }
    expect(await source.exists(), isTrue);
  });

  test('picker exceptions surface as typed unexpected failures', () async {
    picker.cameraError = const VaccinationCardPhotoPickerException(
      source: VaccinationCardPhotoPickSource.camera,
    );

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.unexpectedFailure);
    expect(
      result.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.picker,
    );
    expect(result.toString(), isNot(contains('camera-access')));
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
  });

  test(
    'successful camera import deletes owned picker temporary file and folder',
    () async {
      final Directory sessionDirectory = Directory(
        p.join(pickerTempDirectory.path, 'picker-session'),
      );
      final File temporarySource = await writeSourcePng(
        sessionDirectory,
        'camera.jpg',
      );
      picker.cameraPath = temporarySource.path;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(1));
      final VaccinationCardAttachment attachment = result.added.single;
      expect(await File(attachment.filePath).exists(), isTrue);
      final List<VaccinationCardAttachment> stored = await repository
          .listAttachments(activeChild.id);
      expect(stored.single.filePath, attachment.filePath);
      expect(await temporarySource.exists(), isFalse);
      expect(await sessionDirectory.exists(), isFalse);
    },
  );

  test(
    'gallery partial success deletes every returned temporary picker file',
    () async {
      final File good1 = await writeSourcePng(
        Directory(p.join(pickerTempDirectory.path, 'gallery-session')),
        'good1.png',
      );
      final File invalid = File(
        p.join(pickerTempDirectory.path, 'gallery-session', 'bad.jpg'),
      );
      await invalid.writeAsString('not an image');
      final File good2 = await writeSourcePng(
        Directory(p.join(pickerTempDirectory.path, 'gallery-session')),
        'good2.png',
      );
      picker.galleryPaths = <String>[good1.path, invalid.path, good2.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(2));
      expect(result.failures, hasLength(1));
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.validation,
      );
      for (final VaccinationCardAttachment attachment in result.added) {
        expect(await File(attachment.filePath).exists(), isTrue);
      }
      expect(await repository.listAttachments(activeChild.id), hasLength(2));
      expect(await good1.exists(), isFalse);
      expect(await invalid.exists(), isFalse);
      expect(await good2.exists(), isFalse);
      expect(await good1.parent.exists(), isFalse);
    },
  );

  test(
    'validation failure deletes owned temporary file without records',
    () async {
      final Directory sessionDirectory = Directory(
        p.join(pickerTempDirectory.path, 'invalid-session'),
      )..createSync(recursive: true);
      final File invalid = File(p.join(sessionDirectory.path, 'corrupted.png'));
      await invalid.writeAsString('corrupted image bytes');
      picker.cameraPath = invalid.path;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(
        result.status,
        VaccinationCardAttachmentAddStatus.validationFailure,
      );
      expect(result.added, isEmpty);
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.validation,
      );
      expect(await invalid.exists(), isFalse);
      expect(await sessionDirectory.exists(), isFalse);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
    },
  );

  test('failed database import still deletes owned temporary file', () async {
    final File temporarySource = await writeSourcePng(
      Directory(p.join(pickerTempDirectory.path, 'db-failure-session')),
      'db-failure.png',
    );
    picker.cameraPath = temporarySource.path;
    await database.database.execute('''
      CREATE TRIGGER fail_attachment_insert
      BEFORE INSERT ON vaccination_card_attachments
      BEGIN
        SELECT RAISE(ABORT, 'simulated insert failure');
      END;
    ''');

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.unexpectedFailure);
    expect(result.added, isEmpty);
    expect(
      result.failures.map(
        (VaccinationCardAttachmentAddFailure failure) => failure.kind,
      ),
      contains(VaccinationCardAttachmentAddFailureKind.database),
    );
    expect(await temporarySource.exists(), isFalse);
    expect(await temporarySource.parent.exists(), isFalse);
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
    expect(await repository.listEventsForChild(activeChild.id), isEmpty);
  });

  test(
    'temporary cleanup failure does not compromise a successful import',
    () async {
      final File temporarySource = await writeSourcePng(
        pickerTempDirectory,
        'cleanup-failure.png',
      );
      picker.cameraPath = temporarySource.path;
      pickerTempCleanup.shouldFailDelete = true;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(pickerTempCleanup.deleteAttempts, 1);
      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(1));
      expect(result.inputCount, 1);
      expect(result.failures, isEmpty);
      expect(result.pendingCleanup, hasLength(1));
      expect(
        result.pendingCleanup.single.kind,
        VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
      );
      expect(result.hasPendingCleanup, isTrue);
      final VaccinationCardAttachment attachment = result.added.single;
      expect(await File(attachment.filePath).exists(), isTrue);
      expect(await repository.listAttachments(activeChild.id), hasLength(1));
      expect(await repository.listEventsForChild(activeChild.id), hasLength(1));
      expect(await temporarySource.exists(), isTrue);
    },
  );

  test(
    'temporary cleanup failure preserves validation failure result',
    () async {
      final File invalid = File(
        p.join(pickerTempDirectory.path, 'invalid.png'),
      );
      await invalid.writeAsString('corrupted image bytes');
      picker.cameraPath = invalid.path;
      pickerTempCleanup.shouldFailDelete = true;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(pickerTempCleanup.deleteAttempts, 1);
      expect(
        result.status,
        VaccinationCardAttachmentAddStatus.validationFailure,
      );
      expect(result.added, isEmpty);
      expect(result.inputCount, 1);
      expect(result.failedCount, 1);
      expect(result.failures, hasLength(1));
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.validation,
      );
      expect(result.pendingCleanup, hasLength(1));
      expect(
        result.pendingCleanup.single.kind,
        VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
      );
      expect(result.hasPendingCleanup, isTrue);
      expect(await invalid.exists(), isTrue);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
    },
  );

  test(
    'missing temporary source file is not reported as pending cleanup',
    () async {
      picker.cameraPath = p.join(pickerTempDirectory.path, 'missing.png');

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(
        result.status,
        VaccinationCardAttachmentAddStatus.validationFailure,
      );
      expect(result.added, isEmpty);
      expect(result.inputCount, 1);
      expect(result.failures, hasLength(1));
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.validation,
      );
      expect(result.pendingCleanup, isEmpty);
      expect(result.hasPendingCleanup, isFalse);
    },
  );

  test(
    'gallery selection smaller than limit accounts only returned photos',
    () async {
      final Directory sessionDirectory = Directory(
        p.join(pickerTempDirectory.path, 'partial-selection-session'),
      );
      final File first = await writeSourcePng(sessionDirectory, 'first.png');
      final File second = await writeSourcePng(sessionDirectory, 'second.png');
      final File unselected = await writeSourcePng(
        sessionDirectory,
        'unselected.png',
      );
      picker.galleryPaths = <String>[first.path, second.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(picker.lastGalleryLimit, 12);
      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.inputCount, 2);
      expect(result.succeededCount, 2);
      expect(result.failedCount, 0);
      expect(result.added, hasLength(2));
      expect(result.failures, isEmpty);
      expect(result.pendingCleanup, isEmpty);
      expect(await first.exists(), isFalse);
      expect(await second.exists(), isFalse);
      expect(await unselected.exists(), isTrue);
    },
  );

  test('multiple failed inputs each contribute exactly one result', () async {
    final File missing1 = File(p.join(sourceDirectory.path, 'missing1.png'));
    final File missing2 = File(p.join(sourceDirectory.path, 'missing2.png'));
    picker.galleryPaths = <String>[missing1.path, missing2.path];

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromGallery();

    expect(result.status, VaccinationCardAttachmentAddStatus.validationFailure);
    expect(result.inputCount, 2);
    expect(result.succeededCount, 0);
    expect(result.failedCount, 2);
    expect(result.added, isEmpty);
    expect(result.failures, hasLength(2));
    expect(
      result.failures.every(
        (VaccinationCardAttachmentAddFailure failure) =>
            failure.kind == VaccinationCardAttachmentAddFailureKind.validation,
      ),
      isTrue,
    );
    expect(result.pendingCleanup, isEmpty);
    expect(await missing1.exists(), isFalse);
    expect(await missing2.exists(), isFalse);
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
  });

  test(
    'duplicate input paths are processed independently and counted twice',
    () async {
      final File temporary = await writeSourcePng(
        Directory(p.join(pickerTempDirectory.path, 'duplicate-session')),
        'duplicate.png',
      );
      picker.galleryPaths = <String>[temporary.path, temporary.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.inputCount, 2);
      expect(result.succeededCount, 2);
      expect(result.failedCount, 0);
      expect(result.added, hasLength(2));
      expect(result.failures, isEmpty);
      expect(result.pendingCleanup, isEmpty);
      expect(
        result.added
            .map((VaccinationCardAttachment attachment) => attachment.filePath)
            .toSet(),
        hasLength(2),
      );
      expect(await repository.listAttachments(activeChild.id), hasLength(2));
      expect(await temporary.exists(), isFalse);
      expect(pickerTempCleanup.deleteAttempts, 1);
    },
  );

  test(
    'duplicate input paths enforce capacity with one outcome per input',
    () async {
      for (int i = 0; i < 11; i++) {
        await addStoredAttachment(
          database,
          baseDirectory,
          childId: activeChild.id,
          name: 'vcard_dup_full_$i.png',
        );
      }
      final File source = await writeSourcePng(sourceDirectory, 'dup.png');
      picker.galleryPaths = <String>[source.path, source.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.inputCount, 2);
      expect(result.added, hasLength(1));
      expect(result.failures, hasLength(1));
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.capacity,
      );
      expect(result.failedCount, 1);
      expect(result.pendingCleanup, isEmpty);
      expect(await source.exists(), isTrue);
      expect(
        await repository.listAttachments(activeChild.id),
        hasLength(VaccinationCardAttachmentRepository.maxAttachmentsPerChild),
      );
    },
  );

  test(
    'import never deletes original gallery or camera source files',
    () async {
      final File good = await writeSourcePng(
        sourceDirectory,
        'original-good.png',
      );
      final File bad = File(p.join(sourceDirectory.path, 'original-bad.jpg'));
      await bad.writeAsBytes(<int>[1, 2, 3, 4]);
      final List<int> goodBytes = await good.readAsBytes();
      final List<int> badBytes = await bad.readAsBytes();
      picker.galleryPaths = <String>[good.path, bad.path];

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromGallery();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.added, hasLength(1));
      expect(result.failures, hasLength(1));
      expect(result.pendingCleanup, isEmpty);
      expect(await good.exists(), isTrue);
      expect(await bad.exists(), isTrue);
      expect(await good.readAsBytes(), goodBytes);
      expect(await bad.readAsBytes(), badBytes);
    },
  );

  test('database failure with failed copied-file and temporary cleanup keeps one failure and reports both remaining files', () async {
    final _DeleteFailingStorage failingStorage = _DeleteFailingStorage(
      baseDirectory: baseDirectory,
    );
    final ProviderContainer extraContainer = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          SharedPreferencesService(preferences),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(failingStorage),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          pickerTempCleanup,
        ),
      ],
    );
    addTearDown(extraContainer.dispose);
    await extraContainer.read(familyControllerProvider.future);
    final VaccinationCardAttachmentController extraController = extraContainer
        .read(vaccinationCardAttachmentControllerProvider);
    final File temporarySource = await writeSourcePng(
      Directory(p.join(pickerTempDirectory.path, 'double-cleanup-session')),
      'double-cleanup.png',
    );
    picker.cameraPath = temporarySource.path;
    pickerTempCleanup.shouldFailDelete = true;
    await database.database.execute('''
        CREATE TRIGGER fail_attachment_insert
        BEFORE INSERT ON vaccination_card_attachments
        BEGIN
          SELECT RAISE(ABORT, 'simulated insert failure');
        END;
      ''');

    final VaccinationCardAttachmentAddResult result = await extraController
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.unexpectedFailure);
    expect(result.inputCount, 1);
    expect(result.added, isEmpty);
    expect(result.failedCount, 1);
    expect(result.failures, hasLength(1));
    expect(
      result.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.database,
    );
    expect(failingStorage.deleteAttempts, 1);
    expect(result.pendingCleanup, hasLength(2));
    expect(
      result.pendingCleanup.map(
        (VaccinationCardAttachmentCleanupPending p) => p.kind,
      ),
      <VaccinationCardAttachmentCleanupKind>[
        VaccinationCardAttachmentCleanupKind.copiedStorageFile,
        VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
      ],
    );
    expect(result.hasPendingCleanup, isTrue);
    expect(await temporarySource.exists(), isTrue);
    final String storedPath = failingStorage.lastSavedPath!;
    expect(await File(storedPath).exists(), isTrue);
  });

  test(
    'copied-file cleanup that removes the file but throws is not pending',
    () async {
      final _DeleteFailingStorage failingStorage = _DeleteFailingStorage(
        baseDirectory: baseDirectory,
        deleteSucceedsBeforeThrow: true,
      );
      final ProviderContainer extraContainer = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          preferencesServiceProvider.overrideWithValue(
            SharedPreferencesService(preferences),
          ),
          vaccinationCardPhotoStorageProvider.overrideWithValue(failingStorage),
          vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
          vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
            pickerTempCleanup,
          ),
        ],
      );
      addTearDown(extraContainer.dispose);
      await extraContainer.read(familyControllerProvider.future);
      final VaccinationCardAttachmentController extraController = extraContainer
          .read(vaccinationCardAttachmentControllerProvider);
      final File source = await writeSourcePng(
        sourceDirectory,
        'cleanup-gone.png',
      );
      picker.cameraPath = source.path;
      await database.database.execute('''
        CREATE TRIGGER fail_attachment_insert
        BEFORE INSERT ON vaccination_card_attachments
        BEGIN
          SELECT RAISE(ABORT, 'simulated insert failure');
        END;
      ''');

      final VaccinationCardAttachmentAddResult result = await extraController
          .addFromCamera();

      expect(
        result.status,
        VaccinationCardAttachmentAddStatus.unexpectedFailure,
      );
      expect(result.inputCount, 1);
      expect(result.failures, hasLength(1));
      expect(
        result.failures.single.kind,
        VaccinationCardAttachmentAddFailureKind.database,
      );
      expect(failingStorage.deleteAttempts, 1);
      expect(result.pendingCleanup, isEmpty);
      expect(result.hasPendingCleanup, isFalse);
      expect(await File(failingStorage.lastSavedPath!).exists(), isFalse);
    },
  );

  test('temporary-directory inspection failure is handled conservatively without replacing the result', () async {
    final File temporarySource = await writeSourcePng(
      Directory(p.join(pickerTempDirectory.path, 'inspection-failure-session')),
      'inspection-failure.png',
    );
    picker.cameraPath = temporarySource.path;
    pickerTempCleanup.shouldFailInspection = true;

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.success);
    expect(result.inputCount, 1);
    expect(result.added, hasLength(1));
    expect(result.failures, isEmpty);
    expect(result.pendingCleanup, hasLength(1));
    expect(
      result.pendingCleanup.single.kind,
      VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
    );
    expect(result.hasPendingCleanup, isTrue);
    expect(result.pendingCleanup.single.cause, isA<StateError>());
  });

  test(
    'temporary cleanup that removes the file but throws is not pending',
    () async {
      final File temporarySource = await writeSourcePng(
        Directory(p.join(pickerTempDirectory.path, 'removed-temp-session')),
        'removed.png',
      );
      picker.cameraPath = temporarySource.path;
      pickerTempCleanup.shouldFailDelete = true;
      pickerTempCleanup.deleteSucceedsBeforeThrow = true;

      final VaccinationCardAttachmentAddResult result = await controller
          .addFromCamera();

      expect(result.status, VaccinationCardAttachmentAddStatus.success);
      expect(result.inputCount, 1);
      expect(result.added, hasLength(1));
      expect(result.failures, isEmpty);
      expect(result.pendingCleanup, isEmpty);
      expect(result.hasPendingCleanup, isFalse);
      expect(await temporarySource.exists(), isFalse);
    },
  );

  test('cleanup failure for an unrelated source path is not pending and keeps the original', () async {
    final File source = await writeSourcePng(
      sourceDirectory,
      'outside-temp.png',
    );
    final List<int> originalBytes = await source.readAsBytes();
    picker.cameraPath = source.path;
    pickerTempCleanup.shouldFailDelete = true;

    final VaccinationCardAttachmentAddResult result = await controller
        .addFromCamera();

    expect(result.status, VaccinationCardAttachmentAddStatus.success);
    expect(result.inputCount, 1);
    expect(result.added, hasLength(1));
    expect(result.failures, isEmpty);
    expect(result.pendingCleanup, isEmpty);
    expect(result.hasPendingCleanup, isFalse);
    expect(await source.exists(), isTrue);
    expect(await source.readAsBytes(), originalBytes);
  });

  test('picker launch is skipped when initiating child context cannot be persisted', () async {
    final ProviderContainer failingContainer = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        preferencesServiceProvider.overrideWithValue(
          _FailingPickerContextPreferences(
            SharedPreferencesService(preferences),
          ),
        ),
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          pickerTempCleanup,
        ),
      ],
    );
    addTearDown(failingContainer.dispose);
    await failingContainer.read(familyControllerProvider.future);
    final VaccinationCardAttachmentController failingController =
        failingContainer.read(vaccinationCardAttachmentControllerProvider);
    final File source = await writeSourcePng(
      sourceDirectory,
      'context-write-failure.png',
    );
    picker.cameraPath = source.path;
    picker.galleryPaths = <String>[source.path];

    final VaccinationCardAttachmentAddResult cameraResult =
        await failingController.addFromCamera();
    final VaccinationCardAttachmentAddResult galleryResult =
        await failingController.addFromGallery();

    expect(
      cameraResult.status,
      VaccinationCardAttachmentAddStatus.unexpectedFailure,
    );
    expect(
      cameraResult.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.unexpected,
    );
    expect(
      galleryResult.status,
      VaccinationCardAttachmentAddStatus.unexpectedFailure,
    );
    expect(
      galleryResult.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.unexpected,
    );
    expect(picker.cameraCalls, 0);
    expect(picker.galleryCalls, 0);
    expect(await repository.listAttachments(activeChild.id), isEmpty);
    expect(await source.exists(), isTrue);
  });

  test('persists initiating child context before camera picker launch and clears it after completion', () async {
    final SharedPreferencesService prefsService = SharedPreferencesService(
      preferences,
    );
    PendingPhotoPickerContext? observedDuringPick;
    String? firstToken;
    picker.beforePickFromCamera = () async {
      observedDuringPick = prefsService.pendingPhotoPickerContext;
    };
    final File source = await writeSourcePng(
      sourceDirectory,
      'context-camera.png',
    );

    picker.cameraPath = source.path;
    final VaccinationCardAttachmentAddResult success = await controller
        .addFromCamera();

    expect(success.isSuccess, isTrue);
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(observedDuringPick!.token.trim(), isNotEmpty);
    firstToken = observedDuringPick!.token;
    expect(prefsService.pendingPhotoPickerContext, isNull);

    picker.cameraPath = null;
    final VaccinationCardAttachmentAddResult cancelled = await controller
        .addFromCamera();

    expect(cancelled.isCancelled, isTrue);
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(observedDuringPick!.token, isNot(firstToken));
    expect(prefsService.pendingPhotoPickerContext, isNull);

    picker.cameraError = const VaccinationCardPhotoPickerException(
      source: VaccinationCardPhotoPickSource.camera,
    );
    final VaccinationCardAttachmentAddResult failed = await controller
        .addFromCamera();

    expect(failed.isSuccess, isFalse);
    expect(
      failed.failures.single.kind,
      VaccinationCardAttachmentAddFailureKind.picker,
    );
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(prefsService.pendingPhotoPickerContext, isNull);
  });

  test('persists and clears initiating child context for gallery success, cancellation, and error', () async {
    final SharedPreferencesService prefsService = SharedPreferencesService(
      preferences,
    );
    PendingPhotoPickerContext? observedDuringPick;
    picker.beforePickFromGallery = () async {
      observedDuringPick = prefsService.pendingPhotoPickerContext;
    };
    final File source = await writeSourcePng(
      sourceDirectory,
      'context-gallery.png',
    );

    picker.galleryPaths = <String>[source.path];
    final VaccinationCardAttachmentAddResult success = await controller
        .addFromGallery();

    expect(success.isSuccess, isTrue);
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(prefsService.pendingPhotoPickerContext, isNull);

    picker.galleryPaths = const <String>[];
    final VaccinationCardAttachmentAddResult cancelled = await controller
        .addFromGallery();

    expect(cancelled.isCancelled, isTrue);
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(prefsService.pendingPhotoPickerContext, isNull);

    picker.galleryError = StateError('gallery failed');
    final VaccinationCardAttachmentAddResult failed = await controller
        .addFromGallery();

    expect(failed.isSuccess, isFalse);
    expect(observedDuringPick, isNotNull);
    expect(observedDuringPick!.childId, activeChild.id);
    expect(prefsService.pendingPhotoPickerContext, isNull);
  });
}

class _ControllableTempCleanup extends VaccinationCardPhotoPickerTempCleanup {
  _ControllableTempCleanup({required super.temporaryDirectoryProvider});

  bool shouldFailDelete = false;
  bool deleteSucceedsBeforeThrow = false;
  bool shouldFailInspection = false;
  int deleteAttempts = 0;
  int inspectionAttempts = 0;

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
    inspectionAttempts++;
    if (shouldFailInspection) {
      throw StateError('simulated temporary inspection failure');
    }
    return super.hasRemainingTemporaryFile(filePath);
  }
}

class _DeleteFailingStorage extends VaccinationCardPhotoStorage {
  _DeleteFailingStorage({
    required super.baseDirectory,
    this.deleteSucceedsBeforeThrow = false,
  });

  final bool deleteSucceedsBeforeThrow;
  int deleteAttempts = 0;
  String? lastSavedPath;

  @override
  Future<String> saveFromPath({
    required int childId,
    required String sourcePath,
  }) async {
    final String storedPath = await super.saveFromPath(
      childId: childId,
      sourcePath: sourcePath,
    );
    lastSavedPath = storedPath;
    return storedPath;
  }

  @override
  Future<void> deleteIfExists(String filePath) async {
    deleteAttempts++;
    if (deleteSucceedsBeforeThrow) {
      await super.deleteIfExists(filePath);
    }
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

class _FailingPickerContextPreferences implements PreferencesService {
  _FailingPickerContextPreferences(this._inner);

  final PreferencesService _inner;

  @override
  bool get onboardingCompleted => _inner.onboardingCompleted;

  @override
  ThemeMode get themeMode => _inner.themeMode;

  @override
  Locale get locale => _inner.locale;

  @override
  int? get activeChildId => _inner.activeChildId;

  @override
  PendingPhotoPickerContext? get pendingPhotoPickerContext =>
      _inner.pendingPhotoPickerContext;

  @override
  Future<void> setOnboardingCompleted({required bool value}) =>
      _inner.setOnboardingCompleted(value: value);

  @override
  Future<void> setThemeMode(ThemeMode value) => _inner.setThemeMode(value);

  @override
  Future<void> setLocale(Locale value) => _inner.setLocale(value);

  @override
  Future<void> setActiveChildId(int? value) => _inner.setActiveChildId(value);

  @override
  Future<void> setPendingPhotoPickerContext(
    PendingPhotoPickerContext? value,
  ) async {
    throw StateError('simulated preference write failure');
  }
}
