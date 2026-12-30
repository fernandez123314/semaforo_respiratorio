import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_reconciler.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

class _BlockingInspectStorage extends VaccinationCardPhotoStorage {
  _BlockingInspectStorage({super.baseDirectory});

  final Completer<void> gate = Completer<void>();
  int inspectCalls = 0;

  @override
  Future<VaccinationCardPhotoStorageInventory> inspectStorage() async {
    inspectCalls++;
    await gate.future;
    return super.inspectStorage();
  }
}

class _FailingInspectStorage extends VaccinationCardPhotoStorage {
  _FailingInspectStorage({super.baseDirectory});

  @override
  Future<VaccinationCardPhotoStorageInventory> inspectStorage() {
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Guardian guardian;
  late VaccinationCardAttachmentRepository repository;
  late VaccinationCardPhotoStorage storage;
  late VaccinationCardAttachmentReconciler reconciler;

  Future<ChildProfile> createChild(String firstName, String lastName) {
    return createFixtureChild(
      database,
      guardian: guardian,
      firstName: firstName,
      lastName: lastName,
    );
  }

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_reconcile_',
    );
    guardian = await createFixtureGuardian(database);
    repository = VaccinationCardAttachmentRepository(database);
    storage = VaccinationCardPhotoStorage(baseDirectory: baseDirectory);
    reconciler = VaccinationCardAttachmentReconciler(
      database: database,
      storage: storage,
    );
  });

  tearDown(() async {
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test(
    'reconciles temp, deleting, orphan, and missing files idempotently',
    () async {
      final ChildProfile restoringChild = await createChild('Ana', 'Quispe');
      final ChildProfile purgeChild = await createChild('Luis', 'Mamani');
      final ChildProfile tempChild = await createChild('Eva', 'Rojas');
      final ChildProfile orphanFileChild = await createChild('Mia', 'Soto');
      final ChildProfile missingFileChild = await createChild('Leo', 'Paz');
      final ChildProfile healthyChild = await createChild('Noa', 'Vega');

      final VaccinationCardAttachment restoring = await addStoredAttachment(
        database,
        baseDirectory,
        childId: restoringChild.id,
        name: 'vcard_restore.png',
      );
      await File(restoring.filePath).rename('${restoring.filePath}.deleting');

      final File purgeFile = await writeStoredFile(
        baseDirectory,
        childId: purgeChild.id,
        name: 'vcard_orphan.png.deleting',
      );
      final File tempFile = await writeStoredFile(
        baseDirectory,
        childId: tempChild.id,
        name: 'vcard_stale.tmp',
      );
      final File orphanFile = await writeStoredFile(
        baseDirectory,
        childId: orphanFileChild.id,
        name: 'vcard_orphan.png',
      );
      final VaccinationCardAttachment missing = await addStoredAttachment(
        database,
        baseDirectory,
        childId: missingFileChild.id,
        name: 'vcard_missing.png',
        createFile: false,
      );
      final VaccinationCardAttachment healthy = await addStoredAttachment(
        database,
        baseDirectory,
        childId: healthyChild.id,
        name: 'vcard_healthy.png',
      );

      final File childPhotosSentinel = File(
        p.join(baseDirectory.path, 'child_photos', 'keep.jpg'),
      );
      await childPhotosSentinel.parent.create(recursive: true);
      await childPhotosSentinel.writeAsBytes(<int>[9, 9, 9]);
      final File unrelatedFile = File(
        p.join(
          baseDirectory.path,
          VaccinationCardPhotoStorage.rootFolderName,
          'notes.txt',
        ),
      );
      await unrelatedFile.writeAsString('unrelated');

      final VaccinationCardReconciliationReport first = await reconciler
          .reconcile();

      expect(first.completed, isTrue);
      expect(first.temporaryFilesRemoved, 1);
      expect(first.quarantinedFilesRestored, 1);
      expect(first.quarantinedFilesPurged, 1);
      expect(first.orphanFilesRemoved, 1);
      expect(first.orphanChildDirectoriesRemoved, 0);
      expect(first.skippedEntryCount, 1);
      expect(first.missingFiles, hasLength(1));
      expect(first.missingFiles.single.attachmentId, missing.id);
      expect(first.missingFiles.single.childId, missingFileChild.id);
      expect(first.issues, isEmpty);

      expect(await File(restoring.filePath).exists(), isTrue);
      expect(await File('${restoring.filePath}.deleting').exists(), isFalse);
      expect(await purgeFile.exists(), isFalse);
      expect(await tempFile.exists(), isFalse);
      expect(await orphanFile.exists(), isFalse);
      expect(await File(healthy.filePath).exists(), isTrue);
      expect(await childPhotosSentinel.exists(), isTrue);
      expect(await unrelatedFile.exists(), isTrue);
      expect(
        await repository.getAttachment(restoringChild.id, restoring.id),
        isNotNull,
      );
      expect(
        await repository.getAttachment(missingFileChild.id, missing.id),
        isNotNull,
      );
      expect(
        await repository.listEventsForChild(missingFileChild.id),
        hasLength(1),
      );

      final VaccinationCardReconciliationReport second = await reconciler
          .reconcile();

      expect(second.completed, isTrue);
      expect(second.temporaryFilesRemoved, 0);
      expect(second.quarantinedFilesRestored, 0);
      expect(second.quarantinedFilesPurged, 0);
      expect(second.orphanFilesRemoved, 0);
      expect(second.orphanChildDirectoriesRemoved, 0);
      expect(second.missingFiles, hasLength(1));
      expect(second.missingFiles.single.attachmentId, missing.id);
      expect(second.issues, isEmpty);
      expect(await File(restoring.filePath).exists(), isTrue);
      expect(await File(healthy.filePath).exists(), isTrue);
    },
  );

  test(
    'removes orphan child directories only when child and rows are gone',
    () async {
      final ChildProfile aliveChild = await createChild('Ana', 'Quispe');
      final ChildProfile deletedChild = await createChild('Luis', 'Mamani');
      final ChildProfile retainedDirChild = await createChild('Eva', 'Rojas');

      final File aliveFile = await writeStoredFile(
        baseDirectory,
        childId: aliveChild.id,
        name: 'vcard_alive_orphan.png',
      );
      final VaccinationCardAttachment deletedAttachment =
          await addStoredAttachment(
            database,
            baseDirectory,
            childId: deletedChild.id,
            name: 'vcard_crash_left.png',
          );
      await ChildRepository(database).deleteChild(deletedChild.id);

      final VaccinationCardAttachment retainedAttachment =
          await addStoredAttachment(
            database,
            baseDirectory,
            childId: retainedDirChild.id,
            name: 'vcard_retained.png',
          );
      await database.database.execute('PRAGMA foreign_keys = OFF');
      await ChildRepository(database).deleteChild(retainedDirChild.id);
      await database.database.execute('PRAGMA foreign_keys = ON');

      final File ghostFile = await writeStoredFile(
        baseDirectory,
        childId: 9999,
        name: 'vcard_ghost.png',
      );

      final VaccinationCardReconciliationReport report = await reconciler
          .reconcile();

      expect(report.completed, isTrue);
      expect(report.issues, isEmpty);
      expect(report.orphanFilesRemoved, 3);
      expect(report.orphanChildDirectoriesRemoved, 2);

      expect(await aliveFile.exists(), isFalse);
      expect(Directory(p.dirname(aliveFile.path)).existsSync(), isTrue);

      expect(await File(deletedAttachment.filePath).exists(), isFalse);
      expect(
        Directory(p.dirname(deletedAttachment.filePath)).existsSync(),
        isFalse,
      );

      expect(await File(retainedAttachment.filePath).exists(), isTrue);
      expect(
        Directory(p.dirname(retainedAttachment.filePath)).existsSync(),
        isTrue,
      );
      final List<Map<String, Object?>> retainedRows = await database.database
          .query(
            'vaccination_card_attachments',
            where: 'id = ?',
            whereArgs: <Object?>[retainedAttachment.id],
            limit: 1,
          );
      expect(retainedRows, hasLength(1));

      expect(await ghostFile.exists(), isFalse);
      expect(Directory(p.dirname(ghostFile.path)).existsSync(), isFalse);
    },
  );

  test('overlapping reconciliation calls share one in-flight pass', () async {
    final _BlockingInspectStorage blockingStorage = _BlockingInspectStorage(
      baseDirectory: baseDirectory,
    );
    final VaccinationCardAttachmentReconciler blockingReconciler =
        VaccinationCardAttachmentReconciler(
          database: database,
          storage: blockingStorage,
        );

    final Future<VaccinationCardReconciliationReport> first = blockingReconciler
        .reconcile();
    final Future<VaccinationCardReconciliationReport> second =
        blockingReconciler.reconcile();
    expect(identical(first, second), isTrue);
    expect(blockingStorage.inspectCalls, 1);

    blockingStorage.gate.complete();
    final List<VaccinationCardReconciliationReport> reports = await Future.wait(
      <Future<VaccinationCardReconciliationReport>>[first, second],
    );
    expect(reports, hasLength(2));
    expect(reports.first.completed, isTrue);
    expect(blockingStorage.inspectCalls, 1);

    final VaccinationCardReconciliationReport next = await blockingReconciler
        .reconcile();
    expect(next.completed, isTrue);
    expect(blockingStorage.inspectCalls, 2);
  });

  test(
    'storage scan failures return a report without destructive work',
    () async {
      final VaccinationCardAttachmentReconciler failingReconciler =
          VaccinationCardAttachmentReconciler(
            database: database,
            storage: _FailingInspectStorage(baseDirectory: baseDirectory),
          );
      final File deletingFile = await writeStoredFile(
        baseDirectory,
        childId: 1,
        name: 'vcard_keep_on_scan_failure.png.deleting',
      );

      final VaccinationCardReconciliationReport report = await failingReconciler
          .reconcile();

      expect(report.completed, isFalse);
      expect(
        report.issues.single.kind,
        VaccinationCardReconciliationIssueKind.storageScan,
      );
      expect(report.toString(), isNot(contains(baseDirectory.path)));
      expect(await deletingFile.exists(), isTrue);
    },
  );

  test('database read failures do not purge deleting files', () async {
    final File deletingFile = await writeStoredFile(
      baseDirectory,
      childId: 1,
      name: 'vcard_keep_on_db_failure.png.deleting',
    );
    await database.database.execute('DROP TABLE vaccination_card_attachments');

    final VaccinationCardReconciliationReport report = await reconciler
        .reconcile();

    expect(report.completed, isFalse);
    expect(
      report.issues.single.kind,
      VaccinationCardReconciliationIssueKind.databaseRead,
    );
    expect(await deletingFile.exists(), isTrue);
  });
}
