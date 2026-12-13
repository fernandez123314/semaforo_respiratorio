import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/constants/app_routes.dart';
import '../core/services/app_settings_controller.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/error/presentation/route_error_screen.dart';
import '../features/family/presentation/child_detail_screen.dart';
import '../features/family/presentation/child_form_screen.dart';
import '../features/family/presentation/family_screen.dart';
import '../features/family/presentation/guardian_form_screen.dart';
import '../features/learn/presentation/learn_home_screen.dart';
import '../features/module_preview/presentation/module_preview_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/app_shell.dart';
import '../features/traffic_light/presentation/traffic_light_preview_screen.dart';

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final bool onboardingCompleted = ref.read(
    appSettingsProvider,
  ).onboardingCompleted;

  final GoRouter router = GoRouter(
    initialLocation: onboardingCompleted ? AppRoutes.home : AppRoutes.onboarding,
    errorBuilder: (BuildContext context, GoRouterState state) {
      return const RouteErrorScreen();
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (BuildContext context, GoRouterState state) {
          return const OnboardingScreen();
        },
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return AppShell(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (BuildContext context, GoRouterState state) {
                  return const DashboardScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.trafficLight,
                builder: (BuildContext context, GoRouterState state) {
                  return const TrafficLightPreviewScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.learn,
                builder: (BuildContext context, GoRouterState state) {
                  return const LearnHomeScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.family,
                builder: (BuildContext context, GoRouterState state) {
                  return const FamilyScreen();
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.guardian,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(state, const GuardianFormScreen());
        },
      ),
      GoRoute(
        path: AppRoutes.childNew,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(state, const ChildFormScreen());
        },
      ),
      GoRoute(
        path: AppRoutes.childEditPattern,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(
            state,
            ChildFormScreen(
              childId: int.tryParse(state.pathParameters['id'] ?? ''),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.childDetailPattern,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(
            state,
            ChildDetailScreen(
              childId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(state, const SettingsScreen());
        },
      ),
      GoRoute(
        path: '${AppRoutes.module}/:id',
        pageBuilder: (BuildContext context, GoRouterState state) {
          return _slidePage(
            state,
            ModulePreviewScreen(moduleId: state.pathParameters['id'] ?? ''),
          );
        },
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder:
        (
          BuildContext context,
          Animation<double> animation,
          Animation<double> secondaryAnimation,
          Widget child,
        ) {
          final Animation<Offset> position = Tween<Offset>(
            begin: const Offset(0.035, 0),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation);

          return FadeTransition(
            opacity: animation,
            child: SlideTransition(position: position, child: child),
          );
        },
  );
}
