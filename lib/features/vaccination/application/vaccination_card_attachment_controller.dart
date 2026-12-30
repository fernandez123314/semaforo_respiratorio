import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/app_settings_controller.dart';
import '../../../core/services/preferences_service.dart';
import '../../family/application/family_controller.dart';
import '../../family/application/family_state.dart';
import '../data/models/vaccination_card_attachment.dart';
import '../data/vaccination_card_attachment_coordinator.dart';
import '../data/vaccination_card_attachment_repository.dart';
import '../data/vaccination_card_photo_picker.dart';
import '../data/vaccination_card_photo_picker_temp_cleanup.dart';
import '../data/vaccination_card_photo_storage.dart';
import 'vaccination_card_attachment_providers.dart';

final Provider<VaccinationCardAttachmentController>
vaccinationCardAttachmentControllerProvider =
    Provider<VaccinationCardAttachmentController>((ref) {
      return VaccinationCardAttachmentController(ref);
    });

enum VaccinationCardAttachmentAddStatus {
  success,
  cancelled,
  capacityReached,
  validationFailure,
  unexpectedFailure,
}

enum VaccinationCardAttachmentAddFailureKind {
  validation,
  capacity,
  storage,
  database,
  picker,
  childNotFound,
  noActiveChild,
  unexpected,
}

/// One non-fatal failure from a picker/storage/database step. It never embeds
/// temporary picker paths or full private storage paths in its text.
class VaccinationCardAttachmentAddFailure {
  const VaccinationCardAttachmentAddFailure({required this.kind, this.cause});

  final VaccinationCardAttachmentAddFailureKind kind;
  final Object? cause;

  @override
  String toString() =>
      'VaccinationCardAttachmentAddFailure(kind: ${kind.name})';
}

enum VaccinationCardAttachmentCleanupKind {
  temporaryPickerFile,
  copiedStorageFile,
}

/// Cleanup work that remains after an import attempt because an
/// application-owned file could not be confirmed removed.
///
/// Diagnostics intentionally omit filesystem paths.
class VaccinationCardAttachmentCleanupPending {
  const VaccinationCardAttachmentCleanupPending({
    required this.kind,
    this.cause,
  });

  final VaccinationCardAttachmentCleanupKind kind;
  final Object? cause;

  @override
  String toString() =>
      'VaccinationCardAttachmentCleanupPending(kind: ${kind.name})';
}

/// Typed result for one camera or gallery attachment attempt.
///
/// For a selected photo operation, each selected input contributes exactly one
/// primary outcome: either one entry in [added] or one entry in [failures].
/// [inputCount] is the number of selected input photos processed. Operation
/// failures that occur before any photo is selected (active child, capacity
/// read, or picker failure) carry a single failure entry with [inputCount] `0`.
///
/// Cleanup work that remains is tracked separately in [pendingCleanup] and
/// never adds extra failure entries or replaces the original typed outcome.
class VaccinationCardAttachmentAddResult {
  VaccinationCardAttachmentAddResult({
    required this.status,
    required List<VaccinationCardAttachment> added,
    required List<VaccinationCardAttachmentAddFailure> failures,
    int? inputCount,
    List<VaccinationCardAttachmentCleanupPending> pendingCleanup =
        const <VaccinationCardAttachmentCleanupPending>[],
  }) : assert(inputCount == null || inputCount >= 0),
       assert(inputCount == null || inputCount >= added.length),
       inputCount = inputCount ?? (added.length + failures.length),
       added = List<VaccinationCardAttachment>.unmodifiable(added),
       failures = List<VaccinationCardAttachmentAddFailure>.unmodifiable(
         failures,
       ),
       pendingCleanup =
           List<VaccinationCardAttachmentCleanupPending>.unmodifiable(
             pendingCleanup,
           );

  final VaccinationCardAttachmentAddStatus status;
  final List<VaccinationCardAttachment> added;
  final List<VaccinationCardAttachmentAddFailure> failures;

  /// Number of selected input photos processed by this attempt.
  final int inputCount;

  /// Actual application-owned files confirmed to remain after cleanup.
  final List<VaccinationCardAttachmentCleanupPending> pendingCleanup;

  bool get isSuccess => status == VaccinationCardAttachmentAddStatus.success;
  bool get isCancelled =>
      status == VaccinationCardAttachmentAddStatus.cancelled;
  bool get isCapacityReached =>
      status == VaccinationCardAttachmentAddStatus.capacityReached;
  bool get hasPartialFailures => isSuccess && failures.isNotEmpty;
  bool get hasPendingCleanup => pendingCleanup.isNotEmpty;
  int get pendingCleanupCount => pendingCleanup.length;
  int get succeededCount => added.length;
  int get failedCount => failures.length;

  VaccinationCardAttachmentAddResult withAdditionalPendingCleanup(
    List<VaccinationCardAttachmentCleanupPending> additional,
  ) {
    if (additional.isEmpty) {
      return this;
    }
    return VaccinationCardAttachmentAddResult(
      status: status,
      added: added,
      failures: failures,
      inputCount: inputCount,
      pendingCleanup: <VaccinationCardAttachmentCleanupPending>[
        ...pendingCleanup,
        ...additional,
      ],
    );
  }
}

enum VaccinationCardAttachmentDeleteStatus {
  deleted,
  deletedCleanupPending,
  notFound,
  ownershipMismatch,
  invalidStoragePath,
  storageFailure,
  databaseFailure,
  databaseFailureRecoveryPending,
  unexpectedFailure,
}

/// Typed result for safe attachment deletion.
class VaccinationCardAttachmentDeleteResult {
  const VaccinationCardAttachmentDeleteResult({
    required this.status,
    required this.attachmentId,
    required this.childId,
    this.cause,
  });

  final VaccinationCardAttachmentDeleteStatus status;
  final int attachmentId;
  final int childId;
  final Object? cause;

  bool get isDeleted =>
      status == VaccinationCardAttachmentDeleteStatus.deleted ||
      status == VaccinationCardAttachmentDeleteStatus.deletedCleanupPending;

  bool get isFullyDeleted =>
      status == VaccinationCardAttachmentDeleteStatus.deleted;

  bool get needsRecovery =>
      status ==
      VaccinationCardAttachmentDeleteStatus.databaseFailureRecoveryPending;

  @override
  String toString() =>
      'VaccinationCardAttachmentDeleteResult('
      'status: ${status.name}, attachmentId: $attachmentId, '
      'childId: $childId)';
}

/// Coordinates camera/gallery picking, repository capacity checks, private
/// storage copy, database insert/audit, and crash-safe attachment deletion.
///
/// Adding always targets the active child from [familyControllerProvider].
/// Picker/temp paths are never registered; only the private storage path is
/// written to the repository after a successful copy.
class VaccinationCardAttachmentController {
  VaccinationCardAttachmentController(this._ref);

  final Ref _ref;
  final Random _secureRandom = Random.secure();

  VaccinationCardAttachmentRepository get _repository =>
      _ref.read(vaccinationCardAttachmentRepositoryProvider);

  VaccinationCardPhotoStorage get _storage =>
      _ref.read(vaccinationCardPhotoStorageProvider);

  VaccinationCardPhotoPicker get _picker =>
      _ref.read(vaccinationCardPhotoPickerProvider);

  VaccinationCardPhotoPickerTempCleanup get _pickerTempCleanup =>
      _ref.read(vaccinationCardPhotoPickerTempCleanupProvider);

  VaccinationCardAttachmentCoordinator get _coordinator =>
      _ref.read(vaccinationCardAttachmentCoordinatorProvider);

  PreferencesService get _preferences => _ref.read(preferencesServiceProvider);

  Future<VaccinationCardAttachmentAddResult> addFromCamera() async {
    final int? childId = await _resolveActiveChildId();
    if (childId == null) {
      return _unexpectedAdd(
        const VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.noActiveChild,
        ),
      );
    }

    final _CapacityResult capacity = await _readCapacity(childId);
    if (capacity.failure != null) {
      return _unexpectedAdd(capacity.failure!);
    }
    if (capacity.remaining <= 0) {
      return _capacityAdd();
    }

    final PendingPhotoPickerContext? pickerContext = await _beginPickerContext(
      childId,
    );
    if (pickerContext == null) {
      return _unexpectedAdd(
        const VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.unexpected,
        ),
      );
    }

    final String? path;
    try {
      path = await _picker.pickFromCamera();
    } catch (error) {
      return _unexpectedAdd(_pickerFailure(error));
    } finally {
      await _clearPickerContext(pickerContext);
    }
    if (path == null) {
      return _cancelledAdd();
    }
    return _addPaths(
      childId: childId,
      paths: <String>[path],
      remaining: capacity.remaining,
    );
  }

  Future<VaccinationCardAttachmentAddResult> addFromGallery() async {
    final int? childId = await _resolveActiveChildId();
    if (childId == null) {
      return _unexpectedAdd(
        const VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.noActiveChild,
        ),
      );
    }

    final _CapacityResult capacity = await _readCapacity(childId);
    if (capacity.failure != null) {
      return _unexpectedAdd(capacity.failure!);
    }
    if (capacity.remaining <= 0) {
      return _capacityAdd();
    }

    final PendingPhotoPickerContext? pickerContext = await _beginPickerContext(
      childId,
    );
    if (pickerContext == null) {
      return _unexpectedAdd(
        const VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.unexpected,
        ),
      );
    }

    final List<String> paths;
    try {
      paths = await _picker.pickFromGallery(limit: capacity.remaining);
    } catch (error) {
      return _unexpectedAdd(_pickerFailure(error));
    } finally {
      await _clearPickerContext(pickerContext);
    }
    if (paths.isEmpty) {
      return _cancelledAdd();
    }
    return _addPaths(
      childId: childId,
      paths: paths,
      remaining: capacity.remaining,
    );
  }

  /// Adds validated recovered paths to the durable initiating child only.
  ///
  /// This entry point is used after Android lost-data recovery proved the
  /// initiating child through the persisted picker context. It never consults
  /// the active child selection and always runs inside the child's shared
  /// coordination lane so it cannot race reconciliation or child deletion.
  Future<VaccinationCardAttachmentAddResult> addRecoveredPathsForChild({
    required int childId,
    required List<String> paths,
  }) async {
    if (childId <= 0) {
      final pending = await cleanupTemporaryPickerPaths(paths);
      return VaccinationCardAttachmentAddResult(
        status: VaccinationCardAttachmentAddStatus.unexpectedFailure,
        added: const <VaccinationCardAttachment>[],
        failures: const <VaccinationCardAttachmentAddFailure>[
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.childNotFound,
          ),
        ],
        inputCount: paths.length,
        pendingCleanup: pending,
      );
    }

    late VaccinationCardAttachmentAddResult result;
    List<VaccinationCardAttachmentCleanupPending> temporaryCleanupPending =
        const <VaccinationCardAttachmentCleanupPending>[];
    try {
      result = await _coordinator.runForChild(childId, () async {
        final _CapacityResult capacity = await _readCapacity(childId);
        if (capacity.failure != null) {
          return _unexpectedAdd(capacity.failure!, inputCount: paths.length);
        }
        return _addPathsForChild(
          childId: childId,
          paths: paths,
          remaining: capacity.remaining,
        );
      });
    } finally {
      temporaryCleanupPending = await cleanupTemporaryPickerPaths(paths);
    }
    return result.withAdditionalPendingCleanup(temporaryCleanupPending);
  }

  Future<PendingPhotoPickerContext?> _beginPickerContext(int childId) async {
    try {
      final PendingPhotoPickerContext context = PendingPhotoPickerContext(
        childId: childId,
        token:
            '${DateTime.now().microsecondsSinceEpoch}_'
            '${_secureRandom.nextInt(1 << 32)}',
      );
      await _preferences.setPendingPhotoPickerContext(context);
      return context;
    } catch (_) {
      // Without a durable initiating-child context, Android lost data could
      // not be attributed safely; do not launch the picker.
      return null;
    }
  }

  Future<void> _clearPickerContext(PendingPhotoPickerContext context) async {
    try {
      final PendingPhotoPickerContext? current =
          _preferences.pendingPhotoPickerContext;
      if (current == null ||
          (current.childId == context.childId &&
              current.token == context.token)) {
        await _preferences.setPendingPhotoPickerContext(null);
      }
    } catch (_) {
      // Best-effort cleanup; a stale context cannot attach by itself.
    }
  }

  Future<int?> _resolveActiveChildId() async {
    try {
      final FamilyState state = await _ref.read(
        familyControllerProvider.future,
      );
      return state.activeChildId;
    } catch (_) {
      return null;
    }
  }

  Future<_CapacityResult> _readCapacity(int childId) async {
    try {
      final List<VaccinationCardAttachment> current = await _repository
          .listAttachments(childId);
      final int remaining =
          VaccinationCardAttachmentRepository.maxAttachmentsPerChild -
          current.length;
      return _CapacityResult(remaining: remaining < 0 ? 0 : remaining);
    } on VaccinationAttachmentChildNotFoundException catch (error) {
      return _CapacityResult(
        failure: VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.childNotFound,
          cause: error,
        ),
      );
    } catch (error) {
      return _CapacityResult(
        failure: VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.database,
          cause: error,
        ),
      );
    }
  }

  Future<VaccinationCardAttachmentAddResult> _addPaths({
    required int childId,
    required List<String> paths,
    required int remaining,
  }) async {
    late VaccinationCardAttachmentAddResult result;
    List<VaccinationCardAttachmentCleanupPending> temporaryCleanupPending =
        const <VaccinationCardAttachmentCleanupPending>[];
    try {
      result = await _coordinator.runForChild(
        childId,
        () => _addPathsForChild(
          childId: childId,
          paths: paths,
          remaining: remaining,
        ),
      );
    } finally {
      temporaryCleanupPending = await _cleanupTemporaryPickerPaths(paths);
    }
    return result.withAdditionalPendingCleanup(temporaryCleanupPending);
  }

  Future<VaccinationCardAttachmentAddResult> _addPathsForChild({
    required int childId,
    required List<String> paths,
    required int remaining,
  }) async {
    final List<VaccinationCardAttachment> added = <VaccinationCardAttachment>[];
    final List<VaccinationCardAttachmentAddFailure> failures =
        <VaccinationCardAttachmentAddFailure>[];
    final List<VaccinationCardAttachmentCleanupPending> pendingCleanup =
        <VaccinationCardAttachmentCleanupPending>[];

    for (final String sourcePath in paths) {
      if (added.length >= remaining) {
        failures.add(
          const VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.capacity,
          ),
        );
        continue;
      }

      String storedPath;
      try {
        storedPath = await _storage.saveFromPath(
          childId: childId,
          sourcePath: sourcePath,
        );
      } on VaccinationCardPhotoStorageFailureException catch (error) {
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.storage,
            cause: error,
          ),
        );
        continue;
      } on VaccinationCardPhotoException catch (error) {
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.validation,
            cause: error,
          ),
        );
        continue;
      } catch (error) {
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.unexpected,
            cause: error,
          ),
        );
        continue;
      }

      try {
        final VaccinationCardAttachment created = await _repository
            .addAttachment(
              VaccinationCardAttachmentDraft(
                childId: childId,
                filePath: storedPath,
              ),
            );
        added.add(created);
      } on VaccinationAttachmentLimitException catch (error) {
        final pending = await _cleanupCopiedFile(storedPath);
        if (pending != null) {
          pendingCleanup.add(pending);
        }
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.capacity,
            cause: error,
          ),
        );
      } on VaccinationAttachmentChildNotFoundException catch (error) {
        final pending = await _cleanupCopiedFile(storedPath);
        if (pending != null) {
          pendingCleanup.add(pending);
        }
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.childNotFound,
            cause: error,
          ),
        );
      } on DuplicateVaccinationAttachmentException catch (error) {
        // The existing attachment references this stored path, so it is not an
        // orphaned copy and must never be deleted.
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.database,
            cause: error,
          ),
        );
      } catch (error) {
        final pending = await _cleanupCopiedFile(storedPath);
        if (pending != null) {
          pendingCleanup.add(pending);
        }
        failures.add(
          VaccinationCardAttachmentAddFailure(
            kind: VaccinationCardAttachmentAddFailureKind.database,
            cause: error,
          ),
        );
      }
    }

    if (added.isNotEmpty) {
      _invalidate(childId);
      return VaccinationCardAttachmentAddResult(
        status: VaccinationCardAttachmentAddStatus.success,
        added: added,
        failures: failures,
        inputCount: paths.length,
        pendingCleanup: pendingCleanup,
      );
    }
    if (failures.isEmpty) {
      return _cancelledAdd();
    }
    return _resultForFailures(
      failures,
      inputCount: paths.length,
      pendingCleanup: pendingCleanup,
    );
  }

  Future<VaccinationCardAttachmentCleanupPending?> _cleanupCopiedFile(
    String storedPath,
  ) async {
    Object? cleanupError;
    try {
      await _storage.deleteIfExists(storedPath);
    } catch (error) {
      cleanupError = error;
    }
    if (cleanupError == null) {
      return null;
    }

    bool remains;
    try {
      remains = await _storage.exists(storedPath);
    } on VaccinationCardPhotoInvalidPathException {
      remains = false;
    } catch (_) {
      remains = true;
    }
    if (!remains) {
      return null;
    }
    return VaccinationCardAttachmentCleanupPending(
      kind: VaccinationCardAttachmentCleanupKind.copiedStorageFile,
      cause: cleanupError,
    );
  }

  /// Cleans app-owned picker temporary files for paths that could not enter
  /// the normal import pipeline (for example, lost data with no proven child).
  Future<List<VaccinationCardAttachmentCleanupPending>>
  cleanupTemporaryPickerPaths(Iterable<String> paths) {
    return _cleanupTemporaryPickerPaths(paths);
  }

  Future<List<VaccinationCardAttachmentCleanupPending>>
  _cleanupTemporaryPickerPaths(Iterable<String> paths) async {
    final List<VaccinationCardAttachmentCleanupPending> pending =
        <VaccinationCardAttachmentCleanupPending>[];
    final Set<String> handledPaths = <String>{};
    for (final String path in paths) {
      if (!handledPaths.add(path)) {
        continue;
      }

      Object? cleanupError;
      try {
        await _pickerTempCleanup.deleteTemporaryFile(path);
      } catch (error) {
        cleanupError = error;
      }

      bool remains;
      try {
        remains = await _pickerTempCleanup.hasRemainingTemporaryFile(path);
      } catch (error) {
        cleanupError ??= error;
        remains = true;
      }
      if (remains) {
        pending.add(
          VaccinationCardAttachmentCleanupPending(
            kind: VaccinationCardAttachmentCleanupKind.temporaryPickerFile,
            cause: cleanupError,
          ),
        );
      }
    }
    return pending;
  }

  VaccinationCardAttachmentAddFailure _pickerFailure(Object error) {
    return VaccinationCardAttachmentAddFailure(
      kind: error is VaccinationCardPhotoPickerException
          ? VaccinationCardAttachmentAddFailureKind.picker
          : VaccinationCardAttachmentAddFailureKind.unexpected,
      cause: error,
    );
  }

  VaccinationCardAttachmentAddResult _resultForFailures(
    List<VaccinationCardAttachmentAddFailure> failures, {
    required int inputCount,
    required List<VaccinationCardAttachmentCleanupPending> pendingCleanup,
  }) {
    final bool allCapacity = failures.every(
      (VaccinationCardAttachmentAddFailure failure) =>
          failure.kind == VaccinationCardAttachmentAddFailureKind.capacity,
    );
    if (allCapacity) {
      return VaccinationCardAttachmentAddResult(
        status: VaccinationCardAttachmentAddStatus.capacityReached,
        added: const <VaccinationCardAttachment>[],
        failures: failures,
        inputCount: inputCount,
        pendingCleanup: pendingCleanup,
      );
    }
    final bool allValidation = failures.every(
      (VaccinationCardAttachmentAddFailure failure) =>
          failure.kind == VaccinationCardAttachmentAddFailureKind.validation,
    );
    if (allValidation) {
      return VaccinationCardAttachmentAddResult(
        status: VaccinationCardAttachmentAddStatus.validationFailure,
        added: const <VaccinationCardAttachment>[],
        failures: failures,
        inputCount: inputCount,
        pendingCleanup: pendingCleanup,
      );
    }
    return VaccinationCardAttachmentAddResult(
      status: VaccinationCardAttachmentAddStatus.unexpectedFailure,
      added: const <VaccinationCardAttachment>[],
      failures: failures,
      inputCount: inputCount,
      pendingCleanup: pendingCleanup,
    );
  }

  VaccinationCardAttachmentAddResult _capacityAdd() {
    return VaccinationCardAttachmentAddResult(
      status: VaccinationCardAttachmentAddStatus.capacityReached,
      added: const <VaccinationCardAttachment>[],
      failures: const <VaccinationCardAttachmentAddFailure>[
        VaccinationCardAttachmentAddFailure(
          kind: VaccinationCardAttachmentAddFailureKind.capacity,
        ),
      ],
      inputCount: 0,
    );
  }

  VaccinationCardAttachmentAddResult _cancelledAdd() {
    return VaccinationCardAttachmentAddResult(
      status: VaccinationCardAttachmentAddStatus.cancelled,
      added: const <VaccinationCardAttachment>[],
      failures: const <VaccinationCardAttachmentAddFailure>[],
      inputCount: 0,
    );
  }

  VaccinationCardAttachmentAddResult _unexpectedAdd(
    VaccinationCardAttachmentAddFailure failure, {
    int inputCount = 0,
  }) {
    return VaccinationCardAttachmentAddResult(
      status: failure.kind == VaccinationCardAttachmentAddFailureKind.capacity
          ? VaccinationCardAttachmentAddStatus.capacityReached
          : VaccinationCardAttachmentAddStatus.unexpectedFailure,
      added: const <VaccinationCardAttachment>[],
      failures: <VaccinationCardAttachmentAddFailure>[failure],
      inputCount: inputCount,
    );
  }

  /// Safely deletes one child-scoped attachment and its stored photo.
  ///
  /// Ownership and path shape are checked before any filesystem mutation. The
  /// file is renamed to a sibling `.deleting` path before the transactional
  /// database delete. If the database transaction fails, the original name is
  /// restored; if restoration itself fails, the `.deleting` file remains for
  /// startup reconciliation while the database row is still present.
  Future<VaccinationCardAttachmentDeleteResult> deleteAttachment({
    required int childId,
    required int attachmentId,
  }) {
    return _coordinator.runForChild(
      childId,
      () => _deleteAttachmentForChild(
        childId: childId,
        attachmentId: attachmentId,
      ),
    );
  }

  Future<VaccinationCardAttachmentDeleteResult> _deleteAttachmentForChild({
    required int childId,
    required int attachmentId,
  }) async {
    final VaccinationCardAttachment? attachment;
    try {
      attachment = await _repository.getAttachment(childId, attachmentId);
    } on VaccinationAttachmentChildNotFoundException catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.notFound,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    } on VaccinationAttachmentOwnershipException catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.ownershipMismatch,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    } catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.unexpectedFailure,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    }
    if (attachment == null) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.notFound,
        childId: childId,
        attachmentId: attachmentId,
      );
    }

    final String filePath = attachment.filePath;
    try {
      await _storage.validateAttachmentPath(
        childId: childId,
        filePath: filePath,
      );
    } on VaccinationCardPhotoException catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.invalidStoragePath,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    } catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.storageFailure,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    }

    bool quarantined;
    try {
      quarantined = await _storage.quarantineForDeletion(
        childId: childId,
        filePath: filePath,
      );
    } on VaccinationCardPhotoInvalidPathException catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.invalidStoragePath,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    } catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.storageFailure,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    }

    try {
      await _repository.deleteAttachment(
        childId: childId,
        attachmentId: attachmentId,
      );
    } catch (error) {
      if (quarantined) {
        try {
          await _storage.restoreQuarantinedFile(
            childId: childId,
            filePath: filePath,
          );
        } catch (restoreError) {
          return _deleteResult(
            VaccinationCardAttachmentDeleteStatus
                .databaseFailureRecoveryPending,
            childId: childId,
            attachmentId: attachmentId,
            cause: restoreError,
          );
        }
      }
      if (error is VaccinationAttachmentNotFoundException) {
        return _deleteResult(
          VaccinationCardAttachmentDeleteStatus.notFound,
          childId: childId,
          attachmentId: attachmentId,
          cause: error,
        );
      }
      if (error is VaccinationAttachmentOwnershipException) {
        return _deleteResult(
          VaccinationCardAttachmentDeleteStatus.ownershipMismatch,
          childId: childId,
          attachmentId: attachmentId,
          cause: error,
        );
      }
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.databaseFailure,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    }

    _invalidate(childId);
    if (!quarantined) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.deleted,
        childId: childId,
        attachmentId: attachmentId,
      );
    }

    try {
      await _storage.purgeQuarantinedFile(childId: childId, filePath: filePath);
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.deleted,
        childId: childId,
        attachmentId: attachmentId,
      );
    } catch (error) {
      return _deleteResult(
        VaccinationCardAttachmentDeleteStatus.deletedCleanupPending,
        childId: childId,
        attachmentId: attachmentId,
        cause: error,
      );
    }
  }

  VaccinationCardAttachmentDeleteResult _deleteResult(
    VaccinationCardAttachmentDeleteStatus status, {
    required int childId,
    required int attachmentId,
    Object? cause,
  }) {
    return VaccinationCardAttachmentDeleteResult(
      status: status,
      attachmentId: attachmentId,
      childId: childId,
      cause: cause,
    );
  }

  void _invalidate(int childId) {
    _ref.invalidate(vaccinationCardAttachmentsProvider(childId));
    _ref.invalidate(vaccinationCardAttachmentEventsProvider(childId));
  }
}

class _CapacityResult {
  const _CapacityResult({this.remaining = 0, this.failure});

  final int remaining;
  final VaccinationCardAttachmentAddFailure? failure;
}
