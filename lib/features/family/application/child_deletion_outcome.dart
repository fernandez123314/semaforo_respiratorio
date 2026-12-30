import 'package:flutter/foundation.dart';

/// Typed outcome of one child-profile deletion attempt.
enum ChildDeletionStatus {
  /// The database deletion committed and all vaccination-card photo cleanup
  /// finished.
  deleted,

  /// The database deletion committed, but physical cleanup of vaccination-card
  /// photos for the deleted child is still pending and can be retried.
  deletedCleanupPending,

  /// The deletion failed before the database transaction committed. The child
  /// profile and all of its files remain untouched.
  failed,
}

/// Result returned by `FamilyController.deleteChild`.
@immutable
class ChildDeletionResult {
  const ChildDeletionResult._({
    required this.status,
    required this.childId,
    this.pendingPhotoCleanup,
    this.cause,
  });

  const ChildDeletionResult.deleted({required int childId})
    : this._(status: ChildDeletionStatus.deleted, childId: childId);

  const ChildDeletionResult.cleanupPending({
    required int childId,
    required PendingChildPhotoCleanup pendingPhotoCleanup,
    Object? cause,
  }) : this._(
         status: ChildDeletionStatus.deletedCleanupPending,
         childId: childId,
         pendingPhotoCleanup: pendingPhotoCleanup,
         cause: cause,
       );

  const ChildDeletionResult.failed({required int childId, Object? cause})
    : this._(
        status: ChildDeletionStatus.failed,
        childId: childId,
        cause: cause,
      );

  final ChildDeletionStatus status;
  final int childId;
  final PendingChildPhotoCleanup? pendingPhotoCleanup;
  final Object? cause;

  bool get isDeleted =>
      status == ChildDeletionStatus.deleted ||
      status == ChildDeletionStatus.deletedCleanupPending;

  bool get isCleanupPending =>
      status == ChildDeletionStatus.deletedCleanupPending;

  bool get isFailed => status == ChildDeletionStatus.failed;

  @override
  String toString() =>
      'ChildDeletionResult(status: ${status.name}, childId: $childId)';
}

/// Pending vaccination-card cleanup captured when the child profile was
/// deleted. Only the deleted [childId] and the attachment paths captured
/// before the database cascade may be used for a retry.
///
/// The captured [attachmentPaths] are diagnostic metadata only. Physical
/// cleanup always targets the deleted child's dedicated
/// `vaccination_card_photos/child_<id>/` directory through the existing
/// cleanup service; individual paths are never deleted directly.
@immutable
class PendingChildPhotoCleanup {
  PendingChildPhotoCleanup({
    required this.childId,
    required Iterable<String> attachmentPaths,
  }) : attachmentPaths = List<String>.unmodifiable(attachmentPaths);

  final int childId;
  final List<String> attachmentPaths;

  @override
  String toString() =>
      'PendingChildPhotoCleanup(childId: $childId, '
      'attachmentCount: ${attachmentPaths.length})';
}

/// Outcome of an explicit retry for pending child photo cleanup.
enum ChildPhotoCleanupRetryStatus {
  /// Cleanup finished and the pending entry was removed.
  completed,

  /// Cleanup remains pending because of a storage or consistency failure.
  pending,

  /// No pending cleanup exists for the requested child.
  notPending,
}

@immutable
class ChildPhotoCleanupRetryResult {
  const ChildPhotoCleanupRetryResult._({
    required this.status,
    required this.childId,
    this.cause,
  });

  const ChildPhotoCleanupRetryResult.completed({required int childId})
    : this._(status: ChildPhotoCleanupRetryStatus.completed, childId: childId);

  const ChildPhotoCleanupRetryResult.pending({
    required int childId,
    Object? cause,
  }) : this._(
         status: ChildPhotoCleanupRetryStatus.pending,
         childId: childId,
         cause: cause,
       );

  const ChildPhotoCleanupRetryResult.notPending({required int childId})
    : this._(status: ChildPhotoCleanupRetryStatus.notPending, childId: childId);

  final ChildPhotoCleanupRetryStatus status;
  final int childId;
  final Object? cause;

  bool get isCompleted => status == ChildPhotoCleanupRetryStatus.completed;
  bool get isPending => status == ChildPhotoCleanupRetryStatus.pending;
  bool get hasPendingCleanup =>
      status != ChildPhotoCleanupRetryStatus.notPending;

  @override
  String toString() =>
      'ChildPhotoCleanupRetryResult(status: ${status.name}, '
      'childId: $childId)';
}
