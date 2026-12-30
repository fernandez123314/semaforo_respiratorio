import 'vaccination_card_photo_storage.dart';

/// Removes one deleted child's dedicated vaccination-card photo directory.
///
/// This service is intentionally separate from the child-profile `child_photos`
/// cleanup path. It only targets `vaccination_card_photos/child_<id>/`.
///
/// Callers must run this operation inside the shared
/// `VaccinationCardAttachmentCoordinator.runForChild` lock for the same child
/// so directory cleanup cannot interleave with attachment mutations or
/// reconciliation.
class VaccinationCardChildPhotoCleanup {
  const VaccinationCardChildPhotoCleanup(this._storage);

  final VaccinationCardPhotoStorage _storage;

  Future<void> cleanupAfterChildDeletion(int childId) async {
    try {
      await _storage.deleteChildDirectory(childId);
    } on VaccinationCardChildPhotoCleanupException {
      rethrow;
    } catch (error) {
      throw VaccinationCardChildPhotoCleanupException(
        childId: childId,
        cause: error,
      );
    }
  }
}

/// Child deletion committed in the database, but vaccination-card photo
/// cleanup failed. The child folder remains recoverable and can be retried by
/// startup reconciliation or an explicit retry.
class VaccinationCardChildPhotoCleanupException implements Exception {
  const VaccinationCardChildPhotoCleanupException({
    required this.childId,
    this.cause,
  });

  final int childId;
  final Object? cause;

  @override
  String toString() =>
      'VaccinationCardChildPhotoCleanupException(childId: $childId)';
}
