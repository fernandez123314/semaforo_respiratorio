import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../data/models/vaccination_attachment_event.dart';
import '../data/models/vaccination_card_attachment.dart';
import '../data/vaccination_card_attachment_coordinator.dart';
import '../data/vaccination_card_attachment_reconciler.dart';
import '../data/vaccination_card_attachment_repository.dart';
import '../data/vaccination_card_child_photo_cleanup.dart';
import '../data/vaccination_card_photo_picker.dart';
import '../data/vaccination_card_photo_picker_temp_cleanup.dart';
import '../data/vaccination_card_photo_storage.dart';

final Provider<VaccinationCardAttachmentCoordinator>
vaccinationCardAttachmentCoordinatorProvider =
    Provider<VaccinationCardAttachmentCoordinator>((ref) {
      return VaccinationCardAttachmentCoordinator();
    });

final Provider<VaccinationCardPhotoPickerTempCleanup>
vaccinationCardPhotoPickerTempCleanupProvider =
    Provider<VaccinationCardPhotoPickerTempCleanup>((ref) {
      return VaccinationCardPhotoPickerTempCleanup();
    });

final Provider<VaccinationCardPhotoPicker> vaccinationCardPhotoPickerProvider =
    Provider<VaccinationCardPhotoPicker>((ref) {
      return ImagePickerVaccinationCardPhotoPicker(
        tempCleanup: ref.watch(vaccinationCardPhotoPickerTempCleanupProvider),
      );
    });

final Provider<VaccinationCardPhotoStorage>
vaccinationCardPhotoStorageProvider = Provider<VaccinationCardPhotoStorage>((
  ref,
) {
  return VaccinationCardPhotoStorage();
});

final Provider<VaccinationCardAttachmentRepository>
vaccinationCardAttachmentRepositoryProvider =
    Provider<VaccinationCardAttachmentRepository>((ref) {
      return VaccinationCardAttachmentRepository(
        ref.watch(appDatabaseProvider),
      );
    });

final Provider<VaccinationCardChildPhotoCleanup>
vaccinationCardChildPhotoCleanupProvider =
    Provider<VaccinationCardChildPhotoCleanup>((ref) {
      return VaccinationCardChildPhotoCleanup(
        ref.watch(vaccinationCardPhotoStorageProvider),
      );
    });

final Provider<VaccinationCardAttachmentReconciler>
vaccinationCardAttachmentReconcilerProvider =
    Provider<VaccinationCardAttachmentReconciler>((ref) {
      return VaccinationCardAttachmentReconciler(
        database: ref.watch(appDatabaseProvider),
        storage: ref.watch(vaccinationCardPhotoStorageProvider),
        repository: ref.watch(vaccinationCardAttachmentRepositoryProvider),
        coordinator: ref.watch(vaccinationCardAttachmentCoordinatorProvider),
      );
    });

final vaccinationCardAttachmentsProvider =
    FutureProvider.family<List<VaccinationCardAttachment>, int>((
      ref,
      int childId,
    ) {
      return ref
          .watch(vaccinationCardAttachmentRepositoryProvider)
          .listAttachments(childId);
    });

final vaccinationCardAttachmentEventsProvider =
    FutureProvider.family<List<VaccinationAttachmentEvent>, int>((
      ref,
      int childId,
    ) {
      return ref
          .watch(vaccinationCardAttachmentRepositoryProvider)
          .listEventsForChild(childId);
    });
