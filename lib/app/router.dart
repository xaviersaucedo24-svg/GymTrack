import 'package:go_router/go_router.dart';

import '../screens/home/home_placeholder_screen.dart';

/// Rutas de la aplicación. Se ampliará en la Fase 1 con el guard de sesión.
final GoRouter appRouter = GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePlaceholderScreen(),
    ),
  ],
);
