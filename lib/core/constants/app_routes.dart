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

  static String modulePath(String moduleId) => '$module/$moduleId';

  static String childDetail(int childId) => '$family/child/$childId';

  static String childEdit(int childId) => '$family/child/$childId/edit';
}
