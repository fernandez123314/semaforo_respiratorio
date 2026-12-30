/// Technical navigation paths. Labels are always localized separately.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String home = '/home';
  static const String trafficLight = '/traffic-light';
  static const String learn = '/learn';
  static const String family = '/family';
  static const String guardian = '/family/guardian';
  static const String childNew = '/family/child/new';
  static const String childDetailPattern = '/family/child/:id';
  static const String childEditPattern = '/family/child/:id/edit';
  static const String settings = '/settings';
  static const String module = '/module';
  static const String vaccination = '/vaccination';
  static const String vaccinationCardPhotos = '/vaccination/card-photos';
  static const String vaccinationCardPhotoPattern =
      '/vaccination/card-photos/:attachmentId';
  static const String vaccinationCalendar = '/vaccination/calendar';
  static const String vaccinationDosePattern = '/vaccination/dose/:doseId';
  static const String vaccinationRecordNew = '/vaccination/record/new';
  static const String vaccinationRecordEditPattern =
      '/vaccination/record/:recordId/edit';
  static const String vaccinationHistory = '/vaccination/history';
  static const String vaccinationSources = '/vaccination/sources';
  static const String vaccinationReview = '/vaccination/review';

  static String modulePath(String moduleId) => '$module/$moduleId';

  static String vaccinationDose(String doseId) =>
      '$vaccination/dose/${Uri.encodeComponent(doseId)}';

  static String vaccinationRecordNewForDose(String doseId) =>
      '$vaccinationRecordNew?doseId=${Uri.encodeComponent(doseId)}';

  static String vaccinationRecordEdit(int recordId) =>
      '/vaccination/record/$recordId/edit';

  static String vaccinationCardPhoto(int attachmentId) =>
      '$vaccinationCardPhotos/$attachmentId';

  static String childDetail(int childId) => '$family/child/$childId';

  static String childEdit(int childId) => '$family/child/$childId/edit';
}
