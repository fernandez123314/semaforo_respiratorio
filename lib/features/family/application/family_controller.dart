import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/services/app_settings_controller.dart';
import '../../../core/services/photo_storage.dart';
import '../../../core/utils/app_date_utils.dart';
import '../data/child_repository.dart';
import '../data/guardian_repository.dart';
import '../data/models/child_profile.dart';
import '../data/models/guardian.dart';
import 'family_state.dart';

final Provider<GuardianRepository> guardianRepositoryProvider =
    Provider<GuardianRepository>((ref) {
      return GuardianRepository(ref.watch(appDatabaseProvider));
    });

final Provider<ChildRepository> childRepositoryProvider =
    Provider<ChildRepository>((ref) {
      return ChildRepository(ref.watch(appDatabaseProvider));
    });

final AsyncNotifierProvider<FamilyController, FamilyState>
familyControllerProvider =
    AsyncNotifierProvider<FamilyController, FamilyState>(
      FamilyController.new,
    );

class FamilyController extends AsyncNotifier<FamilyState> {
  @override
  Future<FamilyState> build() => _load();

  Future<FamilyState> _load() async {
    final GuardianRepository guardianRepository = ref.read(
      guardianRepositoryProvider,
    );
    final ChildRepository childRepository = ref.read(
      childRepositoryProvider,
    );
    final Guardian? guardian = await guardianRepository.getGuardian();
    final List<ChildProfile> children = guardian == null
        ? const <ChildProfile>[]
        : await childRepository.listChildren(guardian.id);

    int? activeChildId = ref
        .read(preferencesServiceProvider)
        .activeChildId;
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
    final GuardianRepository repository = ref.read(
      guardianRepositoryProvider,
    );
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
      throw StateError('A guardian profile is required before adding children.');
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

  Future<void> deleteChild(int childId) async {
    final ChildRepository repository = ref.read(childRepositoryProvider);
    final ChildProfile? child = await repository.getChild(childId);
    await repository.deleteChild(childId);

    final String? photoPath = child?.photoPath;
    if (photoPath != null) {
      await _deletePhotoIfUnreferenced(photoPath);
    }

    await _reload();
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

    await ref
        .read(preferencesServiceProvider)
        .setActiveChildId(childId);
    state = AsyncData<FamilyState>(
      current.copyWith(activeChildId: childId),
    );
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
