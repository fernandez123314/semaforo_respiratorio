import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/app/app.dart';
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/core/services/preferences_service.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_lost_data_recovery.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_lost_data_recovery_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

class _FailingDeleteTempCleanup extends VaccinationCardPhotoPickerTempCleanup {
  _FailingDeleteTempCleanup({required super.temporaryDirectoryProvider});

  @override
  Future<void> deleteTemporaryFile(String filePath) async {
    throw StateError('simulated temporary cleanup failure');
  }
}

/// Lightweight storage double for widget tests.
///
/// Engine image codecs do not complete inside the widget-test fake-async zone,
/// so this double performs a basic PNG signature check and local copy. Unit
/// tests exercise the real decode/re-encode storage pipeline.
class _RecoveryWidgetStorage extends VaccinationCardPhotoStorage {
  _RecoveryWidgetStorage({required super.baseDirectory});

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
      p.join(directoryPath, 'vcard_recovery_${_counter++}.png'),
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory baseDirectory;
  late Directory pickerTempDirectory;
  late FakeVaccinationCardPhotoPicker picker;
  late VaccinationCardPhotoStorage storage;
  late Guardian guardian;
  late ChildProfile initiatingChild;
  late ChildProfile otherChild;
  late VaccinationCardAttachmentRepository repository;

  setUp(() async {
    database = await openTestDatabase();
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_lost_recovery_widget_',
    );
    pickerTempDirectory = Directory(p.join(baseDirectory.path, 'picker_cache'))
      ..createSync(recursive: true);
    picker = FakeVaccinationCardPhotoPicker();
    storage = _RecoveryWidgetStorage(baseDirectory: baseDirectory);
    guardian = await createFixtureGuardian(database);
    initiatingChild = await createFixtureChild(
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
    await database.close();
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  String initiatingContext({String token = 'widget-launch'}) {
    return PendingPhotoPickerContext(
      childId: initiatingChild.id,
      token: token,
    ).encode();
  }

  Future<TestAppHarness> pumpAndRecover(
    WidgetTester tester, {
    required List<String> lostPaths,
    VaccinationCardPhotoPickerTempCleanup? tempCleanup,
    Object? retrieveError,
  }) async {
    if (retrieveError != null) {
      picker.retrieveLostDataError = retrieveError;
    } else {
      picker.lostDataResponse = VaccinationCardLostDataResponse(
        paths: lostPaths,
        kind: VaccinationCardLostDataKind.image,
      );
    }

    final TestAppHarness harness = await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      database: database,
      initialPreferences: <String, Object>{
        'active_child_id': otherChild.id,
        SharedPreferencesService.pendingPhotoPickerContextKey:
            initiatingContext(),
      },
      overrides: <Override>[
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
        vaccinationCardPhotoPickerProvider.overrideWithValue(picker),
        vaccinationCardPhotoPickerTempCleanupProvider.overrideWithValue(
          tempCleanup ??
              VaccinationCardPhotoPickerTempCleanup(
                temporaryDirectoryProvider: () async => pickerTempDirectory,
              ),
        ),
      ],
    );

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(SemaforoApp)),
    );
    await tester.runAsync(() async {
      final VaccinationCardLostDataRecoveryResult result = await container
          .read(vaccinationCardLostDataRecoveryProvider.notifier)
          .recoverOnStartup();
      expect(result.shouldNotify, isTrue);
    });
    await tester.pumpAndSettle();
    return harness;
  }

  testWidgets(
    'recovered photo attaches to the initiating child and shows Spanish feedback',
    (WidgetTester tester) async {
      late File lost;
      await tester.runAsync(() async {
        lost = await writeSourcePng(pickerTempDirectory, 'lost.png');
      });

      await pumpAndRecover(tester, lostPaths: <String>[lost.path]);

      expect(picker.retrieveLostDataCalls, 1);
      expect(
        find.text(
          'Recuperamos una fotografía pendiente de la cámara o la galería. '
          'Ya está disponible en el perfil correspondiente.',
        ),
        findsOneWidget,
      );
      expect(
        await repository.listAttachments(initiatingChild.id),
        hasLength(1),
      );
      expect(await repository.listAttachments(otherChild.id), isEmpty);
      expect(lost.existsSync(), isFalse);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Aprender'));
      await tester.pumpAndSettle();
      expect(find.text('Escuela para padres'), findsOneWidget);
    },
  );

  testWidgets(
    'startup remains functional and shows feedback when lost-data retrieval fails',
    (WidgetTester tester) async {
      await pumpAndRecover(
        tester,
        lostPaths: const <String>[],
        retrieveError: const VaccinationCardLostDataPickerException(),
      );

      expect(
        find.text(
          'No pudimos recuperar la selección pendiente de la cámara o la '
          'galería. Intenta de nuevo.',
        ),
        findsOneWidget,
      );
      expect(await repository.listAttachments(initiatingChild.id), isEmpty);
      expect(await repository.listAttachments(otherChild.id), isEmpty);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Aprender'));
      await tester.pumpAndSettle();
      expect(find.text('Escuela para padres'), findsOneWidget);
    },
  );

  testWidgets(
    'cleanup failure keeps the primary recovery feedback and adds the cleanup notice',
    (WidgetTester tester) async {
      late File lost;
      await tester.runAsync(() async {
        lost = await writeSourcePng(pickerTempDirectory, 'pending.png');
      });
      final _FailingDeleteTempCleanup failingCleanup =
          _FailingDeleteTempCleanup(
            temporaryDirectoryProvider: () async => pickerTempDirectory,
          );

      await pumpAndRecover(
        tester,
        lostPaths: <String>[lost.path],
        tempCleanup: failingCleanup,
      );

      expect(
        find.text(
          'Recuperamos una fotografía pendiente de la cámara o la galería. '
          'Ya está disponible en el perfil correspondiente. '
          'Algunos archivos temporales de la recuperación quedaron pendientes '
          'de limpieza.',
        ),
        findsOneWidget,
      );
      expect(
        await repository.listAttachments(initiatingChild.id),
        hasLength(1),
      );
      expect(lost.existsSync(), isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
