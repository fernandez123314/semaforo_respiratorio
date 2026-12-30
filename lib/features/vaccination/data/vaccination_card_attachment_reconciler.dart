import 'package:path/path.dart' as p;

import '../../../core/database/app_database.dart';
import 'models/vaccination_card_attachment.dart';
import 'vaccination_card_attachment_coordinator.dart';
import 'vaccination_card_attachment_repository.dart';
import 'vaccination_card_photo_storage.dart';

/// Result of one startup/crash reconciliation pass.
///
/// Diagnostics never contain image bytes, full private paths, or temporary
/// picker paths. Missing files are reported with database identifiers only.
class VaccinationCardReconciliationReport {
  VaccinationCardReconciliationReport({
    required this.completed,
    required this.temporaryFilesRemoved,
    required this.quarantinedFilesRestored,
    required this.quarantinedFilesPurged,
    required this.orphanFilesRemoved,
    required this.orphanChildDirectoriesRemoved,
    required this.skippedEntryCount,
    required List<VaccinationCardReconciliationMissingFile> missingFiles,
    required List<VaccinationCardReconciliationIssue> issues,
  }) : missingFiles =
           List<VaccinationCardReconciliationMissingFile>.unmodifiable(
             missingFiles,
           ),
       issues = List<VaccinationCardReconciliationIssue>.unmodifiable(issues);

  final bool completed;
  final int temporaryFilesRemoved;
  final int quarantinedFilesRestored;
  final int quarantinedFilesPurged;
  final int orphanFilesRemoved;
  final int orphanChildDirectoriesRemoved;
  final int skippedEntryCount;
  final List<VaccinationCardReconciliationMissingFile> missingFiles;
  final List<VaccinationCardReconciliationIssue> issues;

  bool get hasIssues => issues.isNotEmpty || missingFiles.isNotEmpty;

  bool get hasChanges =>
      temporaryFilesRemoved > 0 ||
      quarantinedFilesRestored > 0 ||
      quarantinedFilesPurged > 0 ||
      orphanFilesRemoved > 0 ||
      orphanChildDirectoriesRemoved > 0;
}

/// One attachment row whose stored file could not be found.
///
/// The row and its audit events are preserved for explicit review.
class VaccinationCardReconciliationMissingFile {
  const VaccinationCardReconciliationMissingFile({
    required this.attachmentId,
    required this.childId,
  });

  final int attachmentId;
  final int childId;

  @override
  String toString() =>
      'VaccinationCardReconciliationMissingFile('
      'attachmentId: $attachmentId, childId: $childId)';
}

enum VaccinationCardReconciliationIssueKind {
  storageScan,
  databaseRead,
  temporaryCleanup,
  quarantineRestore,
  quarantinePurge,
  orphanFileCleanup,
  orphanDirectoryCleanup,
  childExistenceCheck,
  unsupportedEntry,
  invalidStoredPath,
  unexpected,
}

/// Safe internal issue marker. It intentionally omits filesystem paths.
class VaccinationCardReconciliationIssue {
  const VaccinationCardReconciliationIssue({
    required this.kind,
    this.childId,
    this.attachmentId,
    this.cause,
  });

  final VaccinationCardReconciliationIssueKind kind;
  final int? childId;
  final int? attachmentId;
  final Object? cause;

  @override
  String toString() {
    final StringBuffer buffer = StringBuffer(
      'VaccinationCardReconciliationIssue(kind: ${kind.name}',
    );
    if (childId != null) {
      buffer.write(', childId: $childId');
    }
    if (attachmentId != null) {
      buffer.write(', attachmentId: $attachmentId');
    }
    buffer.write(')');
    return buffer.toString();
  }
}

/// Startup and crash recovery for vaccination-card attachment files.
///
/// Only `vaccination_card_photos/` is inspected. The reconciler never follows
/// symbolic links, never touches `child_photos/`, and never deletes or edits
/// attachment database rows or audit events. Calls never overlap: a second
/// call while a pass is running returns the same in-flight result. Each pass
/// runs exclusively through the shared [VaccinationCardAttachmentCoordinator],
/// so attachment imports, deletions, and child deletions cannot interleave
/// between its storage scan and database row inspection.
class VaccinationCardAttachmentReconciler {
  VaccinationCardAttachmentReconciler({
    required AppDatabase database,
    required VaccinationCardPhotoStorage storage,
    VaccinationCardAttachmentRepository? repository,
    VaccinationCardAttachmentCoordinator? coordinator,
  }) : this._(
         storage,
         repository ?? VaccinationCardAttachmentRepository(database),
         coordinator ?? VaccinationCardAttachmentCoordinator(),
       );

  VaccinationCardAttachmentReconciler._(
    this._storage,
    this._repository,
    this._coordinator,
  );

  final VaccinationCardPhotoStorage _storage;
  final VaccinationCardAttachmentRepository _repository;
  final VaccinationCardAttachmentCoordinator _coordinator;
  Future<VaccinationCardReconciliationReport>? _inFlight;

  Future<VaccinationCardReconciliationReport> reconcile() {
    final Future<VaccinationCardReconciliationReport>? existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    late final Future<VaccinationCardReconciliationReport> tracked;
    tracked = _coordinator.runReconciliation(_run).whenComplete(() {
      if (identical(_inFlight, tracked)) {
        _inFlight = null;
      }
    });
    _inFlight = tracked;
    return tracked;
  }

  Future<VaccinationCardReconciliationReport> _run() async {
    final _ReportBuilder builder = _ReportBuilder();
    try {
      final VaccinationCardPhotoStorageInventory inventory;
      try {
        inventory = await _storage.inspectStorage();
      } catch (error) {
        builder.addIssue(
          VaccinationCardReconciliationIssueKind.storageScan,
          cause: error,
        );
        return builder.build(completed: false);
      }
      builder.skippedEntryCount = inventory.skippedEntryCount;

      final List<VaccinationCardAttachment> rows;
      try {
        rows = await _repository.listAllAttachmentsForReconciliation();
      } catch (error) {
        builder.addIssue(
          VaccinationCardReconciliationIssueKind.databaseRead,
          cause: error,
        );
        return builder.build(completed: false);
      }

      final Map<String, List<VaccinationCardAttachment>> rowsByPath =
          <String, List<VaccinationCardAttachment>>{};
      final Set<int> childIdsWithRows = <int>{};
      for (final VaccinationCardAttachment row in rows) {
        final String normalized = p.normalize(row.filePath);
        rowsByPath
            .putIfAbsent(normalized, () => <VaccinationCardAttachment>[])
            .add(row);
        childIdsWithRows.add(row.childId);
      }

      final Set<String> knownFilePaths = <String>{};
      for (final VaccinationCardPhotoStorageEntry entry in inventory.entries) {
        switch (entry.kind) {
          case VaccinationCardPhotoStorageEntryKind.temporary:
            try {
              await _storage.deleteTemporaryFile(
                childId: entry.childId,
                filePath: entry.path,
              );
              builder.temporaryFilesRemoved++;
            } catch (error) {
              builder.addIssue(
                VaccinationCardReconciliationIssueKind.temporaryCleanup,
                childId: entry.childId,
                cause: error,
              );
            }
          case VaccinationCardPhotoStorageEntryKind.deleting:
            final String? originalPath = entry.originalPath;
            if (originalPath == null) {
              builder.addIssue(
                VaccinationCardReconciliationIssueKind.invalidStoredPath,
                childId: entry.childId,
                cause: const VaccinationCardPhotoInvalidPathException(),
              );
              continue;
            }
            final String normalizedOriginal = p.normalize(originalPath);
            knownFilePaths.add(normalizedOriginal);
            final List<VaccinationCardAttachment>? references =
                rowsByPath[normalizedOriginal];
            final bool hasMatchingReference =
                references != null &&
                references.any(
                  (VaccinationCardAttachment row) =>
                      row.childId == entry.childId,
                );
            final bool hasConflictingReference =
                references != null &&
                references.any(
                  (VaccinationCardAttachment row) =>
                      row.childId != entry.childId,
                );

            if (hasConflictingReference) {
              builder.addIssue(
                VaccinationCardReconciliationIssueKind.invalidStoredPath,
                childId: entry.childId,
                attachmentId: references.first.id,
                cause: const VaccinationCardPhotoInvalidPathException(),
              );
              continue;
            }

            if (hasMatchingReference) {
              try {
                await _storage.restoreQuarantinedFile(
                  childId: entry.childId,
                  filePath: originalPath,
                );
                builder.quarantinedFilesRestored++;
              } catch (error) {
                builder.addIssue(
                  VaccinationCardReconciliationIssueKind.quarantineRestore,
                  childId: entry.childId,
                  attachmentId: references.first.id,
                  cause: error,
                );
              }
            } else {
              try {
                await _storage.purgeQuarantinedFile(
                  childId: entry.childId,
                  filePath: originalPath,
                );
                builder.quarantinedFilesPurged++;
              } catch (error) {
                builder.addIssue(
                  VaccinationCardReconciliationIssueKind.quarantinePurge,
                  childId: entry.childId,
                  cause: error,
                );
              }
            }
          case VaccinationCardPhotoStorageEntryKind.stored:
            final String normalized = p.normalize(entry.path);
            knownFilePaths.add(normalized);
            final List<VaccinationCardAttachment>? references =
                rowsByPath[normalized];
            final bool hasMatchingReference =
                references != null &&
                references.any(
                  (VaccinationCardAttachment row) =>
                      row.childId == entry.childId,
                );
            final bool hasConflictingReference =
                references != null &&
                references.any(
                  (VaccinationCardAttachment row) =>
                      row.childId != entry.childId,
                );

            if (hasConflictingReference) {
              builder.addIssue(
                VaccinationCardReconciliationIssueKind.invalidStoredPath,
                childId: entry.childId,
                attachmentId: references.first.id,
                cause: const VaccinationCardPhotoInvalidPathException(),
              );
              continue;
            }
            if (hasMatchingReference) {
              continue;
            }
            try {
              await _storage.deleteIfExists(entry.path);
              builder.orphanFilesRemoved++;
            } catch (error) {
              builder.addIssue(
                VaccinationCardReconciliationIssueKind.orphanFileCleanup,
                childId: entry.childId,
                cause: error,
              );
            }
          case VaccinationCardPhotoStorageEntryKind.other:
            builder.addIssue(
              VaccinationCardReconciliationIssueKind.unsupportedEntry,
              childId: entry.childId,
              cause: StateError(
                'Unsupported file in vaccination-card storage.',
              ),
            );
        }
      }

      for (final VaccinationCardAttachment row in rows) {
        final String normalized = p.normalize(row.filePath);
        if (!knownFilePaths.contains(normalized)) {
          builder.missingFiles.add(
            VaccinationCardReconciliationMissingFile(
              attachmentId: row.id,
              childId: row.childId,
            ),
          );
        }
      }

      for (final int childId in inventory.childDirectoryIds) {
        if (childIdsWithRows.contains(childId)) {
          continue;
        }
        bool childExists;
        try {
          childExists = await _repository.childExists(childId);
        } catch (error) {
          builder.addIssue(
            VaccinationCardReconciliationIssueKind.childExistenceCheck,
            childId: childId,
            cause: error,
          );
          continue;
        }
        if (childExists) {
          continue;
        }
        try {
          await _storage.deleteChildDirectory(childId);
          builder.orphanChildDirectoriesRemoved++;
        } catch (error) {
          builder.addIssue(
            VaccinationCardReconciliationIssueKind.orphanDirectoryCleanup,
            childId: childId,
            cause: error,
          );
        }
      }
    } catch (error) {
      builder.addIssue(
        VaccinationCardReconciliationIssueKind.unexpected,
        cause: error,
      );
      return builder.build(completed: false);
    }
    return builder.build(completed: true);
  }
}

class _ReportBuilder {
  int temporaryFilesRemoved = 0;
  int quarantinedFilesRestored = 0;
  int quarantinedFilesPurged = 0;
  int orphanFilesRemoved = 0;
  int orphanChildDirectoriesRemoved = 0;
  int skippedEntryCount = 0;
  final List<VaccinationCardReconciliationMissingFile> missingFiles =
      <VaccinationCardReconciliationMissingFile>[];
  final List<VaccinationCardReconciliationIssue> issues =
      <VaccinationCardReconciliationIssue>[];

  void addIssue(
    VaccinationCardReconciliationIssueKind kind, {
    int? childId,
    int? attachmentId,
    Object? cause,
  }) {
    issues.add(
      VaccinationCardReconciliationIssue(
        kind: kind,
        childId: childId,
        attachmentId: attachmentId,
        cause: cause,
      ),
    );
  }

  VaccinationCardReconciliationReport build({required bool completed}) {
    return VaccinationCardReconciliationReport(
      completed: completed,
      temporaryFilesRemoved: temporaryFilesRemoved,
      quarantinedFilesRestored: quarantinedFilesRestored,
      quarantinedFilesPurged: quarantinedFilesPurged,
      orphanFilesRemoved: orphanFilesRemoved,
      orphanChildDirectoriesRemoved: orphanChildDirectoriesRemoved,
      skippedEntryCount: skippedEntryCount,
      missingFiles: missingFiles,
      issues: issues,
    );
  }
}
