import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';

/// Visual treatment for a module icon. Resolved against the active theme.
enum ModuleTone { teal, green, blue, amber }

@immutable
class AppModule {
  const AppModule({
    required this.id,
    required this.icon,
    required this.tone,
    required this.title,
    required this.description,
  });

  final String id;
  final IconData icon;
  final ModuleTone tone;
  final String Function(AppLocalizations l10n) title;
  final String Function(AppLocalizations l10n) description;
}

final AppModule vaccinationModule = AppModule(
  id: 'vaccination',
  icon: Icons.vaccines_rounded,
  tone: ModuleTone.teal,
  title: (l10n) => l10n.moduleVaccinationTitle,
  description: (l10n) => l10n.moduleVaccinationDescription,
);

final AppModule digitalCardModule = AppModule(
  id: 'digital-card',
  icon: Icons.credit_card_rounded,
  tone: ModuleTone.blue,
  title: (l10n) => l10n.moduleDigitalCardTitle,
  description: (l10n) => l10n.moduleDigitalCardDescription,
);

final AppModule growthModule = AppModule(
  id: 'growth',
  icon: Icons.show_chart_rounded,
  tone: ModuleTone.green,
  title: (l10n) => l10n.moduleGrowthTitle,
  description: (l10n) => l10n.moduleGrowthDescription,
);

final AppModule riskFactorsModule = AppModule(
  id: 'risk-factors',
  icon: Icons.air_rounded,
  tone: ModuleTone.amber,
  title: (l10n) => l10n.moduleRiskFactorsTitle,
  description: (l10n) => l10n.moduleRiskFactorsDescription,
);

final AppModule remindersModule = AppModule(
  id: 'reminders',
  icon: Icons.notifications_active_rounded,
  tone: ModuleTone.blue,
  title: (l10n) => l10n.moduleRemindersTitle,
  description: (l10n) => l10n.moduleRemindersDescription,
);

final AppModule healthCentersModule = AppModule(
  id: 'health-centers',
  icon: Icons.local_hospital_rounded,
  tone: ModuleTone.green,
  title: (l10n) => l10n.moduleHealthCentersTitle,
  description: (l10n) => l10n.moduleHealthCentersDescription,
);

final AppModule parentSchoolModule = AppModule(
  id: 'parent-school',
  icon: Icons.menu_book_rounded,
  tone: ModuleTone.teal,
  title: (l10n) => l10n.moduleParentSchoolTitle,
  description: (l10n) => l10n.moduleParentSchoolDescription,
);

final AppModule multimediaModule = AppModule(
  id: 'multimedia',
  icon: Icons.play_circle_rounded,
  tone: ModuleTone.blue,
  title: (l10n) => l10n.moduleMultimediaTitle,
  description: (l10n) => l10n.moduleMultimediaDescription,
);

final AppModule officialSearchModule = AppModule(
  id: 'official-search',
  icon: Icons.manage_search_rounded,
  tone: ModuleTone.green,
  title: (l10n) => l10n.moduleOfficialSearchTitle,
  description: (l10n) => l10n.moduleOfficialSearchDescription,
);

final AppModule preventivePassportModule = AppModule(
  id: 'preventive-passport',
  icon: Icons.assignment_ind_rounded,
  tone: ModuleTone.teal,
  title: (l10n) => l10n.modulePassportTitle,
  description: (l10n) => l10n.modulePassportDescription,
);

final List<AppModule> dashboardModules = <AppModule>[
  vaccinationModule,
  growthModule,
  riskFactorsModule,
  remindersModule,
  healthCentersModule,
  parentSchoolModule,
];

final List<AppModule> allModules = <AppModule>[
  vaccinationModule,
  digitalCardModule,
  growthModule,
  riskFactorsModule,
  remindersModule,
  healthCentersModule,
  parentSchoolModule,
  multimediaModule,
  officialSearchModule,
  preventivePassportModule,
];

AppModule? moduleById(String id) {
  for (final AppModule module in allModules) {
    if (module.id == id) {
      return module;
    }
  }
  return null;
}
