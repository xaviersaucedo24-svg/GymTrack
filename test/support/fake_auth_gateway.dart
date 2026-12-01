import 'dart:async';

import 'package:finalproject/features/auth/domain/auth_gateway.dart';

class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({AuthUser? initialUser}) : _user = initialUser;

  AuthUser? _user;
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
  Future<void> signOut() async {
    _user = null;
    _authChanges.add(null);
  }

  Future<void> dispose() => _authChanges.close();
}
