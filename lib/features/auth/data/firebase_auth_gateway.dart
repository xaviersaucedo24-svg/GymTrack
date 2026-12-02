import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_gateway.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  @override
  AuthUser? get currentUser => _mapUser(_firebaseAuth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() =>
      _firebaseAuth.authStateChanges().map(_mapUser);

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure(
          'No se pudo completar el registro. Inténtalo de nuevo.',
        );
      }
      await user.updateDisplayName(name.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw const AuthFailure('Tu sesión expiró. Inicia sesión de nuevo.');
    }

    try {
      await user.updateDisplayName(name.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageForPasswordReset(error.code));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_messageFor(error.code));
    }
  }

  AuthUser? _mapUser(User? user) {
    if (user == null) return null;
    return AuthUser(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  String _messageForPasswordReset(String code) {
    return switch (code) {
      'invalid-email' => 'El correo electrónico no tiene un formato válido.',
      'network-request-failed' =>
        'No hay conexión. Comprueba tu conexión e inténtalo de nuevo.',
      'too-many-requests' =>
        'Hubo demasiados intentos. Espera un momento e inténtalo de nuevo.',
      _ => 'No se pudo enviar el correo. Comprueba los datos e inténtalo de nuevo.',
    };
  }

  String _messageFor(String code) {
    return switch (code) {
      'invalid-email' => 'El correo electrónico no tiene un formato válido.',
      'invalid-credential' ||
      'user-not-found' ||
      'wrong-password' => 'El correo o la contraseña no son correctos.',
      'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
      'weak-password' => 'La contraseña es demasiado débil.',
      'user-disabled' => 'Esta cuenta está deshabilitada.',
      'network-request-failed' =>
        'No hay conexión. Comprueba tu conexión e inténtalo de nuevo.',
      'too-many-requests' =>
        'Hubo demasiados intentos. Espera un momento e inténtalo de nuevo.',
      'operation-not-allowed' =>
        'El registro con correo y contraseña no está habilitado en Firebase.',
      _ => 'No se pudo completar la operación. Inténtalo de nuevo.',
    };
  }
}
