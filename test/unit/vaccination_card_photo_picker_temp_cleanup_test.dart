import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker_temp_cleanup.dart';

void main() {
  late Directory baseDirectory;
  late Directory appTemporaryDirectory;
  late Directory userGalleryDirectory;
  late VaccinationCardPhotoPickerTempCleanup cleanup;

  setUp(() async {
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_picker_cleanup_',
    );
    appTemporaryDirectory = Directory(p.join(baseDirectory.path, 'app_cache'))
      ..createSync(recursive: true);
    userGalleryDirectory = Directory(p.join(baseDirectory.path, 'user_gallery'))
      ..createSync(recursive: true);
    cleanup = VaccinationCardPhotoPickerTempCleanup(
      temporaryDirectoryProvider: () async => appTemporaryDirectory,
    );
  });

  tearDown(() async {
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test('deletes owned temporary file and its empty picker subfolder', () async {
    final Directory pickerSubfolder = Directory(
      p.join(appTemporaryDirectory.path, 'picker-uuid'),
    )..createSync(recursive: true);
    final File temporaryFile = File(p.join(pickerSubfolder.path, 'photo.jpg'));
    await temporaryFile.writeAsBytes(<int>[1, 2, 3], flush: true);
    final File siblingFile = File(
      p.join(appTemporaryDirectory.path, 'other_cache_entry.bin'),
    );
    await siblingFile.writeAsBytes(<int>[4, 5], flush: true);

    await cleanup.deleteTemporaryFile(temporaryFile.path);

    expect(await temporaryFile.exists(), isFalse);
    expect(await pickerSubfolder.exists(), isFalse);
    expect(await appTemporaryDirectory.exists(), isTrue);
    expect(await siblingFile.exists(), isTrue);
  });

  test(
    'keeps non-empty picker subfolder and sibling files untouched',
    () async {
      final Directory pickerSubfolder = Directory(
        p.join(appTemporaryDirectory.path, 'shared-session'),
      )..createSync(recursive: true);
      final File firstFile = File(p.join(pickerSubfolder.path, 'first.jpg'));
      final File secondFile = File(p.join(pickerSubfolder.path, 'second.jpg'));
      await firstFile.writeAsBytes(<int>[1], flush: true);
      await secondFile.writeAsBytes(<int>[2], flush: true);

      await cleanup.deleteTemporaryFile(firstFile.path);

      expect(await firstFile.exists(), isFalse);
      expect(await secondFile.exists(), isTrue);
      expect(await pickerSubfolder.exists(), isTrue);
    },
  );

  test(
    'never deletes user originals outside the app temporary directory',
    () async {
      final File userOriginal = File(
        p.join(userGalleryDirectory.path, 'original.jpg'),
      );
      await userOriginal.writeAsBytes(<int>[7, 8, 9], flush: true);
      final String traversalPath = p.join(
        appTemporaryDirectory.path,
        '..',
        'user_gallery',
        'original.jpg',
      );

      await cleanup.deleteTemporaryFile(userOriginal.path);
      await cleanup.deleteTemporaryFile(traversalPath);
      await cleanup.deleteTemporaryFile(appTemporaryDirectory.path);

      expect(await userOriginal.exists(), isTrue);
      expect(await userOriginal.readAsBytes(), <int>[7, 8, 9]);
      expect(await appTemporaryDirectory.exists(), isTrue);
    },
  );

  test('ignores directories, missing files, and disabled cleanup', () async {
    final Directory nestedDirectory = Directory(
      p.join(appTemporaryDirectory.path, 'directory-entry'),
    )..createSync(recursive: true);
    final File nestedFile = File(p.join(nestedDirectory.path, 'inside.jpg'));
    await nestedFile.writeAsBytes(<int>[1], flush: true);
    final File directFile = File(
      p.join(appTemporaryDirectory.path, 'direct.jpg'),
    );
    await directFile.writeAsBytes(<int>[2], flush: true);

    await cleanup.deleteTemporaryFile(nestedDirectory.path);
    await cleanup.deleteTemporaryFile(
      p.join(appTemporaryDirectory.path, 'missing.jpg'),
    );
    final VaccinationCardPhotoPickerTempCleanup disabledCleanup =
        VaccinationCardPhotoPickerTempCleanup(
          temporaryDirectoryProvider: () async => appTemporaryDirectory,
          enabled: false,
        );
    await disabledCleanup.deleteTemporaryFile(directFile.path);

    expect(await nestedDirectory.exists(), isTrue);
    expect(await nestedFile.exists(), isTrue);
    expect(await directFile.exists(), isTrue);
  });

  test('swallows temporary-directory provider failures', () async {
    final VaccinationCardPhotoPickerTempCleanup failingCleanup =
        VaccinationCardPhotoPickerTempCleanup(
          temporaryDirectoryProvider: () async {
            throw const FileSystemException('temporary directory unavailable');
          },
        );
    final File directFile = File(
      p.join(appTemporaryDirectory.path, 'direct.jpg'),
    );
    await directFile.writeAsBytes(<int>[2], flush: true);

    await expectLater(
      failingCleanup.deleteTemporaryFile(directFile.path),
      completes,
    );
    expect(await directFile.exists(), isTrue);
  });

  test(
    'reports only actual remaining owned temporary files as pending',
    () async {
      final Directory pickerSubfolder = Directory(
        p.join(appTemporaryDirectory.path, 'inspect-session'),
      )..createSync(recursive: true);
      final File ownedTemporary = File(
        p.join(pickerSubfolder.path, 'photo.jpg'),
      );
      await ownedTemporary.writeAsBytes(<int>[1, 2, 3], flush: true);
      final File userOriginal = File(
        p.join(userGalleryDirectory.path, 'original.jpg'),
      );
      await userOriginal.writeAsBytes(<int>[7, 8, 9], flush: true);
      final Directory nestedDirectory = Directory(
        p.join(appTemporaryDirectory.path, 'not-a-file'),
      )..createSync(recursive: true);

      expect(
        await cleanup.hasRemainingTemporaryFile(ownedTemporary.path),
        isTrue,
      );
      expect(
        await cleanup.hasRemainingTemporaryFile(userOriginal.path),
        isFalse,
      );
      expect(
        await cleanup.hasRemainingTemporaryFile(
          p.join(appTemporaryDirectory.path, 'missing.jpg'),
        ),
        isFalse,
      );
      expect(
        await cleanup.hasRemainingTemporaryFile(nestedDirectory.path),
        isFalse,
      );
      expect(
        await cleanup.hasRemainingTemporaryFile(appTemporaryDirectory.path),
        isFalse,
      );
      expect(
        await cleanup.hasRemainingTemporaryFile(
          p.join(
            appTemporaryDirectory.path,
            '..',
            'user_gallery',
            'original.jpg',
          ),
        ),
        isFalse,
      );

      await cleanup.deleteTemporaryFile(ownedTemporary.path);

      expect(
        await cleanup.hasRemainingTemporaryFile(ownedTemporary.path),
        isFalse,
      );
      expect(await userOriginal.exists(), isTrue);
    },
  );

  test('disabled cleanup never reports pending temporary files', () async {
    final File ownedTemporary = File(
      p.join(appTemporaryDirectory.path, 'owned.jpg'),
    );
    await ownedTemporary.writeAsBytes(<int>[1, 2, 3], flush: true);
    final VaccinationCardPhotoPickerTempCleanup disabledCleanup =
        VaccinationCardPhotoPickerTempCleanup(
          temporaryDirectoryProvider: () async => appTemporaryDirectory,
          enabled: false,
        );

    expect(
      await disabledCleanup.hasRemainingTemporaryFile(ownedTemporary.path),
      isFalse,
    );
  });

  test(
    'temporary-directory inspection failure is reported conservatively',
    () async {
      final VaccinationCardPhotoPickerTempCleanup failingCleanup =
          VaccinationCardPhotoPickerTempCleanup(
            temporaryDirectoryProvider: () async {
              throw const FileSystemException(
                'temporary directory unavailable',
              );
            },
          );
      final File ownedTemporary = File(
        p.join(appTemporaryDirectory.path, 'uninspectable.jpg'),
      );
      await ownedTemporary.writeAsBytes(<int>[1, 2, 3], flush: true);

      expect(
        await failingCleanup.hasRemainingTemporaryFile(ownedTemporary.path),
        isTrue,
      );
      expect(await ownedTemporary.exists(), isTrue);
    },
  );
}
