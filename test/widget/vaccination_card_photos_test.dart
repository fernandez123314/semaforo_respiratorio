import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';
import 'package:semaforo_respiratorio/features/vaccination/presentation/vaccination_card_photos_screen.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

/// Lightweight storage double for widget tests.
///
/// CP7.2 unit tests already exercise the real `dart:ui` decode/re-encode
/// pipeline. Widget tests run in a fake-async zone where engine image codecs do
/// not complete during `pumpAndSettle`, so this double performs the same
/// basic source validation and local copy without invoking the engine codec.
class _GalleryTestStorage extends VaccinationCardPhotoStorage {
  _GalleryTestStorage({required super.baseDirectory});

  int _counter = 0;

  @override
  Future<String> saveFromPath({
    required int childId,
    required String sourcePath,
  }) async {
    final List<int> bytes;
    try {
      bytes = File(sourcePath).readAsBytesSync();
    } on FileSystemException {
      throw const VaccinationCardPhotoUnreadableException();
    }
    if (bytes.isEmpty) {
      throw const VaccinationCardPhotoEmptyException();
    }
    if (bytes.length > VaccinationCardPhotoStorage.maxFileSizeBytes) {
      throw const VaccinationCardPhotoTooLargeException(
        VaccinationCardPhotoStorage.maxFileSizeBytes,
      );
    }
    const List<int> pngSignature = <int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
    ];
    if (bytes.length < pngSignature.length) {
      throw const VaccinationCardPhotoUnsupportedFormatException();
    }
    for (int i = 0; i < pngSignature.length; i++) {
      if (bytes[i] != pngSignature[i]) {
        throw const VaccinationCardPhotoUnsupportedFormatException();
      }
    }

    final String directoryPath = p.join(
      baseDirectory!.path,
      VaccinationCardPhotoStorage.rootFolderName,
      'child_$childId',
    );
    final File target = File(
      p.join(directoryPath, 'vcard_test_${_counter++}.png'),
    );
    target.parent.createSync(recursive: true);
    target.writeAsBytesSync(bytes, flush: true);
    return target.path;
  }

  @override
  Future<bool> exists(String filePath) async => File(filePath).existsSync();

  @override
  Future<void> deleteIfExists(String filePath) async {
    final File file = File(filePath);
    if (file.existsSync()) {
      file.deleteSync();
    }
  }
}

class _LeavingTempCleanup extends VaccinationCardPhotoPickerTempCleanup {
  _LeavingTempCleanup({required super.temporaryDirectoryProvider});

  int deleteAttempts = 0;

  @override
  Future<void> deleteTemporaryFile(String filePath) async {
    deleteAttempts++;
    // Simulate best-effort cleanup that leaves the owned temp file in place.
  }

  @override
  Future<bool> hasRemainingTemporaryFile(String filePath) async {
    return File(filePath).existsSync();
  }
}

class _CleanupFailingGalleryStorage extends _GalleryTestStorage {
  _CleanupFailingGalleryStorage({required super.baseDirectory});

  int deleteAttempts = 0;

  @override
  Future<void> deleteIfExists(String filePath) async {
    deleteAttempts++;
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

class _SaveFailingGalleryStorage extends _GalleryTestStorage {
  _SaveFailingGalleryStorage({required super.baseDirectory});

  @override
  Future<String> saveFromPath({
    required int childId,
    required String sourcePath,
  }) async {
    throw const VaccinationCardPhotoStorageFailureException();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Directory sourceDirectory;
  late Directory pickerTempDirectory;
  late FakeVaccinationCardPhotoPicker picker;
  late VaccinationCardPhotoStorage storage;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late VaccinationCardAttachmentRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_gallery_',
    );
    sourceDirectory = Directory(p.join(baseDirectory.path, 'sources'))
      ..createSync(recursive: true);
    pickerTempDirectory = Directory(p.join(baseDirectory.path, 'picker_cache'))
      ..createSync(recursive: true);
    picker = FakeVaccinationCardPhotoPicker();
    storage = _GalleryTestStorage(baseDirectory: baseDirectory);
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
    repository = VaccinationCardAttachmentRepository(database);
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
  }) async {
    late VaccinationCardAttachment attachment;
    await tester.runAsync(() async {
      attachment = await addStoredAttachment(
        database,
        baseDirectory,
        childId: childId,
        name: name,
        createFile: createFile,
      );
    });
    return attachment;
  }

  Future<File> createSourceFile(
    WidgetTester tester,
    String name, {
    List<int>? bytes,
  }) async {
    late File file;
    await tester.runAsync(() async {
      file = await writeSourcePng(sourceDirectory, name, bytes: bytes);
    });
    return file;
  }

  Future<TestAppHarness> pumpGallery(
    WidgetTester tester, {
    int? activeChildId,
    Size size = const Size(412, 915),
    double textScaleFactor = 1,
    VaccinationCardPhotoStorage? storageOverride,
    VaccinationCardPhotoPickerTempCleanup? tempCleanup,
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
      overrides: [
        vaccinationCardPhotoStorageProvider.overrideWithValue(
          storageOverride ?? storage,
        ),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          tempCleanup ?? VaccinationCardPhotoPickerTempCleanup(enabled: false),
        ),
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

  testWidgets('gallery loads active child photos with count and entry point', (
    WidgetTester tester,
  ) async {
    for (int i = 0; i < 3; i++) {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'vcard_gallery_$i.png',
      );
    }

    await pumpGallery(tester);

    expect(find.text('Fotografías del carné'), findsOneWidget);
    expect(find.text('Ana Quispe'), findsOneWidget);
    expect(find.text('Documentación local'), findsOneWidget);
    expect(
      find.text(
        'Estas fotografías documentan el carné de vacunas. No constituyen una verificación oficial de los registros.',
      ),
      findsOneWidget,
    );
    expect(find.text('3 de 12 fotografías'), findsOneWidget);
    expect(find.text('Puedes agregar 9 más.'), findsOneWidget);
    expect(find.text('Fotografías guardadas'), findsOneWidget);
    expect(find.text('Foto 1'), findsOneWidget);
    expect(find.text('Foto 3'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(
        'Las fotografías se guardan solo en este dispositivo y no se envían a servidores.',
      ),
      300,
    );
    expect(
      find.text(
        'Las fotografías se guardan solo en este dispositivo y no se envían a servidores.',
      ),
      findsOneWidget,
    );

    final List<Map<String, Object?>> rows = await database.database.query(
      'vaccination_card_attachments',
    );
    expect(rows, hasLength(3));
    expect(
      rows.every(
        (Map<String, Object?> row) => row['child_id'] == activeChild.id,
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Ver calendario'), findsOneWidget);
    expect(find.text('Fuentes del esquema'), findsOneWidget);
  });

  testWidgets('empty gallery explains the feature and offers both actions', (
    WidgetTester tester,
  ) async {
    await pumpGallery(tester);

    expect(find.text('Aún no hay fotografías'), findsOneWidget);
    expect(
      find.text(
        'Agrega una foto del carné de vacunas para conservarla en este dispositivo.',
      ),
      findsOneWidget,
    );
    expect(find.text('0 de 12 fotografías'), findsOneWidget);
    expect(find.text('Puedes agregar 12 más.'), findsOneWidget);
    expect(find.text('Tomar fotografía'), findsOneWidget);
    expect(find.text('Elegir de galería'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera action stores a photo and refreshes the gallery', (
    WidgetTester tester,
  ) async {
    final File source = await createSourceFile(tester, 'camera.png');
    picker.cameraPath = source.path;
    await pumpGallery(tester);

    await tester.tap(find.text('Tomar fotografía'));
    await tester.pumpAndSettle();

    expect(picker.cameraCalls, 1);
    expect(find.text('Fotografía agregada.'), findsOneWidget);
    expect(find.text('1 de 12 fotografías'), findsOneWidget);
    expect(find.text('Foto 1'), findsOneWidget);
    expect(find.text('Aún no hay fotografías'), findsNothing);

    final List<Map<String, Object?>> rows = await database.database.query(
      'vaccination_card_attachments',
    );
    expect(rows, hasLength(1));
    expect(rows.single['child_id'], activeChild.id);
    expect(rows.single['file_path'], isNot(source.path));
    expect(File(rows.single['file_path']! as String).existsSync(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery action reports partial multi-image success accurately', (
    WidgetTester tester,
  ) async {
    final File good1 = await createSourceFile(tester, 'good1.png');
    late File bad;
    await tester.runAsync(() async {
      bad = File(p.join(sourceDirectory.path, 'bad.jpg'));
      await bad.writeAsString('not an image');
    });
    final File good2 = await createSourceFile(tester, 'good2.png');
    picker.galleryPaths = <String>[good1.path, bad.path, good2.path];
    await pumpGallery(tester);

    await tester.tap(find.text('Elegir de galería'));
    await tester.pumpAndSettle();

    expect(picker.galleryCalls, 1);
    expect(picker.lastGalleryLimit, 12);
    expect(find.text('Se agregaron 2 de 3 fotografías.'), findsOneWidget);
    expect(find.text('Algunas fotos no se agregaron'), findsOneWidget);
    expect(
      find.text(
        'Las fotos que sí se agregaron ya están disponibles. Revisa las imágenes que no se pudieron procesar e intenta de nuevo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('pendientes de limpieza'), findsNothing);
    expect(find.text('Limpieza pendiente'), findsNothing);
    expect(find.text('2 de 12 fotografías'), findsOneWidget);

    final List<Map<String, Object?>> rows = await database.database.query(
      'vaccination_card_attachments',
    );
    expect(rows, hasLength(2));
    expect(
      rows.map((Map<String, Object?> row) => row['file_path']),
      isNot(contains(bad.path)),
    );
    expect(bad.existsSync(), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera and gallery cancellation do not show false errors', (
    WidgetTester tester,
  ) async {
    picker.cameraPath = null;
    picker.galleryPaths = const <String>[];
    await pumpGallery(tester);

    await tester.tap(find.text('Tomar fotografía'));
    await tester.pumpAndSettle();
    expect(picker.cameraCalls, 1);
    expect(find.text('Aún no hay fotografías'), findsOneWidget);
    expect(find.textContaining('No pudimos'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('Elegir de galería'));
    await tester.pumpAndSettle();
    expect(picker.galleryCalls, 1);
    expect(find.text('Aún no hay fotografías'), findsOneWidget);
    expect(find.textContaining('No pudimos'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('capacity reached disables both add actions', (
    WidgetTester tester,
  ) async {
    for (int i = 0; i < 12; i++) {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'vcard_full_$i.png',
      );
    }
    await pumpGallery(tester);

    expect(find.text('12 de 12 fotografías'), findsOneWidget);
    expect(find.text('Límite alcanzado'), findsWidgets);
    expect(
      find.textContaining('Alcanzaste el límite de 12 fotografías'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('Tomar fotografía'), 300);
    final FilledButton cameraButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Tomar fotografía'),
    );
    final OutlinedButton galleryButton = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Elegir de galería'),
    );
    expect(cameraButton.onPressed, isNull);
    expect(galleryButton.onPressed, isNull);

    await tester.tap(find.text('Tomar fotografía'), warnIfMissed: false);
    await tester.tap(find.text('Elegir de galería'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(picker.cameraCalls, 0);
    expect(picker.galleryCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switching active child does not leak previous-child photos', (
    WidgetTester tester,
  ) async {
    for (int i = 0; i < 2; i++) {
      await addPhoto(tester, childId: activeChild.id, name: 'vcard_ana_$i.png');
    }
    await addPhoto(tester, childId: otherChild.id, name: 'vcard_luis.png');
    await pumpGallery(tester);

    expect(find.text('Ana Quispe'), findsOneWidget);
    expect(find.text('2 de 12 fotografías'), findsOneWidget);
    expect(find.text('Foto 2'), findsOneWidget);

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(VaccinationCardPhotosScreen)),
    );
    await container
        .read(familyControllerProvider.notifier)
        .setActiveChild(otherChild.id);
    await tester.pumpAndSettle();

    expect(find.text('Luis Mamani'), findsOneWidget);
    expect(find.text('1 de 12 fotografías'), findsOneWidget);
    expect(find.text('Foto 2'), findsNothing);
    expect(find.text('2 de 12 fotografías'), findsNothing);
    expect(find.text('Ana Quispe'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing stored file shows an understandable placeholder', (
    WidgetTester tester,
  ) async {
    final VaccinationCardAttachment attachment = await addPhoto(
      tester,
      childId: activeChild.id,
      name: 'vcard_missing.png',
      createFile: false,
    );
    await pumpGallery(tester);

    expect(find.text('No se pudo mostrar'), findsOneWidget);
    expect(find.text('Foto 1'), findsOneWidget);
    expect(find.text('Aún no hay fotografías'), findsNothing);
    expect(
      await repository.getAttachment(activeChild.id, attachment.id),
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker errors show safe Spanish feedback without paths', (
    WidgetTester tester,
  ) async {
    picker.cameraError = const VaccinationCardPhotoPickerException(
      source: VaccinationCardPhotoPickSource.camera,
    );
    await pumpGallery(tester);

    await tester.tap(find.text('Tomar fotografía'));
    await tester.pumpAndSettle();

    expect(
      find.text('No pudimos abrir la cámara o la galería. Intenta de nuevo.'),
      findsWidgets,
    );
    expect(find.text('No pudimos agregar la fotografía'), findsOneWidget);
    expect(find.textContaining(baseDirectory.path), findsNothing);
    expect(
      await database.database.query('vaccination_card_attachments'),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('gallery load failure shows a safe retry state', (
    WidgetTester tester,
  ) async {
    await database.database.execute('DROP TABLE vaccination_card_attachments');
    await pumpGallery(tester);

    expect(find.text('No pudimos cargar las fotografías'), findsOneWidget);
    expect(
      find.text(
        'Intenta de nuevo. Las fotografías guardadas no se modificaron.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Tomar fotografía'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('primary actions and thumbnails expose accessible semantics', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'vcard_semantics.png',
      );
      await pumpGallery(tester);

      expect(find.bySemanticsLabel('Tomar fotografía'), findsOneWidget);
      expect(find.bySemanticsLabel('Elegir de galería'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Fotografía 1 del carné')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('gallery remains usable on a narrow screen with large text', (
    WidgetTester tester,
  ) async {
    for (int i = 0; i < 2; i++) {
      await addPhoto(
        tester,
        childId: activeChild.id,
        name: 'vcard_narrow_$i.png',
      );
    }
    await pumpGallery(tester, size: const Size(320, 720), textScaleFactor: 1.6);

    expect(find.text('Fotografías del carné'), findsOneWidget);
    expect(find.text('2 de 12 fotografías'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Elegir de galería'), 300);
    expect(find.text('Elegir de galería'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'successful import with remaining temp file shows success and pending cleanup',
    (WidgetTester tester) async {
      final Directory sessionDirectory = Directory(
        p.join(pickerTempDirectory.path, 'camera-session'),
      )..createSync(recursive: true);
      late File temporarySource;
      await tester.runAsync(() async {
        temporarySource = await writeSourcePng(sessionDirectory, 'camera.png');
      });
      picker.cameraPath = temporarySource.path;
      final _LeavingTempCleanup cleanup = _LeavingTempCleanup(
        temporaryDirectoryProvider: () async => pickerTempDirectory,
      );
      await pumpGallery(tester, tempCleanup: cleanup);

      await tester.tap(find.text('Tomar fotografía'));
      await tester.pumpAndSettle();

      expect(cleanup.deleteAttempts, 1);
      expect(find.text('Fotografía agregada.'), findsOneWidget);
      expect(find.text('Limpieza pendiente'), findsOneWidget);
      expect(
        find.text(
          'Algunos archivos de la importación quedaron pendientes de limpieza.',
        ),
        findsOneWidget,
      );
      expect(find.text('Algunas fotos no se agregaron'), findsNothing);
      expect(find.text('No pudimos agregar la fotografía'), findsNothing);
      expect(temporarySource.existsSync(), isTrue);
      expect(find.text('1 de 12 fotografías'), findsOneWidget);
      expect(
        await database.database.query('vaccination_card_attachments'),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'partial import with remaining temp files reports accurate counts and pending cleanup',
    (WidgetTester tester) async {
      final Directory sessionDirectory = Directory(
        p.join(pickerTempDirectory.path, 'gallery-session'),
      )..createSync(recursive: true);
      late File good1;
      late File bad;
      late File good2;
      await tester.runAsync(() async {
        good1 = await writeSourcePng(sessionDirectory, 'good1.png');
        bad = File(p.join(sessionDirectory.path, 'bad.jpg'));
        await bad.writeAsString('not an image');
        good2 = await writeSourcePng(sessionDirectory, 'good2.png');
      });
      picker.galleryPaths = <String>[good1.path, bad.path, good2.path];
      final _LeavingTempCleanup cleanup = _LeavingTempCleanup(
        temporaryDirectoryProvider: () async => pickerTempDirectory,
      );
      await pumpGallery(tester, tempCleanup: cleanup);

      await tester.tap(find.text('Elegir de galería'));
      await tester.pumpAndSettle();

      expect(cleanup.deleteAttempts, 3);
      expect(find.text('Se agregaron 2 de 3 fotografías.'), findsOneWidget);
      expect(find.text('Algunas fotos no se agregaron'), findsOneWidget);
      expect(
        find.text(
          'Las fotos que sí se agregaron ya están disponibles. Algunos archivos de la importación quedaron pendientes de limpieza.',
        ),
        findsOneWidget,
      );
      expect(find.text('Limpieza pendiente'), findsNothing);
      expect(good1.existsSync(), isTrue);
      expect(bad.existsSync(), isTrue);
      expect(good2.existsSync(), isTrue);
      expect(
        await database.database.query('vaccination_card_attachments'),
        hasLength(2),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'database failure with successful cleanup has no pending-cleanup feedback',
    (WidgetTester tester) async {
      final File source = await createSourceFile(tester, 'db_fail.png');
      picker.cameraPath = source.path;
      await database.database.execute('''
        CREATE TRIGGER fail_attachment_insert
        BEFORE INSERT ON vaccination_card_attachments
        BEGIN
          SELECT RAISE(ABORT, 'simulated insert failure');
        END;
      ''');
      await pumpGallery(tester);

      await tester.tap(find.text('Tomar fotografía'));
      await tester.pumpAndSettle();

      expect(
        find.text('No pudimos registrar la fotografía. Intenta de nuevo.'),
        findsWidgets,
      );
      expect(find.text('No pudimos agregar la fotografía'), findsOneWidget);
      expect(find.textContaining('limpieza'), findsNothing);
      expect(find.textContaining('pendientes'), findsNothing);
      expect(find.text('Limpieza pendiente'), findsNothing);
      expect(source.existsSync(), isTrue);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'database failure with remaining copied file reports original error and pending cleanup',
    (WidgetTester tester) async {
      final _CleanupFailingGalleryStorage failingStorage =
          _CleanupFailingGalleryStorage(baseDirectory: baseDirectory);
      final File source = await createSourceFile(tester, 'db_cleanup_fail.png');
      picker.cameraPath = source.path;
      await database.database.execute('''
        CREATE TRIGGER fail_attachment_insert
        BEFORE INSERT ON vaccination_card_attachments
        BEGIN
          SELECT RAISE(ABORT, 'simulated insert failure');
        END;
      ''');
      await pumpGallery(tester, storageOverride: failingStorage);

      await tester.tap(find.text('Tomar fotografía'));
      await tester.pumpAndSettle();

      const String expectedMessage =
          'No pudimos registrar la fotografía. Intenta de nuevo. '
          'Algunos archivos de la importación quedaron pendientes de limpieza.';
      expect(find.text(expectedMessage), findsWidgets);
      expect(find.textContaining('No pudimos guardar'), findsNothing);
      expect(find.text('No pudimos agregar la fotografía'), findsOneWidget);
      expect(failingStorage.deleteAttempts, 1);
      expect(source.existsSync(), isTrue);
      final Directory childDirectory = Directory(
        p.join(
          baseDirectory.path,
          VaccinationCardPhotoStorage.rootFolderName,
          'child_${activeChild.id}',
        ),
      );
      expect(childDirectory.listSync(), hasLength(1));
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'storage failure with successful cleanup avoids pending-cleanup wording',
    (WidgetTester tester) async {
      final _SaveFailingGalleryStorage failingStorage =
          _SaveFailingGalleryStorage(baseDirectory: baseDirectory);
      final File source = await createSourceFile(tester, 'storage_fail.png');
      picker.cameraPath = source.path;
      await pumpGallery(tester, storageOverride: failingStorage);

      await tester.tap(find.text('Tomar fotografía'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'No pudimos guardar la fotografía en este dispositivo. Intenta de nuevo.',
        ),
        findsWidgets,
      );
      expect(find.text('No pudimos agregar la fotografía'), findsOneWidget);
      expect(find.textContaining('limpieza'), findsNothing);
      expect(find.textContaining('pendientes'), findsNothing);
      expect(source.existsSync(), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'multiple invalid gallery photos count each input once and use plural error title',
    (WidgetTester tester) async {
      late File bad1;
      late File bad2;
      await tester.runAsync(() async {
        bad1 = File(p.join(sourceDirectory.path, 'bad1.jpg'));
        await bad1.writeAsString('not an image');
        bad2 = File(p.join(sourceDirectory.path, 'bad2.jpg'));
        await bad2.writeAsString('not an image');
      });
      picker.galleryPaths = <String>[bad1.path, bad2.path];
      await pumpGallery(tester);

      await tester.tap(find.text('Elegir de galería'));
      await tester.pumpAndSettle();

      expect(find.text('No pudimos agregar las fotografías'), findsOneWidget);
      expect(
        find.text(
          'Algunas imágenes no son válidas. Usa fotografías en un formato compatible.',
        ),
        findsWidgets,
      );
      expect(find.textContaining('Se agreg'), findsNothing);
      expect(find.textContaining('limpieza'), findsNothing);
      expect(bad1.existsSync(), isTrue);
      expect(bad2.existsSync(), isTrue);
      expect(
        await database.database.query('vaccination_card_attachments'),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'capacity overflow partial import shows total from selected inputs only',
    (WidgetTester tester) async {
      for (int i = 0; i < 11; i++) {
        await addPhoto(
          tester,
          childId: activeChild.id,
          name: 'vcard_capacity_$i.png',
        );
      }
      final File good1 = await createSourceFile(tester, 'capacity1.png');
      final File good2 = await createSourceFile(tester, 'capacity2.png');
      final File good3 = await createSourceFile(tester, 'capacity3.png');
      picker.galleryPaths = <String>[good1.path, good2.path, good3.path];
      await pumpGallery(tester);
      await tester.scrollUntilVisible(find.text('Elegir de galería'), 300);
      await Scrollable.ensureVisible(
        tester.element(find.text('Elegir de galería')),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Elegir de galería'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 1400));
      await tester.pumpAndSettle();

      expect(picker.lastGalleryLimit, 1);
      expect(find.text('Se agregó 1 de 3 fotografías.'), findsOneWidget);
      expect(find.text('Algunas fotos no se agregaron'), findsOneWidget);
      expect(find.textContaining('limpieza'), findsNothing);
      expect(find.text('12 de 12 fotografías'), findsOneWidget);
      expect(
        await database.database.query('vaccination_card_attachments'),
        hasLength(12),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
