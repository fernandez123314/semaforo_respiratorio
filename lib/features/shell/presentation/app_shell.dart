import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_navigation.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../l10n/generated/app_localizations.dart';

class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final List<AppNavigationDestination> destinations =
        <AppNavigationDestination>[
          AppNavigationDestination(
            label: l10n.navHome,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
          ),
          AppNavigationDestination(
            label: l10n.navTrafficLight,
            icon: Icons.traffic_outlined,
            selectedIcon: Icons.traffic_rounded,
          ),
          AppNavigationDestination(
            label: l10n.navLearn,
            icon: Icons.menu_book_outlined,
            selectedIcon: Icons.menu_book_rounded,
          ),
          AppNavigationDestination(
            label: l10n.navFamily,
            icon: Icons.family_restroom_outlined,
            selectedIcon: Icons.family_restroom_rounded,
          ),
        ];

    void selectDestination(int index) {
      HapticFeedback.selectionClick();
      navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool useRail =
            constraints.maxWidth >= AppConstants.compactBreakpoint;

        if (useRail) {
          return Scaffold(
            body: Row(
              children: <Widget>[
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    selectedIndex: navigationShell.currentIndex,
                    onDestinationSelected: selectDestination,
                    labelType: NavigationRailLabelType.all,
                    minWidth: 84,
                    groupAlignment: -0.75,
                    leading: Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.sm,
                        bottom: AppSpacing.xl,
                      ),
                      child: BrandMark(
                        size: 44,
                        semanticLabel: l10n.semanticsBrandMark,
                      ),
                    ),
                    destinations: <NavigationRailDestination>[
                      for (final AppNavigationDestination destination
                          in destinations)
                        NavigationRailDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.selectedIcon),
                          label: Text(destination.label),
                        ),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                Expanded(child: navigationShell),
              ],
            ),
          );
        }

        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: AppBottomNavigation(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: selectDestination,
            destinations: destinations,
          ),
        );
      },
    );
  }
}
