import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Signature for the local image decoder/encoder used before a picked photo is
/// persisted.
///
/// The default implementation decodes the selected image locally with
/// `dart:ui` and re-encodes it as a fresh PNG. No network or external service
/// is involved.
typedef VaccinationCardPhotoPngEncoder = Future<Uint8List> Function(
  Uint8List encodedBytes,
);

/// Signature used to atomically finalize a validated temporary file.
typedef VaccinationCardPhotoRenamer = Future<void> Function(
  File temporaryFile,
  String destinationPath,
);

/// Private, app-owned local storage for vaccination-card photographs.
///
/// Files are stored under `<app documents>/vaccination_card_photos/child_<id>/`
/// and are never written to the child-profile `child_photos/` directory.
/// Every stored file is decoded locally and re-encoded as a fresh PNG so that
/// EXIF/GPS and other embedded metadata are not carried into the stored copy.
/// The service is independent of the database, UI, and providers.
class VaccinationCardPhotoStorage {
  VaccinationCardPhotoStorage({
    this.baseDirectory,
    VaccinationCardPhotoPngEncoder? encoder,
    VaccinationCardPhotoRenamer? renameFile,
  }) : _encoder = encoder ?? _encodePngLocally,
       _renameFile = renameFile ?? _defaultRename;

  static const String rootFolderName = 'vaccination_card_photos';
  static const String storedExtension = '.png';
  static const String temporarySuffix = '.tmp';
  static const String deletingSuffix = '.deleting';
  static const int maxFileSizeBytes = 8 * 1024 * 1024;
  static const int maxImageDimension = 8192;
  static const int maxImagePixels = 16000000;

  static final RegExp _childFolderPattern = RegExp(r'^child_[1-9]\d*$');

  final Directory? baseDirectory;
  final VaccinationCardPhotoPngEncoder _encoder;
  final VaccinationCardPhotoRenamer _renameFile;
  final Random _secureRandom = Random.secure();
  Future<String>? _rootPathFuture;

  /// Copies [sourcePath] into private storage for [childId] and returns the
  /// stable final path only after the file has been validated.
  Future<String> saveFromPath({
    required int childId,
    required String sourcePath,
  }) async {
    if (childId <= 0) {
      throw ArgumentError.value(childId, 'childId', 'must be positive');
    }

    final Uint8List inputBytes = await _readSource(sourcePath);
    if (inputBytes.isEmpty) {
      throw const VaccinationCardPhotoEmptyException();
    }
    if (inputBytes.length > maxFileSizeBytes) {
      throw const VaccinationCardPhotoTooLargeException(maxFileSizeBytes);
    }

    final Uint8List pngBytes = await _validateAndEncode(inputBytes);
    if (pngBytes.isEmpty) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    if (pngBytes.length > maxFileSizeBytes) {
      throw const VaccinationCardPhotoTooLargeException(maxFileSizeBytes);
    }

    final String rootPath = await _rootPath();
    final Directory childDirectory = Directory(
      p.join(rootPath, 'child_$childId'),
    );
    try {
      await childDirectory.create(recursive: true);
      final String resolvedRoot = await Directory(rootPath)
          .resolveSymbolicLinks();
      final String resolvedChild = await childDirectory.resolveSymbolicLinks();
      if (!p.isWithin(resolvedRoot, resolvedChild)) {
        throw const VaccinationCardPhotoInvalidPathException();
      }
    } on VaccinationCardPhotoException {
      rethrow;
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    final String baseName =
        'vcard_${DateTime.now().microsecondsSinceEpoch}_${_secureToken()}';
    final String finalPath = p.join(
      childDirectory.path,
      '$baseName$storedExtension',
    );
    final File temporaryFile = File(
      p.join(childDirectory.path, '$baseName$temporarySuffix'),
    );

    try {
      try {
        await temporaryFile.writeAsBytes(pngBytes, flush: true);
      } on FileSystemException {
        throw const VaccinationCardPhotoStorageFailureException();
      }

      await _validatePersistedFile(temporaryFile);

      if (await File(finalPath).exists()) {
        throw const VaccinationCardPhotoStorageFailureException();
      }

      try {
        await _renameFile(temporaryFile, finalPath);
      } on VaccinationCardPhotoStorageFailureException {
        rethrow;
      } catch (_) {
        throw const VaccinationCardPhotoStorageFailureException();
      }

      return finalPath;
    } finally {
      try {
        if (await temporaryFile.exists()) {
          await temporaryFile.delete();
        }
      } catch (_) {
        // Best-effort cleanup; the original failure is more useful.
      }
    }
  }

  /// Removes one stored attachment file only when its path is inside the
  /// dedicated vaccination-card storage root. Missing files are ignored.
  Future<void> deleteIfExists(String filePath) async {
    final String normalizedPath = await _validatedStoredFilePath(filePath);
    final FileSystemEntityType type;
    try {
      type = await FileSystemEntity.type(normalizedPath, followLinks: false);
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    if (type == FileSystemEntityType.notFound) {
      return;
    }
    if (type != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    await _rejectSymlinkEscape(normalizedPath);
    try {
      await File(normalizedPath).delete();
    } on FileSystemException {
      if (await FileSystemEntity.type(normalizedPath, followLinks: false) ==
          FileSystemEntityType.notFound) {
        return;
      }
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  /// Reports whether a path inside the dedicated storage root currently points
  /// to a regular stored file. Paths outside the root are rejected.
  Future<bool> exists(String filePath) async {
    final String normalizedPath = await _validatedStoredFilePath(filePath);
    final FileSystemEntityType type;
    try {
      type = await FileSystemEntity.type(normalizedPath, followLinks: false);
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    if (type == FileSystemEntityType.notFound) {
      return false;
    }
    if (type != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    await _rejectSymlinkEscape(normalizedPath);
    return true;
  }

  /// Validates that [filePath] is a stored `.png` inside [childId]'s folder.
  ///
  /// This is deliberately stricter than [exists]: attachment deletion must
  /// never operate on another child's photo or on a path outside the dedicated
  /// vaccination-card root.
  Future<void> validateAttachmentPath({
    required int childId,
    required String filePath,
  }) async {
    _requirePositiveChildId(childId);
    final String normalizedPath = await _validatedStoredFilePath(filePath);
    _requireChildFolder(normalizedPath, childId);
  }

  /// Atomically renames a stored file to its sibling `.deleting` name.
  ///
  /// Returns `false` when the file is already missing. A missing file is not
  /// an error: the caller may still remove the corresponding database row.
  /// The file remains inside the same child directory, so recovery never has
  /// to cross directories or touch another child's photos.
  Future<bool> quarantineForDeletion({
    required int childId,
    required String filePath,
  }) async {
    await validateAttachmentPath(childId: childId, filePath: filePath);
    final String normalizedPath = p.normalize(p.absolute(filePath));
    final FileSystemEntityType type = await _entityType(normalizedPath);
    if (type == FileSystemEntityType.notFound) {
      return false;
    }
    if (type != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    await _rejectSymlinkEscape(normalizedPath);
    final String deletingPath = '$normalizedPath$deletingSuffix';
    if (await _entityType(deletingPath) != FileSystemEntityType.notFound) {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    try {
      await _renameFile(File(normalizedPath), deletingPath);
      return true;
    } on VaccinationCardPhotoStorageFailureException {
      rethrow;
    } catch (_) {
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  /// Restores a quarantined `.deleting` file to its original stored path.
  ///
  /// Missing `.deleting` files are treated as already restored. The method
  /// refuses to overwrite an existing original file so recovery never destroys
  /// a second copy.
  Future<void> restoreQuarantinedFile({
    required int childId,
    required String filePath,
  }) async {
    await validateAttachmentPath(childId: childId, filePath: filePath);
    final String normalizedPath = p.normalize(p.absolute(filePath));
    final String deletingPath = '$normalizedPath$deletingSuffix';
    final FileSystemEntityType deletingType = await _entityType(deletingPath);
    if (deletingType == FileSystemEntityType.notFound) {
      return;
    }
    if (deletingType != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    if (await _entityType(normalizedPath) != FileSystemEntityType.notFound) {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    await _rejectSymlinkEscape(deletingPath);
    try {
      await _renameFile(File(deletingPath), normalizedPath);
    } on VaccinationCardPhotoStorageFailureException {
      rethrow;
    } catch (_) {
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  /// Deletes a quarantined `.deleting` file after its database row is gone.
  Future<void> purgeQuarantinedFile({
    required int childId,
    required String filePath,
  }) async {
    await validateAttachmentPath(childId: childId, filePath: filePath);
    final String deletingPath =
        '${p.normalize(p.absolute(filePath))}$deletingSuffix';
    final FileSystemEntityType type = await _entityType(deletingPath);
    if (type == FileSystemEntityType.notFound) {
      return;
    }
    if (type != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    await _rejectSymlinkEscape(deletingPath);
    try {
      await File(deletingPath).delete();
    } on FileSystemException {
      if (await _entityType(deletingPath) == FileSystemEntityType.notFound) {
        return;
      }
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  /// Removes a stale temporary file created while saving a photo.
  ///
  /// Temporary files are never referenced by the database, so reconciliation
  /// can remove them without relying on age heuristics.
  Future<void> deleteTemporaryFile({
    required int childId,
    required String filePath,
  }) async {
    final String normalizedPath = await _validatedChildEntryPath(
      childId: childId,
      filePath: filePath,
      requiredSuffix: temporarySuffix,
    );
    final FileSystemEntityType type = await _entityType(normalizedPath);
    if (type == FileSystemEntityType.notFound) {
      return;
    }
    if (type != FileSystemEntityType.file) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    await _rejectSymlinkEscape(normalizedPath);
    try {
      await File(normalizedPath).delete();
    } on FileSystemException {
      if (await _entityType(normalizedPath) == FileSystemEntityType.notFound) {
        return;
      }
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  /// Removes only one child's dedicated vaccination-card directory.
  ///
  /// The method never follows symbolic links and never touches the separate
  /// `child_photos/` directory used by child-profile photos.
  Future<void> deleteChildDirectory(int childId) async {
    _requirePositiveChildId(childId);
    final String rootPath = await _rootPath();
    final FileSystemEntityType rootType = await _entityType(rootPath);
    if (rootType == FileSystemEntityType.notFound) {
      return;
    }
    if (rootType != FileSystemEntityType.directory) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    final String childPath = p.join(rootPath, 'child_$childId');
    final FileSystemEntityType childType = await _entityType(childPath);
    if (childType == FileSystemEntityType.notFound) {
      return;
    }
    if (childType != FileSystemEntityType.directory) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    await _deleteTree(Directory(childPath));
  }

  /// Inspects only the dedicated vaccination-card storage root.
  ///
  /// The result contains no image bytes. Symbolic links and unrelated entries
  /// are counted but never followed or modified.
  Future<VaccinationCardPhotoStorageInventory> inspectStorage() async {
    final String rootPath = await _rootPath();
    final FileSystemEntityType rootType = await _entityType(rootPath);
    if (rootType == FileSystemEntityType.notFound) {
      return VaccinationCardPhotoStorageInventory(
        entries: const <VaccinationCardPhotoStorageEntry>[],
        childDirectoryIds: const <int>[],
        skippedEntryCount: 0,
      );
    }
    if (rootType != FileSystemEntityType.directory) {
      throw const VaccinationCardPhotoInvalidPathException();
    }

    final List<VaccinationCardPhotoStorageEntry> entries =
        <VaccinationCardPhotoStorageEntry>[];
    final List<int> childDirectoryIds = <int>[];
    int skippedEntryCount = 0;

    final List<FileSystemEntity> rootEntries;
    try {
      rootEntries = await Directory(rootPath).list(followLinks: false).toList();
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    for (final FileSystemEntity entity in rootEntries) {
      final FileSystemEntityType type = await _entityType(entity.path);
      if (type != FileSystemEntityType.directory) {
        skippedEntryCount++;
        continue;
      }
      final String folderName = p.basename(entity.path);
      if (!_childFolderPattern.hasMatch(folderName)) {
        skippedEntryCount++;
        continue;
      }
      final int childId = int.parse(folderName.substring('child_'.length));
      childDirectoryIds.add(childId);

      final List<FileSystemEntity> childEntries;
      try {
        childEntries = await Directory(entity.path)
            .list(followLinks: false)
            .toList();
      } on FileSystemException {
        throw const VaccinationCardPhotoStorageFailureException();
      }

      for (final FileSystemEntity childEntity in childEntries) {
        final FileSystemEntityType childType = await _entityType(
          childEntity.path,
        );
        if (childType != FileSystemEntityType.file) {
          skippedEntryCount++;
          continue;
        }
        final String name = p.basename(childEntity.path);
        entries.add(
          VaccinationCardPhotoStorageEntry(
            path: p.normalize(childEntity.path),
            childId: childId,
            name: name,
            kind: _classifyStorageEntry(name),
          ),
        );
      }
    }

    return VaccinationCardPhotoStorageInventory(
      entries: entries,
      childDirectoryIds: childDirectoryIds,
      skippedEntryCount: skippedEntryCount,
    );
  }

  Future<Uint8List> _readSource(String sourcePath) async {
    final File source = File(sourcePath);
    try {
      final FileSystemEntityType type = await FileSystemEntity.type(sourcePath);
      if (type != FileSystemEntityType.file) {
        throw const VaccinationCardPhotoUnreadableException();
      }
      final int length = await source.length();
      if (length == 0) {
        throw const VaccinationCardPhotoEmptyException();
      }
      if (length > maxFileSizeBytes) {
        throw const VaccinationCardPhotoTooLargeException(maxFileSizeBytes);
      }
      return await source.readAsBytes();
    } on VaccinationCardPhotoException {
      rethrow;
    } on FileSystemException {
      throw const VaccinationCardPhotoUnreadableException();
    }
  }

  Future<Uint8List> _validateAndEncode(Uint8List input) async {
    final _ImageDimensions headerDimensions = _inspectImageHeader(input);
    _checkDimensions(headerDimensions);

    final Uint8List output;
    try {
      output = await _encoder(input);
    } on VaccinationCardPhotoException {
      rethrow;
    } catch (_) {
      throw const VaccinationCardPhotoCorruptedException();
    }

    if (output.isEmpty) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    if (output.length > maxFileSizeBytes) {
      throw const VaccinationCardPhotoTooLargeException(maxFileSizeBytes);
    }

    final _PngInfo info = _inspectPng(output);
    if (info.containsMetadataChunk) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    _checkDimensions(_ImageDimensions(info.width, info.height));
    return output;
  }

  Future<void> _validatePersistedFile(File file) async {
    try {
      final int length = await file.length();
      if (length == 0) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (length > maxFileSizeBytes) {
        throw const VaccinationCardPhotoTooLargeException(maxFileSizeBytes);
      }
      final Uint8List bytes = await file.readAsBytes();
      final _PngInfo info = _inspectPng(bytes);
      if (info.containsMetadataChunk) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      _checkDimensions(_ImageDimensions(info.width, info.height));
      final _ImageDimensions decoded = await _decodeDimensions(bytes);
      if (decoded.width != info.width || decoded.height != info.height) {
        throw const VaccinationCardPhotoCorruptedException();
      }
    } on VaccinationCardPhotoException {
      rethrow;
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  Future<_ImageDimensions> _decodeDimensions(Uint8List bytes) async {
    ui.Codec? codec;
    ui.Image? image;
    try {
      codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      image = frame.image;
      final int width = image.width;
      final int height = image.height;
      if (width <= 0 || height <= 0) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      return _ImageDimensions(width, height);
    } catch (_) {
      throw const VaccinationCardPhotoCorruptedException();
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  _ImageDimensions _inspectImageHeader(Uint8List bytes) {
    if (_hasPrefix(bytes, _jpegSignature)) {
      return _inspectJpeg(bytes);
    }
    if (_hasPrefix(bytes, _pngSignature)) {
      return _inspectPng(bytes).dimensions;
    }
    if (_hasPrefix(bytes, _webpRiff) &&
        bytes.length >= 12 &&
        _asciiEquals(bytes, 8, 'WEBP')) {
      return _inspectWebp(bytes);
    }
    throw const VaccinationCardPhotoUnsupportedFormatException();
  }

  _ImageDimensions _inspectJpeg(Uint8List bytes) {
    if (bytes.length < 4) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    int offset = 2;
    while (offset < bytes.length) {
      if (bytes[offset] != 0xFF) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      while (offset < bytes.length && bytes[offset] == 0xFF) {
        offset++;
      }
      if (offset >= bytes.length) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      final int marker = bytes[offset++];
      if (marker == 0x00 || marker == 0xDA || marker == 0xD9) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7)) {
        continue;
      }
      if (offset + 2 > bytes.length) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      final int segmentLength = (bytes[offset] << 8) | bytes[offset + 1];
      if (segmentLength < 2 || offset + segmentLength > bytes.length) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      final bool isStartOfFrame =
          marker >= 0xC0 &&
          marker <= 0xCF &&
          marker != 0xC4 &&
          marker != 0xC8 &&
          marker != 0xCC;
      if (isStartOfFrame) {
        if (segmentLength < 7) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        final int height = (bytes[offset + 3] << 8) | bytes[offset + 4];
        final int width = (bytes[offset + 5] << 8) | bytes[offset + 6];
        if (width <= 0 || height <= 0) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        return _ImageDimensions(width, height);
      }
      offset += segmentLength;
    }
    throw const VaccinationCardPhotoCorruptedException();
  }

  _ImageDimensions _inspectWebp(Uint8List bytes) {
    if (bytes.length < 16) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    final int riffSize = _readUint32Le(bytes, 4);
    final int riffEnd = 8 + riffSize;
    if (riffSize < 4 || riffEnd > bytes.length || riffEnd < 12) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    int offset = 12;
    int? width;
    int? height;
    while (offset + 8 <= riffEnd) {
      final String chunkType = String.fromCharCodes(
        bytes.sublist(offset, offset + 4),
      );
      final int chunkSize = _readUint32Le(bytes, offset + 4);
      offset += 8;
      if (offset + chunkSize > riffEnd) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (chunkType == 'VP8X') {
        if (chunkSize < 10) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        width = 1 + _readUint24Le(bytes, offset + 4);
        height = 1 + _readUint24Le(bytes, offset + 7);
      } else if (chunkType == 'VP8 ') {
        if (chunkSize < 10 ||
            bytes[offset + 3] != 0x9D ||
            bytes[offset + 4] != 0x01 ||
            bytes[offset + 5] != 0x2A) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        width = _readUint16Le(bytes, offset + 6) & 0x3FFF;
        height = _readUint16Le(bytes, offset + 8) & 0x3FFF;
      } else if (chunkType == 'VP8L') {
        if (chunkSize < 5 || bytes[offset] != 0x2F) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        final int bits = _readUint32Le(bytes, offset + 1);
        width = (bits & 0x3FFF) + 1;
        height = ((bits >> 14) & 0x3FFF) + 1;
      }
      offset += chunkSize + (chunkSize.isOdd ? 1 : 0);
    }
    if (width == null || height == null || width <= 0 || height <= 0) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    return _ImageDimensions(width, height);
  }

  _PngInfo _inspectPng(Uint8List bytes) {
    if (!_hasPrefix(bytes, _pngSignature) || bytes.length < 8 + 12) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    int offset = 8;
    int? width;
    int? height;
    bool sawIdat = false;
    bool sawIend = false;
    bool containsMetadata = false;
    int chunkIndex = 0;

    while (offset + 12 <= bytes.length) {
      final int length = _readUint32Be(bytes, offset);
      if (length > bytes.length - offset - 12) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      final int typeStart = offset + 4;
      final int dataStart = offset + 8;
      final int dataEnd = dataStart + length;
      final int crcOffset = dataEnd;
      if (crcOffset + 4 > bytes.length) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (!_isValidChunkType(bytes, typeStart)) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      final String chunkType = String.fromCharCodes(
        bytes.sublist(typeStart, typeStart + 4),
      );
      final int expectedCrc = _readUint32Be(bytes, crcOffset);
      final int actualCrc = _crc32(bytes, typeStart, dataEnd);
      if (expectedCrc != actualCrc) {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (chunkIndex == 0) {
        if (chunkType != 'IHDR' || length != 13) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        final int parsedWidth = _readUint32Be(bytes, dataStart);
        final int parsedHeight = _readUint32Be(bytes, dataStart + 4);
        if (parsedWidth <= 0 || parsedHeight <= 0) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        width = parsedWidth;
        height = parsedHeight;
      } else if (chunkType == 'IHDR') {
        throw const VaccinationCardPhotoCorruptedException();
      }
      if (_metadataPngChunks.contains(chunkType)) {
        containsMetadata = true;
      }
      if (chunkType == 'IDAT') {
        sawIdat = true;
      }
      if (chunkType == 'IEND') {
        if (length != 0) {
          throw const VaccinationCardPhotoCorruptedException();
        }
        sawIend = true;
        offset = crcOffset + 4;
        break;
      }
      offset = crcOffset + 4;
      chunkIndex++;
    }

    if (width == null ||
        height == null ||
        !sawIdat ||
        !sawIend ||
        offset != bytes.length) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    return _PngInfo(
      width: width,
      height: height,
      containsMetadataChunk: containsMetadata,
    );
  }

  void _checkDimensions(_ImageDimensions dimensions) {
    if (dimensions.width <= 0 || dimensions.height <= 0) {
      throw const VaccinationCardPhotoInvalidDimensionsException();
    }
    if (dimensions.width > maxImageDimension ||
        dimensions.height > maxImageDimension ||
        dimensions.width * dimensions.height > maxImagePixels) {
      throw const VaccinationCardPhotoInvalidDimensionsException();
    }
  }

  Future<String> _rootPath() {
    return _rootPathFuture ??= _resolveRootPath();
  }

  Future<String> _resolveRootPath() async {
    final Directory base =
        baseDirectory ?? await getApplicationDocumentsDirectory();
    final String normalizedBase = p.normalize(p.absolute(base.path));
    return p.normalize(p.join(normalizedBase, rootFolderName));
  }

  Future<String> _validatedStoredFilePath(String filePath) async {
    if (filePath.trim().isEmpty || filePath.contains('\u0000')) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    if (!p.isAbsolute(filePath)) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    final String root = await _rootPath();
    final String normalized = p.normalize(p.absolute(filePath));
    if (!p.isWithin(root, normalized)) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    final List<String> relativeParts = p.split(
      p.relative(normalized, from: root),
    );
    if (relativeParts.length != 2 ||
        !_childFolderPattern.hasMatch(relativeParts[0]) ||
        !relativeParts[1].endsWith(storedExtension) ||
        relativeParts[1].startsWith('.')) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    return normalized;
  }

  void _requirePositiveChildId(int childId) {
    if (childId <= 0) {
      throw ArgumentError.value(childId, 'childId', 'must be positive');
    }
  }

  void _requireChildFolder(String normalizedPath, int childId) {
    if (p.basename(p.dirname(normalizedPath)) != 'child_$childId') {
      throw const VaccinationCardPhotoInvalidPathException();
    }
  }

  Future<String> _validatedChildEntryPath({
    required int childId,
    required String filePath,
    required String requiredSuffix,
  }) async {
    _requirePositiveChildId(childId);
    if (filePath.trim().isEmpty || filePath.contains('\u0000')) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    if (!p.isAbsolute(filePath)) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    final String root = await _rootPath();
    final String normalized = p.normalize(p.absolute(filePath));
    if (!p.isWithin(root, normalized)) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    final List<String> relativeParts = p.split(
      p.relative(normalized, from: root),
    );
    final String name = relativeParts.length == 2 ? relativeParts[1] : '';
    if (relativeParts.length != 2 ||
        relativeParts[0] != 'child_$childId' ||
        !name.endsWith(requiredSuffix) ||
        name.startsWith('.')) {
      throw const VaccinationCardPhotoInvalidPathException();
    }
    return normalized;
  }

  Future<FileSystemEntityType> _entityType(String path) async {
    try {
      return await FileSystemEntity.type(path, followLinks: false);
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  Future<void> _deleteTree(Directory directory) async {
    final List<FileSystemEntity> entries;
    try {
      entries = await directory.list(followLinks: false).toList();
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }

    for (final FileSystemEntity entity in entries) {
      final FileSystemEntityType type = await _entityType(entity.path);
      if (type == FileSystemEntityType.notFound) {
        continue;
      }
      if (type == FileSystemEntityType.directory) {
        await _deleteTree(Directory(entity.path));
        continue;
      }
      if (type == FileSystemEntityType.link) {
        try {
          await Link(entity.path).delete();
        } on FileSystemException {
          if (await _entityType(entity.path) != FileSystemEntityType.notFound) {
            throw const VaccinationCardPhotoStorageFailureException();
          }
        }
        continue;
      }
      if (type != FileSystemEntityType.file) {
        throw const VaccinationCardPhotoInvalidPathException();
      }
      try {
        await File(entity.path).delete();
      } on FileSystemException {
        if (await _entityType(entity.path) != FileSystemEntityType.notFound) {
          throw const VaccinationCardPhotoStorageFailureException();
        }
      }
    }

    try {
      await directory.delete();
    } on FileSystemException {
      if (await _entityType(directory.path) != FileSystemEntityType.notFound) {
        throw const VaccinationCardPhotoStorageFailureException();
      }
    }
  }

  Future<void> _rejectSymlinkEscape(String normalizedPath) async {
    final String root = await _rootPath();
    final Directory rootDirectory = Directory(root);
    try {
      if (!await rootDirectory.exists()) {
        return;
      }
      final String resolvedRoot = await rootDirectory.resolveSymbolicLinks();
      final String resolvedFile = await File(normalizedPath)
          .resolveSymbolicLinks();
      if (!p.isWithin(resolvedRoot, resolvedFile)) {
        throw const VaccinationCardPhotoInvalidPathException();
      }
    } on VaccinationCardPhotoInvalidPathException {
      rethrow;
    } on FileSystemException {
      throw const VaccinationCardPhotoStorageFailureException();
    }
  }

  String _secureToken() {
    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < 16; i++) {
      buffer.write(
        _secureRandom.nextInt(256).toRadixString(16).padLeft(2, '0'),
      );
    }
    return buffer.toString();
  }
}

Future<Uint8List> _encodePngLocally(Uint8List encodedBytes) async {
  ui.Codec? codec;
  ui.Image? image;
  try {
    codec = await ui.instantiateImageCodec(encodedBytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    image = frame.image;
    final ByteData? png = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (png == null || png.lengthInBytes == 0) {
      throw const VaccinationCardPhotoCorruptedException();
    }
    return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image?.dispose();
    codec?.dispose();
  }
}

Future<void> _defaultRename(File temporaryFile, String destinationPath) async {
  await temporaryFile.rename(destinationPath);
}

const List<int> _pngSignature = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
];
const List<int> _jpegSignature = <int>[0xFF, 0xD8, 0xFF];
const List<int> _webpRiff = <int>[0x52, 0x49, 0x46, 0x46];
const Set<String> _metadataPngChunks = <String>{
  'eXIf',
  'tEXt',
  'zTXt',
  'iTXt',
  'tIME',
};

bool _hasPrefix(Uint8List bytes, List<int> prefix) {
  if (bytes.length < prefix.length) {
    return false;
  }
  for (int i = 0; i < prefix.length; i++) {
    if (bytes[i] != prefix[i]) {
      return false;
    }
  }
  return true;
}

bool _asciiEquals(Uint8List bytes, int start, String value) {
  if (start + value.length > bytes.length) {
    return false;
  }
  for (int i = 0; i < value.length; i++) {
    if (bytes[start + i] != value.codeUnitAt(i)) {
      return false;
    }
  }
  return true;
}

bool _isValidChunkType(Uint8List bytes, int start) {
  for (int i = 0; i < 4; i++) {
    final int value = bytes[start + i];
    final bool isUpper = value >= 0x41 && value <= 0x5A;
    final bool isLower = value >= 0x61 && value <= 0x7A;
    if (!isUpper && !isLower) {
      return false;
    }
  }
  return true;
}

int _readUint16Le(Uint8List bytes, int offset) {
  return bytes[offset] | (bytes[offset + 1] << 8);
}

int _readUint24Le(Uint8List bytes, int offset) {
  return bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16);
}

int _readUint32Le(Uint8List bytes, int offset) {
  return bytes[offset] |
      (bytes[offset + 1] << 8) |
      (bytes[offset + 2] << 16) |
      (bytes[offset + 3] << 24);
}

int _readUint32Be(Uint8List bytes, int offset) {
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

int _crc32(Uint8List bytes, int start, int end) {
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

class _ImageDimensions {
  const _ImageDimensions(this.width, this.height);

  final int width;
  final int height;
}

class _PngInfo {
  const _PngInfo({
    required this.width,
    required this.height,
    required this.containsMetadataChunk,
  });

  final int width;
  final int height;
  final bool containsMetadataChunk;

  _ImageDimensions get dimensions => _ImageDimensions(width, height);
}

enum VaccinationCardPhotoStorageEntryKind { stored, temporary, deleting, other }

/// One regular file found under the dedicated vaccination-card storage root.
///
/// [path] is an absolute local path for internal operations only. Diagnostics
/// must not expose it.
class VaccinationCardPhotoStorageEntry {
  const VaccinationCardPhotoStorageEntry({
    required this.path,
    required this.childId,
    required this.name,
    required this.kind,
  });

  final String path;
  final int childId;
  final String name;
  final VaccinationCardPhotoStorageEntryKind kind;

  String? get originalPath {
    if (kind != VaccinationCardPhotoStorageEntryKind.deleting) {
      return null;
    }
    return path.substring(
      0,
      path.length - VaccinationCardPhotoStorage.deletingSuffix.length,
    );
  }
}

/// Narrow filesystem snapshot used by startup reconciliation.
class VaccinationCardPhotoStorageInventory {
  VaccinationCardPhotoStorageInventory({
    required List<VaccinationCardPhotoStorageEntry> entries,
    required List<int> childDirectoryIds,
    required this.skippedEntryCount,
  }) : entries = List<VaccinationCardPhotoStorageEntry>.unmodifiable(entries),
       childDirectoryIds = List<int>.unmodifiable(childDirectoryIds);

  final List<VaccinationCardPhotoStorageEntry> entries;
  final List<int> childDirectoryIds;
  final int skippedEntryCount;
}

VaccinationCardPhotoStorageEntryKind _classifyStorageEntry(String name) {
  if (name.startsWith('.')) {
    return VaccinationCardPhotoStorageEntryKind.other;
  }
  if (name.endsWith(VaccinationCardPhotoStorage.temporarySuffix)) {
    return VaccinationCardPhotoStorageEntryKind.temporary;
  }
  if (name.endsWith(
    '${VaccinationCardPhotoStorage.storedExtension}'
    '${VaccinationCardPhotoStorage.deletingSuffix}',
  )) {
    return VaccinationCardPhotoStorageEntryKind.deleting;
  }
  if (name.endsWith(VaccinationCardPhotoStorage.storedExtension)) {
    return VaccinationCardPhotoStorageEntryKind.stored;
  }
  return VaccinationCardPhotoStorageEntryKind.other;
}

/// Marker/base class for storage exceptions so internal rethrows stay
/// predictable. Specific exceptions implement this interface.
abstract interface class VaccinationCardPhotoException implements Exception {}

/// The selected source file is missing or could not be read.
class VaccinationCardPhotoUnreadableException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoUnreadableException();

  @override
  String toString() => 'VaccinationCardPhotoUnreadableException';
}

/// The selected source file is empty.
class VaccinationCardPhotoEmptyException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoEmptyException();

  @override
  String toString() => 'VaccinationCardPhotoEmptyException';
}

/// The selected image exceeds the maximum size allowed for one stored photo.
class VaccinationCardPhotoTooLargeException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoTooLargeException(this.maxBytes);

  final int maxBytes;

  @override
  String toString() =>
      'VaccinationCardPhotoTooLargeException(maxBytes: $maxBytes)';
}

/// The selected file is not a supported image format.
class VaccinationCardPhotoUnsupportedFormatException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoUnsupportedFormatException();

  @override
  String toString() => 'VaccinationCardPhotoUnsupportedFormatException';
}

/// The selected file is truncated, corrupted, or could not be decoded.
class VaccinationCardPhotoCorruptedException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoCorruptedException();

  @override
  String toString() => 'VaccinationCardPhotoCorruptedException';
}

/// The image dimensions are invalid or exceed safe local-processing limits.
class VaccinationCardPhotoInvalidDimensionsException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoInvalidDimensionsException();

  @override
  String toString() => 'VaccinationCardPhotoInvalidDimensionsException';
}

/// A stored path is relative, empty, outside the dedicated root, or has an
/// unexpected shape.
class VaccinationCardPhotoInvalidPathException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoInvalidPathException();

  @override
  String toString() => 'VaccinationCardPhotoInvalidPathException';
}

/// Writing, validating, or finalizing a private photo failed.
class VaccinationCardPhotoStorageFailureException
    implements VaccinationCardPhotoException {
  const VaccinationCardPhotoStorageFailureException();

  @override
  String toString() => 'VaccinationCardPhotoStorageFailureException';
}
