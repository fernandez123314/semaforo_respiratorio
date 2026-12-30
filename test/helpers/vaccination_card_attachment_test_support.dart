import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:semaforo_respiratorio/core/database/app_database.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/models/vaccination_card_attachment.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_attachment_repository.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_picker.dart';
import 'package:semaforo_respiratorio/features/vaccination/data/vaccination_card_photo_storage.dart';

class FakeVaccinationCardPhotoPicker implements VaccinationCardPhotoPicker {
  String? cameraPath;
  Object? cameraError;
  List<String> galleryPaths = const <String>[];
  Object? galleryError;
  VaccinationCardLostDataResponse? lostDataResponse;
  Object? retrieveLostDataError;
  Future<void> Function()? beforePickFromCamera;
  Future<void> Function()? beforePickFromGallery;

  int cameraCalls = 0;
  int galleryCalls = 0;
  int retrieveLostDataCalls = 0;
  int? lastGalleryLimit;

  @override
  Future<String?> pickFromCamera() async {
    cameraCalls++;
    await beforePickFromCamera?.call();
    if (cameraError != null) {
      throw cameraError!;
    }
    return cameraPath;
  }

  @override
  Future<List<String>> pickFromGallery({int? limit}) async {
    galleryCalls++;
    lastGalleryLimit = limit;
    await beforePickFromGallery?.call();
    if (galleryError != null) {
      throw galleryError!;
    }
    return galleryPaths;
  }

  @override
  Future<VaccinationCardLostDataResponse> retrieveLostData() async {
    retrieveLostDataCalls++;
    if (retrieveLostDataError != null) {
      throw retrieveLostDataError!;
    }
    return lostDataResponse ?? const VaccinationCardLostDataResponse.empty();
  }
}

Uint8List buildTestPng({int width = 2, int height = 2}) {
  final BytesBuilder out = BytesBuilder();
  out.add(<int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);

  final ByteData ihdr = ByteData(13);
  ihdr.setUint32(0, width);
  ihdr.setUint32(4, height);
  ihdr.setUint8(8, 8);
  ihdr.setUint8(9, 2);
  out.add(_pngChunk('IHDR', ihdr.buffer.asUint8List()));

  final List<int> raw = <int>[];
  for (int y = 0; y < height; y++) {
    raw.add(0);
    for (int x = 0; x < width; x++) {
      raw.addAll(<int>[200, 210, 220]);
    }
  }
  out.add(_pngChunk('IDAT', ZLibEncoder().convert(raw)));
  out.add(_pngChunk('IEND', const <int>[]));
  return out.toBytes();
}

Future<File> writeSourcePng(
  Directory directory,
  String name, {
  List<int>? bytes,
}) async {
  final File file = File(p.join(directory.path, name));
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes ?? buildTestPng(), flush: true);
  return file;
}

String storedFilePath(
  Directory baseDirectory, {
  required int childId,
  required String name,
}) {
  return p.join(
    baseDirectory.path,
    VaccinationCardPhotoStorage.rootFolderName,
    'child_$childId',
    name,
  );
}

Future<File> writeStoredFile(
  Directory baseDirectory, {
  required int childId,
  required String name,
  List<int> bytes = const <int>[1, 2, 3, 4],
}) async {
  final File file = File(
    storedFilePath(baseDirectory, childId: childId, name: name),
  );
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

Future<VaccinationCardAttachment> addStoredAttachment(
  AppDatabase database,
  Directory baseDirectory, {
  required int childId,
  required String name,
  bool createFile = true,
}) async {
  final String path = storedFilePath(
    baseDirectory,
    childId: childId,
    name: name,
  );
  if (createFile) {
    await writeStoredFile(baseDirectory, childId: childId, name: name);
  }
  return VaccinationCardAttachmentRepository(database).addAttachment(
    VaccinationCardAttachmentDraft(childId: childId, filePath: path),
  );
}

Uint8List _pngChunk(String type, List<int> data) {
  final BytesBuilder out = BytesBuilder();
  final ByteData length = ByteData(4)..setUint32(0, data.length);
  out.add(length.buffer.asUint8List());
  final List<int> typeBytes = type.codeUnits;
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
