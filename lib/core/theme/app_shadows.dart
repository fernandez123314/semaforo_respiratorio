import 'package:flutter/material.dart';

/// Soft, tinted elevation tokens.
abstract final class AppShadows {
  static const List<BoxShadow> soft = <BoxShadow>[
    BoxShadow(
      color: Color(0x0F063B3A),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> lifted = <BoxShadow>[
    BoxShadow(
      color: Color(0x14063B3A),
      blurRadius: 36,
      offset: Offset(0, 16),
    ),
  ];

  static const List<BoxShadow> darkSoft = <BoxShadow>[
    BoxShadow(
      color: Color(0x40000000),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];
}
