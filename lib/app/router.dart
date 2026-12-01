import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_gateway.dart';
import '../features/auth/presentation/screens/sign_in_screen.dart';
import '../features/auth/presentation/screens/sign_up_screen.dart';
import '../features/auth/presentation/screens/account_screen.dart';
import '../features/exercises/presentation/screens/exercise_catalog_screen.dart';
import '../features/routines/presentation/screens/routine_editor_screen.dart';
import '../features/routines/presentation/screens/routines_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/shared/feature_placeholder_screen.dart';
import 'app_shell.dart';

GoRouter createAppRouter(AuthGateway authGateway, Listenable authRefresh) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final isSignedIn = authGateway.currentUser != null;

      if (!isSignedIn && !isAuthRoute) return '/login';
      if (isSignedIn && isAuthRoute) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const SignInScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const SignUpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/routines',
                builder: (context, state) => const RoutinesScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const RoutineEditorScreen(),
                  ),
                  GoRoute(
                    path: ':routineId/edit',
                    builder: (context, state) => RoutineEditorScreen(
                      routineId: state.pathParameters['routineId'],
                    ),
                  ),
                  GoRoute(
                    path: 'exercises',
                    builder: (context, state) => const ExerciseCatalogScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workout',
                builder: (context, state) => const FeaturePlaceholderScreen(
                  title: 'Entrenamiento',
                  description:
                      'Aquí podrás iniciar una sesión y registrar tus series, '
                      'repeticiones y pesos.',
                  icon: Icons.fitness_center_rounded,
                  actionLabel: 'Ver mis rutinas',
                  actionLocation: '/routines',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (context, state) => const FeaturePlaceholderScreen(
                  title: 'Tu progreso',
                  description:
                      'Cuando registres entrenamientos, encontrarás aquí tu '
                      'historial, estadísticas y marcas personales.',
                  icon: Icons.insights_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const AccountScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
