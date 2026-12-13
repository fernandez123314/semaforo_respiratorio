import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:semaforo_respiratorio/core/services/photo_storage.dart';

void main() {
  late Directory root;
  late Directory sourceDirectory;
  late AppPhotoStorage storage;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('semaforo_photos_');
    sourceDirectory = Directory(File('${root.path}/sources').path)
      ..createSync(recursive: true);
    storage = AppPhotoStorage(baseDirectory: root);
  });

  tearDown(() async {
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test('copies a picked photo into application-private storage', () async {
    final File source = File('${sourceDirectory.path}/photo.jpg');
    await source.writeAsBytes(<int>[1, 2, 3, 4]);

    final String storedPath = await storage.saveFromPath(source.path);

    expect(storedPath, isNot(source.path));
    expect(storedPath, contains('child_photos'));
    expect(storedPath.endsWith('.jpg'), isTrue);
    final File stored = File(storedPath);
    expect(await stored.exists(), isTrue);
    expect(await stored.readAsBytes(), <int>[1, 2, 3, 4]);
  });

  test('defaults to a jpg extension when the source has none', () async {
    final File source = File('${sourceDirectory.path}/photo');
    await source.writeAsBytes(<int>[9]);

    final String storedPath = await storage.saveFromPath(source.path);

    expect(storedPath.endsWith('.jpg'), isTrue);
  });

  test('rejects a temporary path that no longer exists', () async {
    await expectLater(
      storage.saveFromPath('${sourceDirectory.path}/missing.jpg'),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('deletes files safely and tolerates missing files', () async {
    final File source = File('${sourceDirectory.path}/photo.png');
    await source.writeAsBytes(<int>[1]);
    final String storedPath = await storage.saveFromPath(source.path);

    expect(await storage.exists(storedPath), isTrue);
    await storage.deleteIfExists(storedPath);
    expect(await storage.exists(storedPath), isFalse);
    await storage.deleteIfExists(storedPath);
  });
}
