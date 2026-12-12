import 'dart:ui';

/// Shared, non-localized application constants.
abstract final class AppConstants {
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  static const double maxContentWidth = 840;
  static const double compactBreakpoint = 600;
  static const double wideBreakpoint = 980;

  static const Locale fallbackLocale = Locale('es');
  static const String fallbackLanguageCode = 'es';
}
