import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/family/application/family_controller.dart';
import 'package:semaforo_respiratorio/features/family/data/child_repository.dart';
import 'package:semaforo_respiratorio/features/family/data/models/child_profile.dart';
import 'package:semaforo_respiratorio/features/family/data/models/guardian.dart';
import 'package:semaforo_respiratorio/features/vaccination/application/vaccination_card_attachment_providers.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';

import '../helpers/pump_app.dart';
import '../helpers/vaccination_card_attachment_test_support.dart';
import '../helpers/vaccination_fixtures.dart';

class _WidgetCleanupStorage extends VaccinationCardPhotoStorage {
  _WidgetCleanupStorage({required super.baseDirectory});

  int failuresRemaining = 0;
  int deleteAttempts = 0;

  @override
  Future<void> deleteChildDirectory(int childId) async {
    deleteAttempts++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw const VaccinationCardPhotoStorageFailureException();
    }
    final Directory childDirectory = Directory(
      p.join(
        baseDirectory!.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_$childId',
      ),
    );
    if (childDirectory.existsSync()) {
      childDirectory.deleteSync(recursive: true);
    }
  }
}

const String _pendingSnackBarText =
    'El perfil se eliminó, pero algunas fotos del carné de vacunas no se '
    'pudieron quitar. Puedes reintentar la limpieza desde Familia.';
const String _pendingCardBody =
    'El perfil se eliminó correctamente, pero algunas fotos locales del '
    'carné de vacunas aún no se pudieron quitar del dispositivo.';
const String _retryErrorText =
    'No pudimos eliminar las fotos pendientes del carné de vacunas. '
    'Inténtalo de nuevo.';
const String _retrySuccessText =
    'Las fotos pendientes del carné de vacunas se eliminaron.';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late Directory vaccinationBase;
  late _WidgetCleanupStorage storage;
  late Guardian guardian;
  late ChildProfile activeChild;
  late ChildProfile otherChild;
  late VaccinationCardAttachmentRepository attachmentRepository;

  setUp(() async {
    database = await openTestDatabase();
    vaccinationBase = await Directory.systemTemp.createTemp(
      'semaforo_child_delete_widget_',
    );
    storage = _WidgetCleanupStorage(baseDirectory: vaccinationBase);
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
    attachmentRepository = VaccinationCardAttachmentRepository(database);
  });

  tearDown(() async {
    if (await vaccinationBase.exists()) {
      await vaccinationBase.delete(recursive: true);
    }
  });

  Future<VaccinationCardAttachment> addAttachment(
    WidgetTester tester, {
    required int childId,
    required String name,
  }) async {
    late VaccinationCardAttachment attachment;
    await tester.runAsync(() async {
      attachment = await addStoredAttachment(
        database,
        vaccinationBase,
        childId: childId,
        name: name,
      );
    });
    return attachment;
  }

  Future<TestAppHarness> pumpFamilyTab(WidgetTester tester) async {
    final TestAppHarness harness = await pumpSemaforoApp(
      tester,
      onboardingCompleted: true,
      database: database,
      initialPreferences: <String, Object>{'active_child_id': activeChild.id},
      overrides: [
        vaccinationCardPhotoStorageProvider.overrideWithValue(storage),
      ],
    );
    await tester.tap(find.text('Familia'));
    await tester.pumpAndSettle();
    return harness;
  }

  Future<void> openChildDetail(WidgetTester tester, String fullName) async {
    await tester.tap(find.text(fullName));
    await tester.pumpAndSettle();
    expect(find.text('Datos de nacimiento'), findsOneWidget);
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    } else {
      await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    }
    await tester.pumpAndSettle();
  }

  Future<void> confirmDetailDeletion(WidgetTester tester) async {
    await reveal(tester, find.text('Eliminar perfil'));
    await tester.tap(find.text('Eliminar perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar perfil'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'detail deletion navigates away, shows pending feedback, and retries cleanup',
    (WidgetTester tester) async {
      storage.failuresRemaining = 2;
      final VaccinationCardAttachment activeAttachment = await addAttachment(
        tester,
        childId: activeChild.id,
        name: 'vcard_pending_widget.png',
      );
      final VaccinationCardAttachment otherAttachment = await addAttachment(
        tester,
        childId: otherChild.id,
        name: 'vcard_other_widget.png',
      );

      final TestAppHarness harness = await pumpFamilyTab(tester);
      await openChildDetail(tester, 'Ana Quispe');
      await confirmDetailDeletion(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Datos de nacimiento'), findsNothing);
      expect(find.text('Tu familia'), findsOneWidget);
      expect(find.text('Ana Quispe'), findsNothing);
      expect(find.text('Luis Mamani'), findsOneWidget);
      expect(find.text(_pendingSnackBarText), findsOneWidget);
      expect(find.text('Limpieza de fotos pendiente'), findsOneWidget);
      expect(find.text(_pendingCardBody), findsOneWidget);
      expect(find.text('Reintentar limpieza'), findsOneWidget);
      expect(harness.preferences.getInt('active_child_id'), otherChild.id);

      final Directory activeDirectory = Directory(
        p.dirname(activeAttachment.filePath),
      );
      expect(activeDirectory.existsSync(), isTrue);
      expect(File(activeAttachment.filePath).existsSync(), isTrue);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(File(otherAttachment.filePath).existsSync(), isTrue);
      expect(storage.deleteAttempts, 1);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reintentar limpieza'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text(_retryErrorText), findsOneWidget);
      expect(find.text('Limpieza de fotos pendiente'), findsOneWidget);
      expect(find.text('Reintentar limpieza'), findsOneWidget);
      expect(activeDirectory.existsSync(), isTrue);
      expect(storage.deleteAttempts, 2);
      expect(
        await database.database.query(
          'vaccination_card_attachments',
          where: 'child_id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        isEmpty,
      );

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reintentar limpieza'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Limpieza de fotos pendiente'), findsNothing);
      expect(find.text('Reintentar limpieza'), findsNothing);
      expect(find.text(_retrySuccessText), findsOneWidget);
      expect(activeDirectory.existsSync(), isFalse);
      expect(storage.deleteAttempts, 3);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(
        await database.database.query(
          'vaccination_card_attachments',
          where: 'child_id = ?',
          whereArgs: <Object?>[activeChild.id],
        ),
        isEmpty,
      );
      expect(
        await ChildRepository(database).getChild(otherChild.id),
        isNotNull,
      );
      expect(File(otherAttachment.filePath).existsSync(), isTrue);
      expect(
        await attachmentRepository.getAttachment(
          otherChild.id,
          otherAttachment.id,
        ),
        isNotNull,
      );
    },
  );

  testWidgets(
    'detail deletion with cleanup success navigates away and reports success',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addAttachment(
        tester,
        childId: activeChild.id,
        name: 'vcard_success_widget.png',
      );

      await pumpFamilyTab(tester);
      await openChildDetail(tester, 'Ana Quispe');
      await confirmDetailDeletion(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Datos de nacimiento'), findsNothing);
      expect(find.text('Tu familia'), findsOneWidget);
      expect(find.text('Ana Quispe'), findsNothing);
      expect(find.text('Luis Mamani'), findsOneWidget);
      expect(find.text('El perfil se eliminó.'), findsOneWidget);
      expect(find.text('Limpieza de fotos pendiente'), findsNothing);
      expect(find.text('Reintentar limpieza'), findsNothing);
      expect(Directory(p.dirname(attachment.filePath)).existsSync(), isFalse);
      expect(storage.deleteAttempts, 1);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
    },
  );

  testWidgets(
    'stale detail route leaves promptly when child is deleted elsewhere',
    (WidgetTester tester) async {
      await pumpFamilyTab(tester);
      await openChildDetail(tester, 'Ana Quispe');

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.text('Datos de nacimiento')),
      );
      await container
          .read(familyControllerProvider.notifier)
          .deleteChild(activeChild.id);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Datos de nacimiento'), findsNothing);
      expect(find.text('Ana Quispe'), findsNothing);
      expect(find.text('Tu familia'), findsOneWidget);
      expect(find.text('Luis Mamani'), findsOneWidget);
      expect(await ChildRepository(database).getChild(activeChild.id), isNull);
      expect(
        await ChildRepository(database).getChild(otherChild.id),
        isNotNull,
      );
    },
  );

  testWidgets(
    'failed database deletion stays on detail and keeps child files intact',
    (WidgetTester tester) async {
      final VaccinationCardAttachment attachment = await addAttachment(
        tester,
        childId: activeChild.id,
        name: 'vcard_db_failure_widget.png',
      );
      await tester.runAsync(() async {
        await database.database.execute('''
          CREATE TRIGGER fail_widget_child_delete
          BEFORE DELETE ON children
          BEGIN
            SELECT RAISE(ABORT, 'simulated widget child delete failure');
          END;
        ''');
      });

      await pumpFamilyTab(tester);
      await openChildDetail(tester, 'Ana Quispe');
      await confirmDetailDeletion(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Perfil'), findsOneWidget);
      expect(find.text('Eliminar perfil'), findsOneWidget);
      expect(
        find.text(
          'Intenta de nuevo. Los datos guardados en este dispositivo no se '
          'modificaron.',
        ),
        findsOneWidget,
      );
      expect(find.text('Limpieza de fotos pendiente'), findsNothing);
      expect(storage.deleteAttempts, 0);
      expect(
        await ChildRepository(database).getChild(activeChild.id),
        isNotNull,
      );
      expect(File(attachment.filePath).existsSync(), isTrue);
      expect(
        await attachmentRepository.getAttachment(activeChild.id, attachment.id),
        isNotNull,
      );
    },
  );
}
