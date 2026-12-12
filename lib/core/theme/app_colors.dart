import 'package:flutter/material.dart';

/// Brand and neutral color primitives.
///
/// Widgets should prefer semantic values from [ColorScheme] and
/// [AppStatusColors] instead of using these primitives directly.
abstract final class AppColors {
  static const Color teal900 = Color(0xFF063B3A);
  static const Color teal800 = Color(0xFF0A4F4C);
  static const Color teal700 = Color(0xFF0E6B66);
  static const Color teal600 = Color(0xFF1C7F79);
  static const Color teal500 = Color(0xFF2A968E);
  static const Color teal100 = Color(0xFFD7EFEB);
  static const Color teal050 = Color(0xFFEEF9F6);

  static const Color green700 = Color(0xFF2F7D5B);
  static const Color green600 = Color(0xFF3E8E6E);
  static const Color green100 = Color(0xFFE3F2E9);

  static const Color blue600 = Color(0xFF3F7397);
  static const Color blue500 = Color(0xFF4C7FA3);
  static const Color blue100 = Color(0xFFE7F0F6);

  static const Color sand50 = Color(0xFFFBF9F5);
  static const Color sand100 = Color(0xFFF4F0E8);
  static const Color sand200 = Color(0xFFEDE7DD);
  static const Color sand300 = Color(0xFFE4DCCF);

  static const Color ink900 = Color(0xFF16201E);
  static const Color ink700 = Color(0xFF34423E);
  static const Color ink600 = Color(0xFF52605C);
  static const Color ink400 = Color(0xFF7B8883);

  static const Color outline = Color(0xFFB9C3BC);
  static const Color outlineVariant = Color(0xFFDDE3DD);
  static const Color white = Color(0xFFFFFFFF);

  static const Color darkBackground = Color(0xFF0C1513);
  static const Color darkSurface = Color(0xFF121D1B);
  static const Color darkSurfaceElevated = Color(0xFF182724);
  static const Color darkSurfaceHigh = Color(0xFF20312E);
  static const Color darkOutline = Color(0xFF465A55);
  static const Color darkOutlineVariant = Color(0xFF2A3B37);
  static const Color darkText = Color(0xFFE7F0EC);
  static const Color darkTextMuted = Color(0xFFA3B2AD);
  static const Color darkTeal = Color(0xFF6FD3C7);
  static const Color darkTealContainer = Color(0xFF123B38);
  static const Color darkOnTealContainer = Color(0xFFB9F1E8);

  static const Color success = Color(0xFF2F7D5B);
  static const Color successContainer = Color(0xFFE8F5EE);
  static const Color onSuccessContainer = Color(0xFF123B2A);

  static const Color warning = Color(0xFF9A6700);
  static const Color warningContainer = Color(0xFFFFF4D6);
  static const Color onWarningContainer = Color(0xFF4A3200);

  static const Color danger = Color(0xFFB3261E);
  static const Color dangerContainer = Color(0xFFFDECEA);
  static const Color onDangerContainer = Color(0xFF5F1511);

  static const Color info = Color(0xFF3F7397);
  static const Color infoContainer = Color(0xFFE7F0F6);
  static const Color onInfoContainer = Color(0xFF17374D);

  static const Color darkSuccess = Color(0xFF7BD3A8);
  static const Color darkSuccessContainer = Color(0xFF123027);
  static const Color darkOnSuccessContainer = Color(0xFFC9F7DF);

  static const Color darkWarning = Color(0xFFF2C14E);
  static const Color darkWarningContainer = Color(0xFF33290F);
  static const Color darkOnWarningContainer = Color(0xFFFFE6A6);

  static const Color darkDanger = Color(0xFFFFB4AB);
  static const Color darkDangerContainer = Color(0xFF3B1512);
  static const Color darkOnDangerContainer = Color(0xFFFFDAD5);

  static const Color darkInfo = Color(0xFF9BC6E5);
  static const Color darkInfoContainer = Color(0xFF122B3A);
  static const Color darkOnInfoContainer = Color(0xFFD3E9F7);
}
