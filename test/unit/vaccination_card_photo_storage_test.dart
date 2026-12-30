import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';

const String _jpeg2x1Base64 =
    '/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAMCAgMCAgMDAwMEAwMEBQgFBQQEBQoHBwYIDAoMDAsKCwsNDhIQDQ4RDgsLEBYQERMUFRUVDA8XGBYUGBIUFRT/2wBDAQMEBAUEBQkFBQkUDQsNFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBT/wAARCAABAAIDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwD4H8Q/8h/Uv+vmX/0M0UUV/ptkP/Ipwn/XuH/pKPAzr/kZ4r/r5P8A9KZ//9k=';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory baseDirectory;
  late Directory sourceDirectory;
  late VaccinationCardPhotoStorage storage;

  setUp(() async {
    baseDirectory = await Directory.systemTemp.createTemp(
      'semaforo_vcard_storage_',
    );
    sourceDirectory = Directory(p.join(baseDirectory.path, 'sources'))
      ..createSync(recursive: true);
    storage = VaccinationCardPhotoStorage(baseDirectory: baseDirectory);
  });

  tearDown(() async {
    if (await baseDirectory.exists()) {
      await baseDirectory.delete(recursive: true);
    }
  });

  test('stores under dedicated child folder outside child_photos', () async {
    final Directory childPhotos = Directory(
      p.join(baseDirectory.path, 'child_photos'),
    )..createSync(recursive: true);
    final File sentinel = File(p.join(childPhotos.path, 'keep.jpg'));
    await sentinel.writeAsBytes(<int>[9, 9, 9]);
    final File source = await _writeFile(
      sourceDirectory,
      'profile-photo.png',
      _buildPng(width: 2, height: 2),
    );

    final String storedPath = await storage.saveFromPath(
      childId: 7,
      sourcePath: source.path,
    );

    final String expectedRoot = p.join(
      baseDirectory.path,
      VaccinationCardPhotoStorage.rootFolderName,
    );
    expect(p.isWithin(expectedRoot, storedPath), isTrue);
    expect(p.basename(p.dirname(storedPath)), 'child_7');
    expect(p.basename(storedPath), endsWith('.png'));
    expect(storedPath, isNot(contains('child_photos')));
    expect(p.basename(storedPath), isNot(contains('profile-photo')));
    expect(
      RegExp(r'^vcard_\d+_[0-9a-f]{32}\.png$').hasMatch(p.basename(storedPath)),
      isTrue,
    );
    expect(await storage.exists(storedPath), isTrue);
    expect(await sentinel.readAsBytes(), <int>[9, 9, 9]);
    expect(childPhotos.listSync().map((e) => p.basename(e.path)), <String>[
      'keep.jpg',
    ]);
    final String childDirectoryPath = p.dirname(storedPath);
    expect(
      Directory(childDirectoryPath)
          .listSync()
          .map((e) => p.basename(e.path))
          .toList(),
      <String>[p.basename(storedPath)],
    );
  });

  test(
    'generates collision-resistant unique names for repeated saves',
    () async {
      final File source = await _writeFile(
        sourceDirectory,
        'card.png',
        _buildPng(width: 1, height: 1),
      );

      final String first = await storage.saveFromPath(
        childId: 1,
        sourcePath: source.path,
      );
      final String second = await storage.saveFromPath(
        childId: 1,
        sourcePath: source.path,
      );

      expect(first, isNot(second));
      expect(p.basename(first), isNot(p.basename(second)));
      expect(await storage.exists(first), isTrue);
      expect(await storage.exists(second), isTrue);
      expect(
        RegExp(r'^vcard_\d+_[0-9a-f]{32}\.png$').hasMatch(p.basename(first)),
        isTrue,
      );
      expect(
        RegExp(r'^vcard_\d+_[0-9a-f]{32}\.png$').hasMatch(p.basename(second)),
        isTrue,
      );
    },
  );

  test('keeps children isolated in their own folders', () async {
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );

    final String child1 = await storage.saveFromPath(
      childId: 1,
      sourcePath: source.path,
    );
    final String child2 = await storage.saveFromPath(
      childId: 2,
      sourcePath: source.path,
    );

    expect(p.basename(p.dirname(child1)), 'child_1');
    expect(p.basename(p.dirname(child2)), 'child_2');
    await storage.deleteIfExists(child1);
    expect(await storage.exists(child1), isFalse);
    expect(await storage.exists(child2), isTrue);
  });

  test('strips PNG metadata and preserves pixels and legibility', () async {
    final List<List<int>> pixels = <List<int>>[
      <int>[255, 0, 0],
      <int>[0, 255, 0],
      <int>[0, 0, 255],
      <int>[255, 255, 255],
    ];
    final Uint8List pngWithMetadata = _buildPng(
      width: 2,
      height: 2,
      pixels: pixels,
      metadata: <_PngMetadata>[
        _PngMetadata('tEXt', _asciiBytes('Comment\u0000GPSLatitude=secret')),
        _PngMetadata('tIME', <int>[0x07, 0xEA, 0x0C, 0x12, 0x0A, 0x0B, 0x0C]),
      ],
    );
    expect(_containsBytes(pngWithMetadata, _asciiBytes('GPSLatitude')), isTrue);
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      pngWithMetadata,
    );

    final String storedPath = await storage.saveFromPath(
      childId: 3,
      sourcePath: source.path,
    );
    final Uint8List storedBytes = await File(storedPath).readAsBytes();

    expect(_containsBytes(storedBytes, _asciiBytes('GPSLatitude')), isFalse);
    expect(_containsBytes(storedBytes, _asciiBytes('tEXt')), isFalse);
    expect(_containsBytes(storedBytes, _asciiBytes('tIME')), isFalse);
    expect(_containsBytes(storedBytes, _asciiBytes('eXIf')), isFalse);

    final ui.Codec codec = await ui.instantiateImageCodec(storedBytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    final ui.Image image = frame.image;
    expect(image.width, 2);
    expect(image.height, 2);
    final ByteData rgba = (await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    ))!;
    final Uint8List bytes = rgba.buffer.asUint8List(
      rgba.offsetInBytes,
      rgba.lengthInBytes,
    );
    expect(bytes.sublist(0, 4), <int>[255, 0, 0, 255]);
    expect(bytes.sublist(4, 8), <int>[0, 255, 0, 255]);
    expect(bytes.sublist(8, 12), <int>[0, 0, 255, 255]);
    expect(bytes.sublist(12, 16), <int>[255, 255, 255, 255]);
    image.dispose();
    codec.dispose();
  });

  test('strips JPEG EXIF/GPS and applies orientation on re-encode', () async {
    final Uint8List jpegWithExif = _addExifSegment(
      base64Decode(_jpeg2x1Base64),
      orientation: 6,
    );
    expect(_containsBytes(jpegWithExif, _asciiBytes('Exif')), isTrue);
    expect(_containsBytes(jpegWithExif, _asciiBytes('GPSLatitude')), isTrue);
    final File source = await _writeFile(
      sourceDirectory,
      'camera.jpg',
      jpegWithExif,
    );

    final String storedPath = await storage.saveFromPath(
      childId: 4,
      sourcePath: source.path,
    );
    final Uint8List storedBytes = await File(storedPath).readAsBytes();

    expect(_hasPngSignature(storedBytes), isTrue);
    expect(_containsBytes(storedBytes, _asciiBytes('Exif')), isFalse);
    expect(_containsBytes(storedBytes, _asciiBytes('GPS')), isFalse);
    expect(_containsBytes(storedBytes, _asciiBytes('eXIf')), isFalse);

    final ui.Codec codec = await ui.instantiateImageCodec(storedBytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    expect(frame.image.width, 1);
    expect(frame.image.height, 2);
    frame.image.dispose();
    codec.dispose();
  });

  test('validates actual content rather than source extension', () async {
    final File disguised = await _writeFile(
      sourceDirectory,
      'picked.jpg',
      _buildPng(width: 1, height: 1),
    );

    final String storedPath = await storage.saveFromPath(
      childId: 5,
      sourcePath: disguised.path,
    );

    expect(storedPath, endsWith('.png'));
    expect(_hasPngSignature(await File(storedPath).readAsBytes()), isTrue);
  });

  test('rejects unsupported, corrupted, and invalid images', () async {
    final File textFile = await _writeFile(
      sourceDirectory,
      'fake.jpg',
      Uint8List.fromList(utf8.encode('not an image at all')),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: textFile.path),
      throwsA(isA<VaccinationCardPhotoUnsupportedFormatException>()),
    );

    final Uint8List validPng = _buildPng(width: 1, height: 1);
    final File truncatedPng = await _writeFile(
      sourceDirectory,
      'truncated.png',
      Uint8List.fromList(validPng.sublist(0, 20)),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: truncatedPng.path),
      throwsA(isA<VaccinationCardPhotoCorruptedException>()),
    );

    final Uint8List badCrcPng = Uint8List.fromList(validPng);
    badCrcPng[badCrcPng.length - 1] ^= 0xFF;
    final File corruptedCrc = await _writeFile(
      sourceDirectory,
      'bad-crc.png',
      badCrcPng,
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: corruptedCrc.path),
      throwsA(isA<VaccinationCardPhotoCorruptedException>()),
    );

    final File badDeflate = await _writeFile(
      sourceDirectory,
      'bad-deflate.png',
      _buildPng(width: 1, height: 1, corruptIdat: true),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: badDeflate.path),
      throwsA(isA<VaccinationCardPhotoCorruptedException>()),
    );

    final File truncatedJpeg = await _writeFile(
      sourceDirectory,
      'truncated.jpg',
      Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00]),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: truncatedJpeg.path),
      throwsA(isA<VaccinationCardPhotoCorruptedException>()),
    );

    final File hugeDimensions = await _writeFile(
      sourceDirectory,
      'huge.png',
      _buildPng(width: 9000, height: 1),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: hugeDimensions.path),
      throwsA(isA<VaccinationCardPhotoInvalidDimensionsException>()),
    );
  });

  test('rejects empty, missing, and oversized sources', () async {
    final File empty = await _writeFile(
      sourceDirectory,
      'empty.png',
      Uint8List(0),
    );
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: empty.path),
      throwsA(isA<VaccinationCardPhotoEmptyException>()),
    );

    await expectLater(
      storage.saveFromPath(
        childId: 1,
        sourcePath: p.join(sourceDirectory.path, 'missing.png'),
      ),
      throwsA(isA<VaccinationCardPhotoUnreadableException>()),
    );

    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: sourceDirectory.path),
      throwsA(isA<VaccinationCardPhotoUnreadableException>()),
    );

    final File oversized = File(p.join(sourceDirectory.path, 'oversized.png'));
    final RandomAccessFile raf = await oversized.open(mode: FileMode.write);
    await raf.truncate(VaccinationCardPhotoStorage.maxFileSizeBytes + 1);
    await raf.close();
    await expectLater(
      storage.saveFromPath(childId: 1, sourcePath: oversized.path),
      throwsA(isA<VaccinationCardPhotoTooLargeException>()),
    );
  });

  test('enforces encoded size and rejects encoded metadata', () async {
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );
    final VaccinationCardPhotoStorage tooLargeStorage =
        VaccinationCardPhotoStorage(
          baseDirectory: baseDirectory,
          encoder: (_) async =>
              Uint8List(VaccinationCardPhotoStorage.maxFileSizeBytes + 1),
        );
    await expectLater(
      tooLargeStorage.saveFromPath(childId: 1, sourcePath: source.path),
      throwsA(isA<VaccinationCardPhotoTooLargeException>()),
    );

    final VaccinationCardPhotoStorage metadataStorage =
        VaccinationCardPhotoStorage(
          baseDirectory: baseDirectory,
          encoder: (_) async => _buildPng(
            width: 1,
            height: 1,
            metadata: <_PngMetadata>[
              _PngMetadata('tEXt', _asciiBytes('Comment\u0000GPS')),
            ],
          ),
        );
    await expectLater(
      metadataStorage.saveFromPath(childId: 1, sourcePath: source.path),
      throwsA(isA<VaccinationCardPhotoCorruptedException>()),
    );
  });

  test('rejects traversal, foreign paths, and non-stored shapes', () async {
    final Directory childPhotos = Directory(
      p.join(baseDirectory.path, 'child_photos'),
    )..createSync(recursive: true);
    final File foreign = await _writeFile(
      childPhotos,
      'photo.png',
      _buildPng(width: 1, height: 1),
    );
    final Directory child1 = Directory(
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_1',
      ),
    )..createSync(recursive: true);
    final File internal = await _writeFile(
      child1,
      'stored.png',
      _buildPng(width: 1, height: 1),
    );
    final File internalJpg = await _writeFile(
      child1,
      'stored.jpg',
      _buildPng(width: 1, height: 1),
    );

    final List<String> invalidPaths = <String>[
      foreign.path,
      p.join(child1.path, '..', '..', 'child_photos', 'photo.png'),
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_1',
        '..',
        '..',
        '..',
        'outside.png',
      ),
      'vaccination_card_photos/child_1/stored.png',
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'stored.png',
      ),
      p.join(child1.path, 'nested', 'stored.png'),
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_0',
        'stored.png',
      ),
      internalJpg.path,
      '',
    ];

    for (final String invalidPath in invalidPaths) {
      await expectLater(
        storage.exists(invalidPath),
        throwsA(isA<VaccinationCardPhotoInvalidPathException>()),
        reason: 'exists($invalidPath)',
      );
      await expectLater(
        storage.deleteIfExists(invalidPath),
        throwsA(isA<VaccinationCardPhotoInvalidPathException>()),
        reason: 'deleteIfExists($invalidPath)',
      );
    }

    expect(await foreign.exists(), isTrue);
    expect(await internal.exists(), isTrue);
    expect(await internalJpg.exists(), isTrue);
  });

  test('handles missing files and deletes only stored files', () async {
    final String missingPath = p.join(
      baseDirectory.path,
      VaccinationCardPhotoStorage.rootFolderName,
      'child_9',
      'missing.png',
    );

    expect(await storage.exists(missingPath), isFalse);
    await storage.deleteIfExists(missingPath);

    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );
    final String storedPath = await storage.saveFromPath(
      childId: 2,
      sourcePath: source.path,
    );
    expect(await storage.exists(storedPath), isTrue);
    await storage.deleteIfExists(storedPath);
    expect(await storage.exists(storedPath), isFalse);
    await storage.deleteIfExists(storedPath);
    expect(await storage.exists(storedPath), isFalse);
  });

  test('cleans temporary files when finalization fails', () async {
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );
    String? observedTemporaryPath;
    final VaccinationCardPhotoStorage failingStorage =
        VaccinationCardPhotoStorage(
          baseDirectory: baseDirectory,
          renameFile: (File temporaryFile, String destinationPath) async {
            observedTemporaryPath = temporaryFile.path;
            expect(p.extension(temporaryFile.path), '.tmp');
            expect(await temporaryFile.exists(), isTrue);
            throw const FileSystemException('simulated rename failure');
          },
        );

    await expectLater(
      failingStorage.saveFromPath(childId: 11, sourcePath: source.path),
      throwsA(isA<VaccinationCardPhotoStorageFailureException>()),
    );

    expect(observedTemporaryPath, isNotNull);
    final Directory childDirectory = Directory(
      p.join(
        baseDirectory.path,
        VaccinationCardPhotoStorage.rootFolderName,
        'child_11',
      ),
    );
    expect(childDirectory.existsSync(), isTrue);
    expect(childDirectory.listSync(), isEmpty);
  });

  test('uses temporary .tmp and atomic rename on success', () async {
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );
    String? temporaryPath;
    String? destinationPath;
    final VaccinationCardPhotoStorage observedStorage =
        VaccinationCardPhotoStorage(
          baseDirectory: baseDirectory,
          renameFile: (File temporaryFile, String destination) async {
            temporaryPath = temporaryFile.path;
            destinationPath = destination;
            expect(p.extension(temporaryFile.path), '.tmp');
            await temporaryFile.rename(destination);
          },
        );

    final String finalPath = await observedStorage.saveFromPath(
      childId: 12,
      sourcePath: source.path,
    );

    expect(temporaryPath, isNotNull);
    expect(destinationPath, finalPath);
    expect(p.extension(finalPath), '.png');
    expect(await File(temporaryPath!).exists(), isFalse);
    expect(await File(finalPath).exists(), isTrue);
  });

  test('rejects invalid child ids', () async {
    final File source = await _writeFile(
      sourceDirectory,
      'card.png',
      _buildPng(width: 1, height: 1),
    );
    await expectLater(
      storage.saveFromPath(childId: 0, sourcePath: source.path),
      throwsArgumentError,
    );
    await expectLater(
      storage.saveFromPath(childId: -3, sourcePath: source.path),
      throwsArgumentError,
    );
  });
}

Future<File> _writeFile(
  Directory directory,
  String name,
  List<int> bytes,
) async {
  final File file = File(p.join(directory.path, name));
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

class _PngMetadata {
  const _PngMetadata(this.type, this.data);

  final String type;
  final List<int> data;
}

Uint8List _buildPng({
  required int width,
  required int height,
  List<List<int>>? pixels,
  List<_PngMetadata> metadata = const <_PngMetadata>[],
  bool corruptIdat = false,
}) {
  final BytesBuilder out = BytesBuilder();
  out.add(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

  final ByteData ihdr = ByteData(13);
  ihdr.setUint32(0, width);
  ihdr.setUint32(4, height);
  ihdr.setUint8(8, 8);
  ihdr.setUint8(9, 2);
  ihdr.setUint8(10, 0);
  ihdr.setUint8(11, 0);
  ihdr.setUint8(12, 0);
  out.add(_pngChunk('IHDR', ihdr.buffer.asUint8List()));

  for (final _PngMetadata chunk in metadata) {
    out.add(_pngChunk(chunk.type, chunk.data));
  }

  final List<int> raw = <int>[];
  final List<List<int>> rowPixels =
      pixels ??
      List<List<int>>.generate(width * height, (_) => <int>[200, 210, 220]);
  for (int y = 0; y < height; y++) {
    raw.add(0);
    for (int x = 0; x < width; x++) {
      final List<int> pixel = rowPixels[y * width + x];
      raw.addAll(pixel);
    }
  }
  final List<int> idat = corruptIdat
      ? <int>[1, 2, 3, 4]
      : ZLibEncoder().convert(raw);
  out.add(_pngChunk('IDAT', idat));
  out.add(_pngChunk('IEND', const <int>[]));
  return out.toBytes();
}

Uint8List _pngChunk(String type, List<int> data) {
  final BytesBuilder out = BytesBuilder();
  final ByteData length = ByteData(4)..setUint32(0, data.length);
  out.add(length.buffer.asUint8List());
  final List<int> typeBytes = _asciiBytes(type);
  out.add(typeBytes);
  out.add(data);
  final List<int> crcInput = <int>[...typeBytes, ...data];
  final ByteData crc = ByteData(4)
    ..setUint32(0, _crc32(crcInput, 0, crcInput.length));
  out.add(crc.buffer.asUint8List());
  return out.toBytes();
}

int _crc32(List<int> bytes, int start, int end) {
  int crc = 0xFFFFFFFF;
  for (int i = start; i < end; i++) {
    crc = _crcTable[(crc ^ bytes[i]) & 0xFF] ^ (crc >>> 8);
  }
  return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}

final List<int> _crcTable = List<int>.generate(256, (int n) {
  int c = n;
  for (int k = 0; k < 8; k++) {
    if ((c & 1) != 0) {
      c = 0xEDB88320 ^ (c >>> 1);
    } else {
      c = c >>> 1;
    }
  }
  return c & 0xFFFFFFFF;
}, growable: false);

Uint8List _addExifSegment(Uint8List jpeg, {required int orientation}) {
  final BytesBuilder tiff = BytesBuilder();
  tiff.add(<int>[0x4D, 0x4D, 0x00, 0x2A, 0x00, 0x00, 0x00, 0x08]);
  tiff.add(<int>[0x00, 0x01]);
  tiff.add(<int>[0x01, 0x12, 0x00, 0x03]);
  tiff.add(<int>[0x00, 0x00, 0x00, 0x01]);
  tiff.add(<int>[orientation >> 8, orientation & 0xFF, 0x00, 0x00]);
  tiff.add(<int>[0x00, 0x00, 0x00, 0x00]);
  final List<int> exifPayload = <int>[
    0x45,
    0x78,
    0x69,
    0x66,
    0x00,
    0x00,
    ...tiff.toBytes(),
    ..._asciiBytes('GPSLatitude=16.5;GPSLongitude=-68.1'),
  ];
  final int length = exifPayload.length + 2;
  final List<int> app1 = <int>[
    0xFF,
    0xE1,
    length >> 8,
    length & 0xFF,
    ...exifPayload,
  ];
  return Uint8List.fromList(<int>[
    ...jpeg.sublist(0, 2),
    ...app1,
    ...jpeg.sublist(2),
  ]);
}

List<int> _asciiBytes(String value) => value.codeUnits;

bool _containsBytes(List<int> haystack, List<int> needle) {
  if (needle.isEmpty || haystack.length < needle.length) {
    return false;
  }
  for (int i = 0; i <= haystack.length - needle.length; i++) {
    bool match = true;
    for (int j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        match = false;
        break;
      }
    }
    if (match) {
      return true;
    }
  }
  return false;
}

bool _hasPngSignature(List<int> bytes) {
  const List<int> signature = <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ];
  if (bytes.length < signature.length) {
    return false;
  }
  for (int i = 0; i < signature.length; i++) {
    if (bytes[i] != signature[i]) {
      return false;
    }
  }
  return true;
}
