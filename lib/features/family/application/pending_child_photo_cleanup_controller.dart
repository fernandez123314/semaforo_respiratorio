import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'child_deletion_outcome.dart';

/// Session-scoped registry of child profiles whose database deletion committed
/// while vaccination-card photo cleanup remained pending.
///
/// Entries always retain the deleted child id and the attachment paths captured
/// before the database cascade. Startup reconciliation remains the crash-safe
/// fallback if the app closes before an explicit retry completes.
class PendingChildPhotoCleanupController
    extends Notifier<List<PendingChildPhotoCleanup>> {
  @override
  List<PendingChildPhotoCleanup> build() => const <PendingChildPhotoCleanup>[];

  PendingChildPhotoCleanup? forChild(int childId) {
    for (final PendingChildPhotoCleanup pending in state) {
      if (pending.childId == childId) {
        return pending;
      }
    }
    return null;
  }

  void markPending(PendingChildPhotoCleanup pending) {
    state = List<PendingChildPhotoCleanup>.unmodifiable(
      <PendingChildPhotoCleanup>[
        ...state.where(
          (PendingChildPhotoCleanup entry) => entry.childId != pending.childId,
        ),
        pending,
      ],
    );
  }

  void resolve(int childId) {
    state = List<PendingChildPhotoCleanup>.unmodifiable(
      state.where((PendingChildPhotoCleanup entry) => entry.childId != childId),
    );
  }
}

final NotifierProvider<
  PendingChildPhotoCleanupController,
  List<PendingChildPhotoCleanup>
>
pendingChildPhotoCleanupProvider =
    NotifierProvider<
      PendingChildPhotoCleanupController,
      List<PendingChildPhotoCleanup>
    >(PendingChildPhotoCleanupController.new);
