import 'dart:async';

import 'package:finalproject/features/auth/domain/auth_gateway.dart';

class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({AuthUser? initialUser}) : _user = initialUser;

  AuthUser? _user;
  String? passwordResetEmailSentTo;
  final StreamController<AuthUser?> _authChanges =
      StreamController<AuthUser?>.broadcast(sync: true);

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _user;
    yield* _authChanges.stream;
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    _user = AuthUser(id: 'test-user', email: email);
    _authChanges.add(_user);
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    _user = AuthUser(id: 'test-user', email: email, displayName: name);
    _authChanges.add(_user);
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _user;
    if (user == null) {
      throw const AuthFailure('No hay una sesión activa.');
    }
    _user = AuthUser(id: user.id, email: user.email, displayName: name.trim());
    _authChanges.add(_user);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    passwordResetEmailSentTo = email;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _authChanges.add(null);
  }

  Future<void> dispose() => _authChanges.close();
}
