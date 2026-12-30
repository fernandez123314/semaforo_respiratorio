import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/services/app_settings_controller.dart';
import '../../../core/services/photo_storage.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../vaccination/application/vaccination_card_attachment_providers.dart';
import '../../vaccination/data/models/vaccination_card_attachment.dart';
import '../../vaccination/data/vaccination_card_attachment_coordinator.dart';
import '../data/child_repository.dart';
import '../data/guardian_repository.dart';
import '../data/models/child_profile.dart';
import '../data/models/guardian.dart';
import 'child_deletion_outcome.dart';
import 'family_state.dart';
import 'pending_child_photo_cleanup_controller.dart';

final Provider<GuardianRepository> guardianRepositoryProvider =
    Provider<GuardianRepository>((ref) {
      return GuardianRepository(ref.watch(appDatabaseProvider));
    });

final Provider<ChildRepository> childRepositoryProvider =
    Provider<ChildRepository>((ref) {
      return ChildRepository(ref.watch(appDatabaseProvider));
    });

final AsyncNotifierProvider<FamilyController, FamilyState>
familyControllerProvider = AsyncNotifierProvider<FamilyController, FamilyState>(
  FamilyController.new,
);

class FamilyController extends AsyncNotifier<FamilyState> {
  @override
  Future<FamilyState> build() => _load();

  Future<FamilyState> _load() async {
    final GuardianRepository guardianRepository = ref.read(
      guardianRepositoryProvider,
    );
    final ChildRepository childRepository = ref.read(childRepositoryProvider);
    final Guardian? guardian = await guardianRepository.getGuardian();
    final List<ChildProfile> children = guardian == null
        ? const <ChildProfile>[]
        : await childRepository.listChildren(guardian.id);

    int? activeChildId = ref.read(preferencesServiceProvider).activeChildId;
    final bool storedSelectionIsValid =
        activeChildId != null &&
        children.any((ChildProfile child) => child.id == activeChildId);

    if (!storedSelectionIsValid) {
      // A safe fallback keeps the active profile usable when a child is
      // removed or the database is replaced.
      activeChildId = children.isEmpty ? null : children.first.id;
      await ref
          .read(preferencesServiceProvider)
          .setActiveChildId(activeChildId);
    }

    return FamilyState(
      guardian: guardian,
      children: children,
      activeChildId: activeChildId,
    );
  }

  Future<void> _reload() async {
    final FamilyState next = await _load();
    state = AsyncData<FamilyState>(next);
  }

  Future<void> refresh() async {
    state = const AsyncLoading<FamilyState>();
    state = await AsyncValue.guard<FamilyState>(_load);
  }

  Future<Guardian> saveGuardian({
    Guardian? existing,
    required String firstName,
    required String lastName,
  }) async {
    final GuardianRepository repository = ref.read(guardianRepositoryProvider);
    final Guardian saved;
    if (existing == null) {
      saved = await repository.createGuardian(
        GuardianDraft(firstName: firstName, lastName: lastName),
      );
    } else {
      saved = await repository.updateGuardian(
        existing.copyWith(
          firstName: firstName.trim(),
          lastName: lastName.trim(),
        ),
      );
    }

    await _reload();
    return saved;
  }

  Future<ChildProfile> saveChild({
    ChildProfile? existing,
    required String firstName,
    required String lastName,
    required DateTime dateOfBirth,
    required ChildSex sex,
    String? newPhotoSourcePath,
    bool removePhoto = false,
    double? birthWeight,
    double? birthHeight,
    String? notes,
  }) async {
    final Guardian? guardian = state.value?.guardian;
    if (guardian == null) {
      throw StateError(
        'A guardian profile is required before adding children.',
      );
    }

    final ChildRepository repository = ref.read(childRepositoryProvider);
    final PhotoStorage photoStorage = ref.read(photoStorageProvider);

    String? nextPhotoPath = existing?.photoPath;
    if (newPhotoSourcePath != null) {
      nextPhotoPath = await photoStorage.saveFromPath(newPhotoSourcePath);
    } else if (removePhoto) {
      nextPhotoPath = null;
    }

    final String? normalizedNotes = normalizeChildNotes(notes);

    try {
      final ChildProfile saved;
      if (existing == null) {
        saved = await repository.createChild(
          ChildProfileDraft(
            guardianId: guardian.id,
            firstName: firstName,
            lastName: lastName,
            dateOfBirth: AppDateUtils.dateOnly(dateOfBirth),
            sex: sex,
            photoPath: nextPhotoPath,
            birthWeight: birthWeight,
            birthHeight: birthHeight,
            notes: normalizedNotes,
          ),
        );
      } else {
        saved = await repository.updateChild(
          existing.copyWith(
            firstName: firstName.trim(),
            lastName: lastName.trim(),
            dateOfBirth: AppDateUtils.dateOnly(dateOfBirth),
            sex: sex,
            photoPath: nextPhotoPath,
            clearPhoto: nextPhotoPath == null,
            birthWeight: birthWeight,
            clearBirthWeight: birthWeight == null,
            birthHeight: birthHeight,
            clearBirthHeight: birthHeight == null,
            notes: normalizedNotes,
            clearNotes: normalizedNotes == null,
          ),
        );
      }

      final String? previousPhotoPath = existing?.photoPath;
      if (previousPhotoPath != null && previousPhotoPath != nextPhotoPath) {
        await _deletePhotoIfUnreferenced(previousPhotoPath);
      }

      await _reload();
      return saved;
    } catch (_) {
      if (newPhotoSourcePath != null &&
          nextPhotoPath != null &&
          nextPhotoPath != existing?.photoPath) {
        await photoStorage.deleteIfExists(nextPhotoPath);
      }
      rethrow;
    }
  }

  VaccinationCardAttachmentCoordinator get _attachmentCoordinator =>
      ref.read(vaccinationCardAttachmentCoordinatorProvider);

  Future<ChildDeletionResult> deleteChild(int childId) {
    return _attachmentCoordinator.runForChild(
      childId,
      () => _deleteChildForChild(childId),
    );
  }

  Future<ChildDeletionResult> _deleteChildForChild(int childId) async {
    final ChildRepository repository = ref.read(childRepositoryProvider);
    final ChildProfile? child;
    final List<VaccinationCardAttachment> cardAttachments;
    try {
      child = await repository.getChild(childId);
      // Capture only this child's vaccination-card attachment paths before the
      // database cascade. No file is touched until the database delete commits.
      cardAttachments = child == null
          ? const <VaccinationCardAttachment>[]
          : await ref
                .read(vaccinationCardAttachmentRepositoryProvider)
                .listAttachments(childId);
    } catch (error) {
      return ChildDeletionResult.failed(childId: childId, cause: error);
    }

    try {
      await repository.deleteChild(childId);
    } catch (error) {
      // The database transaction did not commit, so the child, attachment rows,
      // and all local files remain untouched.
      return ChildDeletionResult.failed(childId: childId, cause: error);
    }

    // From this point on the child deletion has committed. Refresh family state
    // immediately and never report a later filesystem cleanup failure as a
    // failed deletion.
    await _refreshAfterCommittedDeletion(childId);

    final String? photoPath = child?.photoPath;
    if (photoPath != null) {
      try {
        await _deletePhotoIfUnreferenced(photoPath);
      } catch (_) {
        // Profile-photo cleanup is best-effort after the committed delete.
      }
    }

    if (cardAttachments.isNotEmpty) {
      try {
        await ref
            .read(vaccinationCardChildPhotoCleanupProvider)
            .cleanupAfterChildDeletion(childId);
        ref.read(pendingChildPhotoCleanupProvider.notifier).resolve(childId);
      } catch (error) {
        final PendingChildPhotoCleanup pending = PendingChildPhotoCleanup(
          childId: childId,
          attachmentPaths: cardAttachments.map(
            (VaccinationCardAttachment attachment) => attachment.filePath,
          ),
        );
        ref
            .read(pendingChildPhotoCleanupProvider.notifier)
            .markPending(pending);
        return ChildDeletionResult.cleanupPending(
          childId: childId,
          pendingPhotoCleanup: pending,
          cause: error,
        );
      }
    }

    return ChildDeletionResult.deleted(childId: childId);
  }

  Future<void> _refreshAfterCommittedDeletion(int childId) async {
    try {
      await _reload();
    } catch (_) {
      final FamilyState? current = state.value;
      if (current == null) {
        return;
      }
      final List<ChildProfile> remaining = current.children
          .where((ChildProfile child) => child.id != childId)
          .toList(growable: false);
      int? nextActiveChildId = current.activeChildId;
      final bool activeIsStillValid =
          nextActiveChildId != null &&
          remaining.any((ChildProfile child) => child.id == nextActiveChildId);
      if (!activeIsStillValid) {
        nextActiveChildId = remaining.isEmpty ? null : remaining.first.id;
      }
      state = AsyncData<FamilyState>(
        FamilyState(
          guardian: current.guardian,
          children: remaining,
          activeChildId: nextActiveChildId,
        ),
      );
      try {
        await ref
            .read(preferencesServiceProvider)
            .setActiveChildId(nextActiveChildId);
      } catch (_) {
        // Best-effort preference sync; in-memory state is already safe.
      }
    }
  }

  /// Retries removal of an orphaned vaccination-card directory after the child
  /// database delete already succeeded. Refuses to act unless a pending cleanup
  /// was captured for this child and the child profile/attachment rows are gone.
  Future<ChildPhotoCleanupRetryResult> retryVaccinationCardPhotoCleanup(
    int childId,
  ) {
    return _attachmentCoordinator.runForChild(
      childId,
      () => _retryVaccinationCardPhotoCleanupForChild(childId),
    );
  }

  Future<ChildPhotoCleanupRetryResult>
  _retryVaccinationCardPhotoCleanupForChild(int childId) async {
    final PendingChildPhotoCleanupController pendingController = ref.read(
      pendingChildPhotoCleanupProvider.notifier,
    );
    final PendingChildPhotoCleanup? pending = pendingController.forChild(
      childId,
    );
    if (pending == null) {
      return ChildPhotoCleanupRetryResult.notPending(childId: childId);
    }

    try {
      final ChildProfile? child = await ref
          .read(childRepositoryProvider)
          .getChild(childId);
      if (child != null) {
        return ChildPhotoCleanupRetryResult.pending(
          childId: childId,
          cause: StateError(
            'Cannot clean up photos while the child profile exists.',
          ),
        );
      }
      final bool hasAttachments = await ref
          .read(vaccinationCardAttachmentRepositoryProvider)
          .hasAttachmentsForChild(childId);
      if (hasAttachments) {
        return ChildPhotoCleanupRetryResult.pending(
          childId: childId,
          cause: StateError(
            'Cannot clean up photos while attachment rows still exist.',
          ),
        );
      }
      await ref
          .read(vaccinationCardChildPhotoCleanupProvider)
          .cleanupAfterChildDeletion(pending.childId);
    } catch (error) {
      return ChildPhotoCleanupRetryResult.pending(
        childId: childId,
        cause: error,
      );
    }

    pendingController.resolve(childId);
    return ChildPhotoCleanupRetryResult.completed(childId: childId);
  }

  Future<void> setActiveChild(int childId) async {
    final FamilyState? current = state.value;
    if (current == null ||
        !current.children.any((ChildProfile child) => child.id == childId)) {
      return;
    }
    if (current.activeChildId == childId) {
      return;
    }

    await ref.read(preferencesServiceProvider).setActiveChildId(childId);
    state = AsyncData<FamilyState>(current.copyWith(activeChildId: childId));
  }

  Future<void> _deletePhotoIfUnreferenced(String photoPath) async {
    final bool referenced = await ref
        .read(childRepositoryProvider)
        .isPhotoReferenced(photoPath);
    if (!referenced) {
      await ref.read(photoStorageProvider).deleteIfExists(photoPath);
    }
  }
}
