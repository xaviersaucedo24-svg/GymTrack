import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_gateway.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authGateway = ref.watch(authGatewayProvider);
  final authRefresh = AuthRouterRefresh(authGateway.authStateChanges());
  final router = createAppRouter(authGateway, authRefresh);
  ref.onDispose(() {
    router.dispose();
    authRefresh.dispose();
  });
  return router;
});

class AuthRouterRefresh extends ChangeNotifier {
  AuthRouterRefresh(Stream<AuthUser?> authStateChanges) {
    _subscription = authStateChanges.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthUser?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
