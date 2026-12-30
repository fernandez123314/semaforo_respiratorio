import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Best-effort cleanup for temporary copies created by `image_picker`.
///
/// Only regular files located strictly inside the app's temporary directory
/// are deleted. Paths outside that directory (for example user originals in
/// external storage or the gallery) and symbolic links are never touched.
/// Cleanup never throws so it cannot compromise a committed attachment or
/// mask a typed import failure.
class VaccinationCardPhotoPickerTempCleanup {
  VaccinationCardPhotoPickerTempCleanup({
    Future<Directory> Function()? temporaryDirectoryProvider,
    bool? enabled,
  }) : _temporaryDirectoryProvider =
           temporaryDirectoryProvider ?? getTemporaryDirectory,
       _enabled =
           enabled ??
           (temporaryDirectoryProvider != null || _defaultMobileEnabled());

  final Future<Directory> Function() _temporaryDirectoryProvider;
  final bool _enabled;

  static bool _defaultMobileEnabled() {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> deleteTemporaryFile(String filePath) async {
    try {
      if (!_enabled || filePath.trim().isEmpty || filePath.contains('\u0000')) {
        return;
      }

      final Directory temporaryDirectory = await _temporaryDirectoryProvider();
      final String rootPath = p.normalize(p.absolute(temporaryDirectory.path));
      final String normalizedPath = p.normalize(p.absolute(filePath));
      if (p.equals(rootPath, normalizedPath) ||
          !p.isWithin(rootPath, normalizedPath)) {
        return;
      }

      final FileSystemEntityType type = await FileSystemEntity.type(
        normalizedPath,
        followLinks: false,
      );
      if (type == FileSystemEntityType.notFound) {
        return;
      }
      if (type != FileSystemEntityType.file) {
        return;
      }

      final String resolvedRoot = await Directory(rootPath)
          .resolveSymbolicLinks();
      final String resolvedFile = await File(normalizedPath)
          .resolveSymbolicLinks();
      if (!p.isWithin(resolvedRoot, resolvedFile)) {
        return;
      }

      try {
        await File(normalizedPath).delete();
      } on FileSystemException {
        if (await FileSystemEntity.type(normalizedPath, followLinks: false) !=
            FileSystemEntityType.notFound) {
          return;
        }
      }
      await _removeEmptyOwnedParent(
        normalizedPath: normalizedPath,
        rootPath: rootPath,
        resolvedRoot: resolvedRoot,
      );
    } catch (_) {
      // Cleanup is best effort and must never affect stored attachments.
    }
  }

  /// Reports whether [filePath] still has a pending app-owned temporary file.
  ///
  /// Returns `false` when cleanup is disabled, the path is invalid or outside
  /// the app temporary directory, the file is missing/already removed, or the
  /// entry is not a regular file. Symbolic-link escapes are treated as
  /// unrelated and therefore not pending.
  ///
  /// If the temporary directory itself cannot be inspected while cleanup is
  /// enabled, this conservatively returns `true` because removal cannot be
  /// confirmed. It never throws and never mutates the filesystem.
  Future<bool> hasRemainingTemporaryFile(String filePath) async {
    if (!_enabled || filePath.trim().isEmpty || filePath.contains('\u0000')) {
      return false;
    }

    final String rootPath;
    try {
      final Directory temporaryDirectory = await _temporaryDirectoryProvider();
      rootPath = p.normalize(p.absolute(temporaryDirectory.path));
    } catch (_) {
      // Cleanup is enabled but ownership/removal cannot be inspected. Report
      // the cleanup as pending conservatively without touching any file.
      return true;
    }

    String normalizedPath;
    try {
      normalizedPath = p.normalize(p.absolute(filePath));
    } catch (_) {
      return false;
    }
    if (p.equals(rootPath, normalizedPath) ||
        !p.isWithin(rootPath, normalizedPath)) {
      return false;
    }

    try {
      final FileSystemEntityType type = await FileSystemEntity.type(
        normalizedPath,
        followLinks: false,
      );
      if (type == FileSystemEntityType.notFound) {
        return false;
      }
      if (type != FileSystemEntityType.file) {
        return false;
      }

      final String resolvedRoot = await Directory(rootPath)
          .resolveSymbolicLinks();
      final String resolvedFile = await File(normalizedPath)
          .resolveSymbolicLinks();
      return p.isWithin(resolvedRoot, resolvedFile);
    } on FileSystemException {
      try {
        final FileSystemEntityType type = await FileSystemEntity.type(
          normalizedPath,
          followLinks: false,
        );
        if (type == FileSystemEntityType.notFound ||
            type != FileSystemEntityType.file) {
          return false;
        }
        return true;
      } catch (_) {
        return true;
      }
    } catch (_) {
      return true;
    }
  }

  Future<void> _removeEmptyOwnedParent({
    required String normalizedPath,
    required String rootPath,
    required String resolvedRoot,
  }) async {
    final String parentPath = p.dirname(normalizedPath);
    if (p.equals(parentPath, rootPath) ||
        !p.isWithin(rootPath, parentPath) ||
        !p.equals(p.dirname(parentPath), rootPath)) {
      return;
    }

    final FileSystemEntityType parentType = await FileSystemEntity.type(
      parentPath,
      followLinks: false,
    );
    if (parentType != FileSystemEntityType.directory) {
      return;
    }

    final String resolvedParent = await Directory(parentPath)
        .resolveSymbolicLinks();
    if (!p.isWithin(resolvedRoot, resolvedParent)) {
      return;
    }

    final List<FileSystemEntity> entries = await Directory(parentPath)
        .list(followLinks: false)
        .toList();
    if (entries.isEmpty) {
      await Directory(parentPath).delete();
    }
  }
}
