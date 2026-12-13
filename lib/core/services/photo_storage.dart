import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Copies picked images into application-private storage and removes them
/// safely. Temporary picker paths are never stored in the database.
abstract interface class PhotoStorage {
  Future<String> saveFromPath(String sourcePath);
  Future<void> deleteIfExists(String filePath);
  Future<bool> exists(String filePath);
}

class AppPhotoStorage implements PhotoStorage {
  AppPhotoStorage({this.baseDirectory});

  final Directory? baseDirectory;

  static const String _folderName = 'child_photos';
  static const Set<String> _allowedExtensions = <String>{
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
    '.heic',
    '.heif',
  };

  Future<Directory> _photoDirectory() async {
    final Directory base =
        baseDirectory ?? await getApplicationDocumentsDirectory();
    final Directory directory = Directory(p.join(base.path, _folderName));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  String _safeExtension(String sourcePath) {
    final String extension = p.extension(sourcePath).toLowerCase();
    return _allowedExtensions.contains(extension) ? extension : '.jpg';
  }

  @override
  Future<String> saveFromPath(String sourcePath) async {
    final File source = File(sourcePath);
    if (!await source.exists()) {
      throw const FileSystemException('The selected photo is not available.');
    }

    final Directory directory = await _photoDirectory();
    final String name =
        'child_${DateTime.now().microsecondsSinceEpoch}_'
        '${Random().nextInt(0x7FFFFFFF).toRadixString(16)}'
        '${_safeExtension(sourcePath)}';
    final String destination = p.join(directory.path, name);
    await source.copy(destination);
    return destination;
  }

  @override
  Future<void> deleteIfExists(String filePath) async {
    final File file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<bool> exists(String filePath) => File(filePath).exists();
}

/// Overridable for tests so photo files never touch the real app directory.
final Provider<PhotoStorage> photoStorageProvider = Provider<PhotoStorage>((
  ref,
) {
  return AppPhotoStorage();
});
