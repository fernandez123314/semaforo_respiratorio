import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/app/router.dart';
import 'package:semaforo_respiratorio/core/constants/app_routes.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/widgets/app_button.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_controller.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_attachment_event.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/vaccination_card_photo_preview_screen.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/vaccination_card_photos_screen.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/widgets/vaccination_card_photo_viewer.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

/// Synchronous local storage double for preview widget tests.
///
/// CP7.2 unit tests already exercise real codecs. This double avoids engine
/// image codecs inside fake-async widget tests while preserving the path,
/// quarantine, restore, and purge outcomes the CP7.3 controller depends on.
class _PreviewTestStorage extends VaccinationCardPhotoStorage {
  _PreviewTestStorage({required this.directory})
    : super(baseDirectory: directory);

  final Directory directory;

  int quarantineCalls = 0;
  int restoreCalls = 0;
  int purgeCalls = 0;
  bool failRestore = false;
  bool failPurge = false;
  Completer<void>? quarantineGate;

  String get _rootPath => p.normalize(
    p.join(
      directory.path,
      VaccinationCardPhotoStorage.rootFolderName,
    ),
  );

  @override
  Future<void> validateAttachmentPath({
    required int childId,
    required String filePath,
  }) async {
    final String normalized = p.normalize(p.absolute(filePath));
    if (!p.isWithin(_rootPath, normalized)) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    if (p.basename(p.dirname(normalized)) != 'child_$childId') {
      throw const VaccinationCardPhotoInvalidPathException();
    }
  }

  @override
  Future<bool> quarantineForDeletion({
    required int childId,
    required String filePath,
  }) async {
    quarantineCalls++;
    if (quarantineGate != null) {
      await quarantineGate!.future;
    }
    final File file = File(filePath);
    if (!file.existsSync()) {
      return false;
    }
    final String deletingPath =
        '$filePath${VaccinationCardPhotoStorage.deletingSuffix}';
    if (File(deletingPath).existsSync()) {
      throw const VaccinationCardPhotoStorageFailureException();
    }
    file.renameSync(deletingPath);
    return true;
  }

  @override
  Future<void> restoreQuarantinedFile({
    required int childId,
    required String filePath,
  }) async {
    restoreCalls++;
    if (failRestore) {
      throw const VaccinationCardPhotoStorageFailureException();
    }
    final File deleting = File(
      '$filePath${VaccinationCardPhotoStorage.deletingSuffix}',
    );
    if (deleting.existsSync()) {
      deleting.renameSync(filePath);
    }
  }

  @override
  Future<void> purgeQuarantinedFile({
    required int childId,
    required String filePath,
  }) async {
    purgeCalls++;
    if (failPurge) {
      throw const VaccinationCardPhotoStorageFailureException();
    }
    final File deleting = File(
      '$filePath${VaccinationCardPhotoStorage.deletingSuffix}',
    );
    if (deleting.existsSync()) {
      deleting.deleteSync();
    }
  }
}

/// Repository double that can simulate a transient list failure.
class _FlakyRepository extends VaccinationCardAttachmentRepository {
  _FlakyRepository(super.database);

  bool failList = false;
  int listCalls = 0;

  @override
  Future<List<VaccinationCardAttachment>> listAttachments(int childId) {
    listCalls++;
    if (failList) {
      throw StateError('simulated private database detail');
    }
    return super.listAttachments(childId);
  }
}

/// Fake controller for typed UI-result assertions without filesystem mutation.
class _FakeAttachmentController implements VaccinationCardAttachmentController {
  final List<VaccinationCardAttachmentDeleteStatus> queuedStatuses =
      <VaccinationCardAttachmentDeleteStatus>[];
  int deleteCalls = 0;
  int? lastChildId;
  int? lastAttachmentId;

  @override
  Future<VaccinationCardAttachmentDeleteResult> deleteAttachment({
    required int childId,
    required int attachmentId,
  }) async {
    deleteCalls++;
    lastChildId = childId;
    lastAttachmentId = attachmentId;
    final VaccinationCardAttachmentDeleteStatus status =
        queuedStatuses.isEmpty
        ? VaccinationCardAttachmentDeleteStatus.deleted
        : queuedStatuses.removeAt(0);
    return VaccinationCardAttachmentDeleteResult(
      status: status,
      attachmentId: attachmentId,
      childId: childId,
      cause: Exception('/private/secret-storage-path'),
    );
  }

  @override
  Future<VaccinationCardAttachmentAddResult> addFromCamera() {
    throw UnimplementedError();
  }

  @override
  Future<VaccinationCardAttachmentAddResult> addFromGallery() {
    throw UnimplementedError();
  }

  @override
  Future<VaccinationCardAttachmentAddResult> addRecoveredPathsForChild({
    required int childId,
    required List<String> paths,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<VaccinationCardAttachmentCleanupPending>>
  cleanupTemporaryPickerPaths(Iterable<String> paths) {
    throw UnimplementedError();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late _PreviewTestStorage storage;
  late FakeVaccinationCardPhotoPicker picker;
  late _FlakyRepository repository;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_preview_',
    );
    storage = _PreviewTestStorage(directory: baseDirectory);
    picker = FakeVaccinationCardPhotoPicker();
    await seedVaccinationSchedule(database);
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
    repository = _FlakyRepository(database);
  });

  tearDown(() async {
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  Future<VaccinationCardAttachment> addPhoto(
    WidgetTester tester, {
    required int childId,
    required String name,
    bool createFile = true,
    List<int>? bytes,
  }) async {
    late VaccinationCardAttachment attachment;
    await tester.runAsync(() async {
      final String path = storedFilePath(
        baseDirectory,
        childId: childId,
        name: name,
      );
      if (createFile) {
        final File file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes ?? buildTestPng(), flush: true);
      }
      attachment = await repository.addAttachment(
        VaccinationCardAttachmentDraft(childId: childId, filePath: path),
      );
    });
    return attachment;
  }

  Future<TestAppHarness> pumpToGallery(
    WidgetTester tester, {
    int? activeChildId,
    Size size = const Size(412, 915),
    double textScaleFactor = 1,
    List<Override> extraOverrides = const <Override>[],
  }) async {
    final TestAppHarness harness = await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      size: size,
      textScaleFactor: textScaleFactor,
      database: database,
      initialPreferences: <String, Object>{
        'active_child_id': activeChildId ?? activeChild.id,
      },
      overrides: <Override>[
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
        vaccinationCardAttachmentRepositoryProvider.overrideWithValue(
          repository,
        ),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          VaccinationCardPhotoPickerTempCleanup(enabled: false),
        ),
        ...extraOverrides,
      ],
    );

    await tester.scrollUntilVisible(find.text('Vacunas'), 300);
    await tester.tap(find.text('Vacunas'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Fotos del carné'), 300);
    await tester.tap(find.text('Fotos del carné'));
    await tester.pumpAndSettle();
    return harness;
  }

  Future<void> openFirstPhoto(WidgetTester tester) async {
    final Finder tile = find.text('Foto 1');
    if (tile.evaluate().isEmpty) {
      await tester.scrollUntilVisible(tile, 250);
    } else {
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
    }
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  ProviderContainer previewContainer(WidgetTester tester) {
    return ProviderScope.containerOf(
      tester.element(find.byType(VaccinationCardPhotoPreviewScreen)),
    );
  }

  Future<void> switchActiveChild(WidgetTester tester, int childId) async {
    final ProviderContainer container = previewContainer(tester);
    await container.read(familyControllerProvider.notifier).setActiveChild(
      childId,
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapDeleteAndConfirm(
    WidgetTester tester, {
    bool settle = true,
  }) async {
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    final Finder confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Eliminar fotografía'),
    );
    await tester.tap(confirm);
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> createDeleteFailureTrigger() async {
    await database.database.execute('''
      CREATE TRIGGER fail_attachment_delete
      BEFORE DELETE ON vaccination_card_attachments
      BEGIN
        SELECT RAISE(ABORT, 'simulated delete failure');
      END;
    ''');
  }

  testWidgets(
    'opening a thumbnail displays the active child preview and closing returns to the gallery',
    (WidgetTester tester) async {
      final VaccinationCardAttachment anaPhoto = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'ana_preview.png',
      );
      await addPhoto(
        tester,
        childId: otherChild.id,
        name: 'luis_preview.png',
      );
      await pumpToGallery(tester);

      await openFirstPhoto(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('Fotografía del carné'), findsOneWidget);
      expect(find.textContaining('Ana Quispe'), findsOneWidget);
      expect(find.textContaining('Luis Mamani'), findsNothing);
      expect(find.byType(VaccinationCardPhotoViewer), findsOneWidget);

      final Image image = tester.widget<Image>(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
      );
      expect((image.image as FileImage).file.path, anaPhoto.filePath);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
      expect(find.text('Fotografías del carné'), findsOneWidget);
      expect(find.text('1 de 12 fotografías'), findsOneWidget);
      expect(find.text('Foto 1'), findsOneWidget);
      expect(find.text('Fotografía eliminada.'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'viewer supports zoom controls, limits, double tap, pinch and pan',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'zoom.png',
      );
      final List<int> originalBytes = File(attachment.filePath).readAsBytesSync();
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      IconButton buttonWithIcon(IconData icon) => tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, icon),
      );

      expect(find.text('100 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.zoom_out_rounded).onPressed, isNull);
      expect(buttonWithIcon(Icons.zoom_in_rounded).onPressed, isNotNull);
      expect(buttonWithIcon(Icons.restart_alt_rounded).onPressed, isNull);

      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();
      expect(find.text('150 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.zoom_out_rounded).onPressed, isNotNull);

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byIcon(Icons.zoom_in_rounded));
        await tester.pump();
      }
      expect(find.text('400 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.zoom_in_rounded).onPressed, isNull);

      for (int i = 0; i < 6; i++) {
        await tester.tap(find.byIcon(Icons.zoom_out_rounded));
        await tester.pump();
      }
      expect(find.text('100 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.zoom_out_rounded).onPressed, isNull);

      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();
      expect(find.text('200 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.restart_alt_rounded).onPressed, isNotNull);

      await tester.tap(find.byIcon(Icons.restart_alt_rounded));
      await tester.pump();
      expect(find.text('100 %'), findsOneWidget);
      expect(buttonWithIcon(Icons.restart_alt_rounded).onPressed, isNull);

      await tester.tap(find.byType(InteractiveViewer));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(InteractiveViewer));
      await tester.pumpAndSettle();
      expect(find.text('200 %'), findsOneWidget);

      await tester.tap(find.byType(InteractiveViewer));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byType(InteractiveViewer));
      await tester.pumpAndSettle();
      expect(find.text('100 %'), findsOneWidget);

      final Offset center = tester.getCenter(find.byType(InteractiveViewer));
      final TestGesture first = await tester.startGesture(
        center - const Offset(30, 0),
      );
      final TestGesture second = await tester.startGesture(
        center + const Offset(30, 0),
      );
      await tester.pump();
      await first.moveBy(const Offset(-45, 0));
      await second.moveBy(const Offset(45, 0));
      await tester.pump();
      await first.up();
      await second.up();
      await tester.pumpAndSettle();

      final InteractiveViewer zoomedViewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      expect(
        zoomedViewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1.05),
      );
      expect(find.text('100 %'), findsNothing);

      final double beforePan = zoomedViewer.transformationController!.value
          .getTranslation()
          .x;
      await tester.drag(
        find.byType(InteractiveViewer),
        const Offset(50, 0),
      );
      await tester.pumpAndSettle();
      final double afterPan = tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!
          .value
          .getTranslation()
          .x;
      expect(afterPan, isNot(closeTo(beforePan, 0.01)));

      final double zoomBeforeRebuild = tester
          .widget<InteractiveViewer>(find.byType(InteractiveViewer))
          .transformationController!
          .value
          .getMaxScaleOnAxis();
      tester.view.physicalSize = const Size(480, 860);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<InteractiveViewer>(find.byType(InteractiveViewer))
            .transformationController!
            .value
            .getMaxScaleOnAxis(),
        closeTo(zoomBeforeRebuild, 0.001),
      );

      expect(File(attachment.filePath).readAsBytesSync(), originalBytes);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('opening another attachment resets zoom and shows its own file', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment first = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'first_reset.png',
    );
    final VaccinationCardAttachment second = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'second_reset.png',
    );
    await pumpToGallery(tester);
    await openFirstPhoto(tester);
    await tester.tap(find.byIcon(Icons.zoom_in_rounded));
    await tester.pump();
    expect(find.text('150 %'), findsOneWidget);
    expect(
      ((tester.widget<Image>(
                    find.descendant(
                      of: find.byType(VaccinationCardPhotoViewer),
                      matching: find.byType(Image),
                    ),
                  ).image
                  as FileImage)
              .file
              .path),
      first.filePath,
    );

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    final Finder secondTile = find.text('Foto 2');
    await tester.ensureVisible(secondTile);
    await tester.pumpAndSettle();
    await tester.tap(secondTile);
    await tester.pumpAndSettle();

    expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('150 %'), findsNothing);
    expect(
      ((tester.widget<Image>(
                    find.descendant(
                      of: find.byType(VaccinationCardPhotoViewer),
                      matching: find.byType(Image),
                    ),
                  ).image
                  as FileImage)
              .file
              .path),
      second.filePath,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing file opens the preview placeholder', (
    WidgetTester tester,
  ) async {
    await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'missing_preview.png',
      createFile: false,
    );
    await pumpToGallery(tester);

    expect(find.text('No se pudo mostrar'), findsOneWidget);
    await openFirstPhoto(tester);

    expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
    expect(find.text('No se pudo mostrar'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(VaccinationCardPhotoViewer),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    expect(find.textContaining('Ana Quispe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unreadable file opens the preview unreadable placeholder', (
    WidgetTester tester,
  ) async {
    await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'unreadable_preview.png',
      bytes: const <int>[1, 2, 3, 4, 5, 6, 7, 8, 9],
    );
    await pumpToGallery(tester);
    await openFirstPhoto(tester);

    expect(find.text('No pudimos mostrar esta fotografía.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(VaccinationCardPhotoViewer),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    expect(find.textContaining(baseDirectory.path), findsNothing);
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
    expect(find.byIcon(Icons.zoom_out_rounded), findsNothing);
    expect(find.byIcon(Icons.restart_alt_rounded), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'missing file hides every zoom control and zoom percentage',
    (WidgetTester tester) async {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'missing_no_zoom.png',
        createFile: false,
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      expect(find.text('No se pudo mostrar'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
      expect(find.byIcon(Icons.zoom_out_rounded), findsNothing);
      expect(find.byIcon(Icons.restart_alt_rounded), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(find.byTooltip('Acercar'), findsNothing);
      expect(find.byTooltip('Alejar'), findsNothing);
      expect(find.byTooltip('Restablecer zoom'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'PNG with valid signature but corrupt chunks shows unreadable with no zoom controls',
    (WidgetTester tester) async {
      final List<int> validBytes = buildTestPng();
      final List<int> corruptBytes = List<int>.of(validBytes);
      // Keep the PNG signature and corrupt a chunk payload/CRC after IHDR.
      corruptBytes[corruptBytes.length - 16] ^= 0xFF;
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'corrupt_chunks.png',
        bytes: corruptBytes,
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      expect(find.text('No pudimos mostrar esta fotografía.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'valid preview replaced by corrupt file clears pixels and zoom state',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'becomes_corrupt.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();
      expect(find.text('150 %'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        final File file = File(attachment.filePath);
        if (file.existsSync()) {
          file.deleteSync();
        }
        file.writeAsBytesSync(buildTestPng().sublist(0, 40), flush: true);
      });
      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pumpAndSettle();

      expect(find.text('No pudimos mostrar esta fotografía.'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
      expect(find.byIcon(Icons.zoom_out_rounded), findsNothing);
      expect(find.byIcon(Icons.restart_alt_rounded), findsNothing);
      expect(find.text('150 %'), findsNothing);
      expect(find.text('100 %'), findsNothing);
      expect(find.textContaining('%'), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'delete confirmation states permanence and child name; cancel changes nothing',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'cancel_delete.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();

      final Finder dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(of: dialog, matching: find.text('Eliminar fotografía')),
        findsNWidgets(2),
      );
      expect(
        find.descendant(of: dialog, matching: find.text('Cancelar')),
        findsOneWidget,
      );
      final String body =
          'Se eliminará permanentemente esta fotografía del carné de Ana Quispe '
          'guardada en este dispositivo. Esta acción no se puede deshacer. '
          'No se eliminarán ni modificarán los registros de vacunación.';
      expect(
        find.descendant(of: dialog, matching: find.text(body)),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Cancelar')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNotNull);
      expect(File(attachment.filePath).existsSync(), isTrue);
      expect(storage.quarantineCalls, 0);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'confirmed deletion uses the controller, refreshes the gallery, and retains audit',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'delete_success.png',
      );
      final VaccinationCardAttachment otherAttachment = await addPhoto(
        tester,
        childId: otherChild.id,
        name: 'other_keep.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
      expect(find.text('Fotografía eliminada.'), findsOneWidget);
      expect(find.text('0 de 12 fotografías'), findsOneWidget);
      expect(find.text('Aún no hay fotografías'), findsOneWidget);
      expect(storage.quarantineCalls, 1);
      expect(storage.purgeCalls, 1);
      expect(storage.restoreCalls, 0);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNull);
      expect(File(attachment.filePath).existsSync(), isFalse);
      expect(
        File(
          '${attachment.filePath}${VaccinationCardPhotoStorage.deletingSuffix}',
        ).existsSync(),
        isFalse,
      );

      expect(
        await repository.getAttachment(otherChild.id, otherAttachment.id),
        isNotNull,
      );
      expect(File(otherAttachment.filePath).existsSync(), isTrue);

      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(2));
      expect(events.first.eventType, VaccinationAttachmentEventType.created);
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(events.last.attachmentId, attachment.id);

      final Map<String, dynamic> snapshot = VaccinationAttachmentSnapshotCodec
          .decode(events.last.snapshotJson);
      expect(snapshot['schema'], VaccinationAttachmentSnapshotCodec.schemaVersion);
      final Map<String, dynamic> before =
          snapshot['before'] as Map<String, dynamic>;
      expect(before['id'], attachment.id);
      expect(before['childId'], activeChild.id);
      expect(before['filePath'], attachment.filePath);
      expect(before['sortOrder'], attachment.sortOrder);
      expect(before['createdAt'], attachment.createdAt.toIso8601String());
      expect(before.keys.toSet(), <String>{
        'id',
        'childId',
        'filePath',
        'sortOrder',
        'createdAt',
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'committed deletion with failed purge reports cleanup pending',
    (WidgetTester tester) async {
      storage.failPurge = true;
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'cleanup_pending.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
      expect(
        find.text(
          'Fotografía eliminada. La limpieza del archivo pendiente se completará al iniciar la aplicación.',
        ),
        findsOneWidget,
      );
      expect(find.text('0 de 12 fotografías'), findsOneWidget);
      expect(storage.quarantineCalls, 1);
      expect(storage.purgeCalls, 1);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNull);
      expect(File(attachment.filePath).existsSync(), isFalse);
      expect(
        File(
          '${attachment.filePath}${VaccinationCardPhotoStorage.deletingSuffix}',
        ).existsSync(),
        isTrue,
      );
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'database failure restores the file, stays in preview, preserves zoom, and permits retry',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'db_failure.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();
      expect(find.text('150 %'), findsOneWidget);

      await createDeleteFailureTrigger();
      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('No pudimos eliminar la fotografía'), findsOneWidget);
      expect(
        find.text(
          'No pudimos eliminar la fotografía. El archivo se restauró y puedes intentar de nuevo.',
        ),
        findsOneWidget,
      );
      expect(find.text('150 %'), findsOneWidget);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNotNull);
      expect(File(attachment.filePath).existsSync(), isTrue);
      expect(
        File(
          '${attachment.filePath}${VaccinationCardPhotoStorage.deletingSuffix}',
        ).existsSync(),
        isFalse,
      );
      expect(storage.quarantineCalls, 1);
      expect(storage.restoreCalls, 1);
      final List<VaccinationAttachmentEvent> afterFailure = await repository
          .listEventsForChild(activeChild.id);
      expect(afterFailure, hasLength(1));
      expect(afterFailure.single.eventType, VaccinationAttachmentEventType.created);
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNotNull);

      await database.database.execute('DROP TRIGGER fail_attachment_delete');
      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
      expect(find.text('Fotografía eliminada.'), findsOneWidget);
      expect(storage.quarantineCalls, 2);
      expect(storage.restoreCalls, 1);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNull);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'failed restoration shows recovery pending and disables further deletion',
    (WidgetTester tester) async {
      storage.failRestore = true;
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'recovery_pending.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);
      await createDeleteFailureTrigger();

      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('Recuperación pendiente'), findsOneWidget);
      expect(
        find.text(
          'No pudimos eliminar la fotografía y la recuperación quedó pendiente. La aplicación intentará limpiar el archivo al iniciar.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<AppButton>(find.byType(AppButton)).onPressed, isNull);
      expect(await repository.getAttachment(activeChild.id, attachment.id), isNotNull);
      expect(File(attachment.filePath).existsSync(), isFalse);
      expect(
        File(
          '${attachment.filePath}${VaccinationCardPhotoStorage.deletingSuffix}',
        ).existsSync(),
        isTrue,
      );
      expect(storage.quarantineCalls, 1);
      expect(storage.restoreCalls, 1);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);

      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(storage.quarantineCalls, 1);
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('missing attachment before confirmation reports not found', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment attachment = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'vanished.png',
    );
    await pumpToGallery(tester);
    await openFirstPhoto(tester);

    await tester.runAsync(() async {
      await database.database.delete(
        'vaccination_card_attachments',
        where: 'id = ?',
        whereArgs: <Object?>[attachment.id],
      );
    });

    await tapDeleteAndConfirm(tester);

    expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
    expect(find.text('La fotografía ya no estaba disponible.'), findsOneWidget);
    expect(find.text('Fotografía eliminada.'), findsNothing);
    expect(storage.quarantineCalls, 0);
    expect(find.text('0 de 12 fotografías'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'active child switch while preview is open hides the previous child image',
    (WidgetTester tester) async {
      final VaccinationCardAttachment anaPhoto = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'ana_switch.png',
      );
      await addPhoto(
        tester,
        childId: otherChild.id,
        name: 'luis_switch.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      expect(find.byType(VaccinationCardPhotoViewer), findsOneWidget);
      await switchActiveChild(tester, otherChild.id);

      expect(find.text('Fotografía no disponible'), findsOneWidget);
      expect(
        find.text('La fotografía ya no está disponible para el perfil activo.'),
        findsOneWidget,
      );
      expect(find.byType(VaccinationCardPhotoViewer), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Eliminar fotografía'), findsNothing);
      expect(find.textContaining('Ana Quispe'), findsNothing);

      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();

      expect(find.text('Fotografías del carné'), findsOneWidget);
      expect(find.textContaining('Luis Mamani'), findsOneWidget);
      expect(find.text('1 de 12 fotografías'), findsOneWidget);
      expect(await repository.getAttachment(activeChild.id, anaPhoto.id), isNotNull);
      expect(File(anaPhoto.filePath).existsSync(), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preview never shows or enables deletion for another child attachment',
    (WidgetTester tester) async {
      final VaccinationCardAttachment otherPhoto = await addPhoto(
        tester,
        childId: otherChild.id,
        name: 'luis_only.png',
      );
      await pumpToGallery(tester);

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(VaccinationCardPhotosScreen)),
      );
      container
          .read(appRouterProvider)
          .push(AppRoutes.vaccinationCardPhoto(otherPhoto.id));
      await tester.pumpAndSettle();

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('Fotografía no disponible'), findsOneWidget);
      expect(find.byType(VaccinationCardPhotoViewer), findsNothing);
      expect(find.byType(Image), findsNothing);
      expect(find.text('Eliminar fotografía'), findsNothing);
      expect(find.textContaining('Luis Mamani'), findsNothing);
      expect(File(otherPhoto.filePath).existsSync(), isTrue);
      expect(
        await repository.getAttachment(otherChild.id, otherPhoto.id),
        isNotNull,
      );
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(otherChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);
      expect(storage.quarantineCalls, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'active child switch while confirmation is open aborts before deletion starts',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'abort_confirmation.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);

      await previewContainer(tester)
          .read(familyControllerProvider.notifier)
          .setActiveChild(otherChild.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final Finder confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Eliminar fotografía'),
      );
      expect(confirm, findsOneWidget);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('Fotografía no disponible'), findsOneWidget);
      expect(find.text('Fotografía eliminada.'), findsNothing);
      expect(storage.quarantineCalls, 0);
      expect(
        await repository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );
      expect(File(attachment.filePath).existsSync(), isTrue);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(1));
      expect(events.single.eventType, VaccinationAttachmentEventType.created);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'active child switch during in-flight deletion never retargets or leaks feedback',
    (WidgetTester tester) async {
      final VaccinationCardAttachment anaPhoto = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'ana_inflight.png',
      );
      final VaccinationCardAttachment luisPhoto = await addPhoto(
        tester,
        childId: otherChild.id,
        name: 'luis_inflight.png',
      );
      storage.quarantineGate = Completer<void>();

      await pumpToGallery(tester);
      await openFirstPhoto(tester);
      await tapDeleteAndConfirm(tester, settle: false);

      for (int i = 0; i < 10 && storage.quarantineCalls == 0; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(storage.quarantineCalls, 1);

      await previewContainer(tester)
          .read(familyControllerProvider.notifier)
          .setActiveChild(otherChild.id);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Fotografía no disponible'), findsOneWidget);
      expect(find.byType(VaccinationCardPhotoViewer), findsNothing);

      storage.quarantineGate!.complete();
      await tester.pumpAndSettle();

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('Fotografía no disponible'), findsOneWidget);
      expect(find.text('Fotografía eliminada.'), findsNothing);
      expect(await repository.getAttachment(activeChild.id, anaPhoto.id), isNull);
      expect(File(anaPhoto.filePath).existsSync(), isFalse);
      expect(
        await repository.getAttachment(otherChild.id, luisPhoto.id),
        isNotNull,
      );
      expect(File(luisPhoto.filePath).existsSync(), isTrue);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'repeated delete taps and duplicate confirmations run one deletion',
    (WidgetTester tester) async {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'single_flight.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      await tester.tap(find.byType(AppButton));
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      final Finder confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Eliminar fotografía'),
      );
      await tester.tap(confirm);
      await tester.tap(confirm, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
      expect(find.text('Fotografías del carné'), findsOneWidget);
      expect(find.text('0 de 12 fotografías'), findsOneWidget);
      expect(storage.quarantineCalls, 1);
      expect(storage.purgeCalls, 1);
      final List<VaccinationAttachmentEvent> events = await repository
          .listEventsForChild(activeChild.id);
      expect(events, hasLength(2));
      expect(events.last.eventType, VaccinationAttachmentEventType.deleted);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'deleted or externally missing file never renders cached image pixels',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'stale_cache.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      expect(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      await tester.runAsync(() async {
        if (File(attachment.filePath).existsSync()) {
          File(attachment.filePath).deleteSync();
        }
      });

      await tester.tap(find.byIcon(Icons.zoom_in_rounded));
      await tester.pump();

      expect(find.text('No se pudo mostrar'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VaccinationCardPhotoViewer),
          matching: find.byType(Image),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reopening a deleted attachment shows unavailable, not cached pixels', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment attachment = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'reopen_deleted.png',
    );
    await pumpToGallery(tester);
    await openFirstPhoto(tester);
    await tapDeleteAndConfirm(tester);

    expect(find.byType(VaccinationCardPhotoPreviewScreen), findsNothing);
    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(VaccinationCardPhotosScreen)),
    );
    container.read(appRouterProvider).push(
      AppRoutes.vaccinationCardPhoto(attachment.id),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
    expect(find.text('Fotografía no disponible'), findsOneWidget);
    expect(find.byType(VaccinationCardPhotoViewer), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview provider failure shows a safe retry state', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment attachment = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'provider_error.png',
    );
    await pumpToGallery(tester);
    await openFirstPhoto(tester);
    expect(find.byType(VaccinationCardPhotoViewer), findsOneWidget);

    repository.failList = true;
    final ProviderContainer container = previewContainer(tester);
    container.invalidate(vaccinationCardAttachmentsProvider(activeChild.id));
    await tester.pumpAndSettle();

    expect(find.text('No pudimos cargar la fotografía'), findsOneWidget);
    expect(
      find.text('Intenta de nuevo. La fotografía guardada no se modificó.'),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.textContaining('simulated private database detail'), findsNothing);
    expect(find.textContaining(baseDirectory.path), findsNothing);

    final int callsBefore = repository.listCalls;
    repository.failList = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(repository.listCalls, greaterThan(callsBefore));
    expect(find.byType(VaccinationCardPhotoViewer), findsOneWidget);
    final Image image = tester.widget<Image>(
      find.descendant(
        of: find.byType(VaccinationCardPhotoViewer),
        matching: find.byType(Image),
      ),
    );
    expect((image.image as FileImage).file.path, attachment.filePath);
    expect(tester.takeException(), isNull);
  });

  testWidgets('typed deletion failures show safe messages and release the guard', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment attachment = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'typed_failures.png',
    );
    final _FakeAttachmentController fake = _FakeAttachmentController()
      ..queuedStatuses.addAll(<VaccinationCardAttachmentDeleteStatus>[
        VaccinationCardAttachmentDeleteStatus.ownershipMismatch,
        VaccinationCardAttachmentDeleteStatus.invalidStoragePath,
        VaccinationCardAttachmentDeleteStatus.storageFailure,
        VaccinationCardAttachmentDeleteStatus.unexpectedFailure,
      ]);
    await pumpToGallery(
      tester,
      extraOverrides: <Override>[
        vaccinationCardAttachmentControllerProvider.overrideWithValue(fake),
      ],
    );
    await openFirstPhoto(tester);

    final Map<VaccinationCardAttachmentDeleteStatus, String> expected =
        <VaccinationCardAttachmentDeleteStatus, String>{
          VaccinationCardAttachmentDeleteStatus.ownershipMismatch:
              'No pudimos verificar que esta fotografía pertenezca al perfil activo.',
          VaccinationCardAttachmentDeleteStatus.invalidStoragePath:
              'No pudimos verificar la ubicación de esta fotografía por seguridad.',
          VaccinationCardAttachmentDeleteStatus.storageFailure:
              'No pudimos acceder al archivo de la fotografía. Intenta de nuevo.',
          VaccinationCardAttachmentDeleteStatus.unexpectedFailure:
              'No pudimos eliminar la fotografía. Intenta de nuevo.',
        };

    for (final MapEntry<VaccinationCardAttachmentDeleteStatus, String> entry
        in expected.entries) {
      final int callsBefore = fake.deleteCalls;
      await tapDeleteAndConfirm(tester);

      expect(find.byType(VaccinationCardPhotoPreviewScreen), findsOneWidget);
      expect(find.text('No pudimos eliminar la fotografía'), findsOneWidget);
      expect(find.text(entry.value), findsOneWidget);
      expect(find.textContaining('/private/secret-storage-path'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
      expect(fake.deleteCalls, callsBefore + 1);
      expect(fake.lastChildId, activeChild.id);
      expect(fake.lastAttachmentId, attachment.id);
      expect(
        tester.widget<AppButton>(find.byType(AppButton)).onPressed,
        isNotNull,
      );
    }

    expect(fake.deleteCalls, 4);
    expect(await repository.getAttachment(activeChild.id, attachment.id), isNotNull);
    expect(File(attachment.filePath).existsSync(), isTrue);
    final List<VaccinationAttachmentEvent> events = await repository
        .listEventsForChild(activeChild.id);
    expect(events, hasLength(1));
    expect(events.single.eventType, VaccinationAttachmentEventType.created);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preview controls expose accessible Spanish semantics', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'semantics.png',
      );
      await pumpToGallery(tester);
      await openFirstPhoto(tester);

      expect(find.byTooltip('Cerrar'), findsOneWidget);
      expect(find.byTooltip('Acercar'), findsOneWidget);
      expect(find.byTooltip('Alejar'), findsOneWidget);
      expect(find.byTooltip('Restablecer zoom'), findsOneWidget);
      expect(find.bySemanticsLabel('100 % de zoom'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Fotografía del carné de Ana Quispe')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.text('Eliminar fotografía'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('preview remains usable on a narrow screen with large text', (
    WidgetTester tester,
  ) async {
    await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'narrow.png',
    );
    await pumpToGallery(
      tester,
      size: const Size(320, 720),
      textScaleFactor: 1.6,
    );
    await openFirstPhoto(tester);

    expect(find.text('Fotografía del carné'), findsOneWidget);
    expect(find.byType(VaccinationCardPhotoViewer), findsOneWidget);
    expect(find.text('100 %'), findsOneWidget);
    expect(find.text('Eliminar fotografía'), findsOneWidget);
    expect(find.textContaining('Ana Quispe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
