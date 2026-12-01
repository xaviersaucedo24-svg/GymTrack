import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firebase_auth_gateway.dart';
import '../../domain/auth_gateway.dart';

final authGatewayProvider = Provider<AuthGateway>((ref) {
  return FirebaseAuthGateway(FirebaseAuth.instance);
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authGatewayProvider).authStateChanges();
});
