import '../../../core/services/preferences_service.dart';
import '../data/vaccination_card_photo_picker.dart';
import 'vaccination_card_attachment_controller.dart';

/// Primary outcome of one Android lost-data recovery pass.
enum VaccinationCardLostDataRecoveryStatus {
  /// Nothing was lost by `image_picker`.
  noLostData,

  /// Every recovered file was validated, copied, and registered.
  recovered,

  /// At least one file was recovered and at least one failed.
  partialRecovery,

  /// No file could be recovered because the child reached the 12-photo limit.
  capacityReached,

  /// No file could be recovered because the files were invalid/unsupported.
  invalidFiles,

  /// The initiating child could not be proven available, so nothing attached.
  childUnavailable,

  /// The picker reported an error or lost-data retrieval failed.
  pickerException,

  /// Storage, database, or another unexpected failure prevented recovery.
  unexpectedFailure,
}

/// Result of one lost-data recovery pass.
///
/// Cleanup pending entries are tracked separately and never replace the
/// primary outcome. Diagnostics never include temporary paths.
class VaccinationCardLostDataRecoveryResult {
  VaccinationCardLostDataRecoveryResult({
    required this.status,
    this.inputCount = 0,
    this.recoveredCount = 0,
    this.failedCount = 0,
    List<VaccinationCardAttachmentCleanupPending> pendingCleanup =
        const <VaccinationCardAttachmentCleanupPending>[],
    this.childId,
    this.cause,
  }) : assert(inputCount >= 0),
       assert(recoveredCount >= 0),
       assert(failedCount >= 0),
       pendingCleanup =
           List<VaccinationCardAttachmentCleanupPending>.unmodifiable(
             pendingCleanup,
           );

  factory VaccinationCardLostDataRecoveryResult.noLostData() {
    return VaccinationCardLostDataRecoveryResult(
      status: VaccinationCardLostDataRecoveryStatus.noLostData,
    );
  }

  final VaccinationCardLostDataRecoveryStatus status;
  final int inputCount;
  final int recoveredCount;
  final int failedCount;
  final List<VaccinationCardAttachmentCleanupPending> pendingCleanup;

  /// Initiating child id when the durable context was present and valid.
  final int? childId;

  /// Internal diagnostic; never display directly.
  final Object? cause;

  bool get hasPendingCleanup => pendingCleanup.isNotEmpty;
  int get pendingCleanupCount => pendingCleanup.length;
  bool get isNoLostData =>
      status == VaccinationCardLostDataRecoveryStatus.noLostData;
  bool get shouldNotify => !isNoLostData;

  @override
  String toString() =>
      'VaccinationCardLostDataRecoveryResult('
      'status: ${status.name}, inputCount: $inputCount, '
      'recoveredCount: $recoveredCount, failedCount: $failedCount, '
      'pendingCleanup: ${pendingCleanup.length})';
}

/// One-time, idempotent recovery of `image_picker` lost data.
///
/// Recovery always reads the durable initiating-child context that was written
/// before the picker was launched. It never falls back to the currently active
/// child. When the initiating child is missing, invalid, or deleted, temporary
/// picker files are cleaned as app-owned files only and nothing is attached.
class VaccinationCardLostDataRecovery {
  VaccinationCardLostDataRecovery({
    required VaccinationCardPhotoPicker picker,
    required VaccinationCardAttachmentController controller,
    required PreferencesService preferences,
  }) : this._(picker, controller, preferences);

  VaccinationCardLostDataRecovery._(
    this._picker,
    this._controller,
    this._preferences,
  );

  final VaccinationCardPhotoPicker _picker;
  final VaccinationCardAttachmentController _controller;
  final PreferencesService _preferences;

  Future<VaccinationCardLostDataRecoveryResult>? _inFlight;
  VaccinationCardLostDataRecoveryResult? _completed;

  /// Runs recovery once per service instance.
  ///
  /// Concurrent calls share the in-flight future and later calls return the
  /// cached result, so repeated initialization can never import duplicates.
  Future<VaccinationCardLostDataRecoveryResult> recover() {
    final VaccinationCardLostDataRecoveryResult? completed = _completed;
    if (completed != null) {
      return Future<VaccinationCardLostDataRecoveryResult>.value(completed);
    }
    final Future<VaccinationCardLostDataRecoveryResult>? existing = _inFlight;
    if (existing != null) {
      return existing;
    }

    late final Future<VaccinationCardLostDataRecoveryResult> tracked;
    tracked = _run()
        .then((result) {
          _completed = result;
          return result;
        })
        .whenComplete(() {
          if (identical(_inFlight, tracked)) {
            _inFlight = null;
          }
        });
    _inFlight = tracked;
    return tracked;
  }

  Future<VaccinationCardLostDataRecoveryResult> _run() async {
    PendingPhotoPickerContext? context;
    try {
      context = _preferences.pendingPhotoPickerContext;
    } catch (_) {
      context = null;
    }

    try {
      final VaccinationCardLostDataResponse response;
      try {
        response = await _picker.retrieveLostData();
      } catch (error) {
        return VaccinationCardLostDataRecoveryResult(
          status: VaccinationCardLostDataRecoveryStatus.pickerException,
          childId: _validContextChildId(context),
          cause: error,
        );
      }

      if (response.isEmpty) {
        return VaccinationCardLostDataRecoveryResult.noLostData();
      }

      final List<String> paths = response.paths;
      if (response.hasPluginException) {
        final List<VaccinationCardAttachmentCleanupPending> pending =
            paths.isEmpty
            ? const <VaccinationCardAttachmentCleanupPending>[]
            : await _controller.cleanupTemporaryPickerPaths(paths);
        return VaccinationCardLostDataRecoveryResult(
          status: VaccinationCardLostDataRecoveryStatus.pickerException,
          inputCount: paths.length,
          failedCount: paths.length,
          pendingCleanup: pending,
          childId: _validContextChildId(context),
          cause: response.pluginException,
        );
      }

      if (paths.isEmpty) {
        return VaccinationCardLostDataRecoveryResult.noLostData();
      }

      if (response.kind == VaccinationCardLostDataKind.video) {
        final List<VaccinationCardAttachmentCleanupPending> pending =
            await _controller.cleanupTemporaryPickerPaths(paths);
        return VaccinationCardLostDataRecoveryResult(
          status: VaccinationCardLostDataRecoveryStatus.invalidFiles,
          inputCount: paths.length,
          failedCount: paths.length,
          pendingCleanup: pending,
          childId: _validContextChildId(context),
          cause: StateError('Unsupported lost-data media kind.'),
        );
      }

      final int? childId = _validContextChildId(context);
      if (childId == null) {
        final List<VaccinationCardAttachmentCleanupPending> pending =
            await _controller.cleanupTemporaryPickerPaths(paths);
        return VaccinationCardLostDataRecoveryResult(
          status: VaccinationCardLostDataRecoveryStatus.childUnavailable,
          inputCount: paths.length,
          failedCount: paths.length,
          pendingCleanup: pending,
          cause: StateError('Missing or invalid initiating child context.'),
        );
      }

      final VaccinationCardAttachmentAddResult addResult;
      try {
        addResult = await _controller.addRecoveredPathsForChild(
          childId: childId,
          paths: paths,
        );
      } catch (error) {
        final List<VaccinationCardAttachmentCleanupPending> pending =
            await _controller.cleanupTemporaryPickerPaths(paths);
        return VaccinationCardLostDataRecoveryResult(
          status: VaccinationCardLostDataRecoveryStatus.unexpectedFailure,
          inputCount: paths.length,
          failedCount: paths.length,
          pendingCleanup: pending,
          childId: childId,
          cause: error,
        );
      }
      return _mapAddResult(
        addResult,
        childId: childId,
        totalPaths: paths.length,
      );
    } catch (error) {
      return VaccinationCardLostDataRecoveryResult(
        status: VaccinationCardLostDataRecoveryStatus.unexpectedFailure,
        childId: _validContextChildId(context),
        cause: error,
      );
    } finally {
      await _clearContextIfMatches(context);
    }
  }

  int? _validContextChildId(PendingPhotoPickerContext? context) {
    if (context == null) {
      return null;
    }
    if (context.token.trim().isEmpty || context.childId <= 0) {
      return null;
    }
    return context.childId;
  }

  VaccinationCardLostDataRecoveryResult _mapAddResult(
    VaccinationCardAttachmentAddResult addResult, {
    required int childId,
    required int totalPaths,
  }) {
    final List<VaccinationCardAttachmentCleanupPending> pending =
        addResult.pendingCleanup;
    if (addResult.added.isNotEmpty) {
      final bool hasFailures = addResult.failures.isNotEmpty;
      return VaccinationCardLostDataRecoveryResult(
        status: hasFailures
            ? VaccinationCardLostDataRecoveryStatus.partialRecovery
            : VaccinationCardLostDataRecoveryStatus.recovered,
        inputCount: totalPaths,
        recoveredCount: addResult.added.length,
        failedCount: totalPaths - addResult.added.length,
        pendingCleanup: pending,
        childId: childId,
      );
    }

    final Set<VaccinationCardAttachmentAddFailureKind> kinds = addResult
        .failures
        .map((VaccinationCardAttachmentAddFailure failure) => failure.kind)
        .toSet();
    final VaccinationCardLostDataRecoveryStatus status;
    if (kinds.contains(VaccinationCardAttachmentAddFailureKind.childNotFound)) {
      status = VaccinationCardLostDataRecoveryStatus.childUnavailable;
    } else if (kinds.length == 1 &&
        kinds.contains(VaccinationCardAttachmentAddFailureKind.capacity)) {
      status = VaccinationCardLostDataRecoveryStatus.capacityReached;
    } else if (kinds.length == 1 &&
        kinds.contains(VaccinationCardAttachmentAddFailureKind.validation)) {
      status = VaccinationCardLostDataRecoveryStatus.invalidFiles;
    } else {
      status = VaccinationCardLostDataRecoveryStatus.unexpectedFailure;
    }

    return VaccinationCardLostDataRecoveryResult(
      status: status,
      inputCount: totalPaths,
      recoveredCount: 0,
      failedCount: totalPaths,
      pendingCleanup: pending,
      childId: childId,
      cause: addResult.failures.isEmpty ? null : addResult.failures.first.cause,
    );
  }

  Future<void> _clearContextIfMatches(
    PendingPhotoPickerContext? captured,
  ) async {
    try {
      final PendingPhotoPickerContext? current =
          _preferences.pendingPhotoPickerContext;
      final bool shouldClear;
      if (captured == null) {
        // Clears malformed raw values only; leaves a newer valid launch intact.
        shouldClear = current == null;
      } else if (current == null) {
        shouldClear = true;
      } else {
        shouldClear =
            current.childId == captured.childId &&
            current.token == captured.token;
      }
      if (shouldClear) {
        await _preferences.setPendingPhotoPickerContext(null);
      }
    } catch (_) {
      // Preference cleanup is best effort and must never break startup.
    }
  }
}
