import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/app_settings_controller.dart';
import 'vaccination_card_attachment_controller.dart';
import 'vaccination_card_attachment_providers.dart';
import 'vaccination_card_lost_data_recovery.dart';

final Provider<VaccinationCardLostDataRecovery>
vaccinationCardLostDataRecoveryServiceProvider =
    Provider<VaccinationCardLostDataRecovery>((ref) {
      return VaccinationCardLostDataRecovery(
        picker: ref.watch(vaccinationCardPhotoPickerProvider),
        controller: ref.watch(vaccinationCardAttachmentControllerProvider),
        preferences: ref.watch(preferencesServiceProvider),
      );
    });

/// Startup recovery state observed by the root app for localized feedback.
///
/// The service performs the one-time retrieval; this controller only publishes
/// the latest non-duplicated result so repeated startup calls do not re-notify.
class VaccinationCardLostDataRecoveryController
    extends Notifier<VaccinationCardLostDataRecoveryResult?> {
  @override
  VaccinationCardLostDataRecoveryResult? build() => null;

  Future<VaccinationCardLostDataRecoveryResult> recoverOnStartup() async {
    final VaccinationCardLostDataRecoveryResult result = await ref
        .read(vaccinationCardLostDataRecoveryServiceProvider)
        .recover();
    if (ref.mounted && !identical(state, result)) {
      state = result;
    }
    return result;
  }
}

final NotifierProvider<
  VaccinationCardLostDataRecoveryController,
  VaccinationCardLostDataRecoveryResult?
>
vaccinationCardLostDataRecoveryProvider =
    NotifierProvider<
      VaccinationCardLostDataRecoveryController,
      VaccinationCardLostDataRecoveryResult?
    >(VaccinationCardLostDataRecoveryController.new);
