import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/validation/gym_track_data_limits.dart';
import '../../auth/domain/auth_gateway.dart';
import '../domain/user_profile.dart';
import '../domain/user_profile_repository.dart';

class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<UserProfile> watchProfile(AuthUser user) async* {
    final profileReference = _firestore.collection('users').doc(user.id);
    final initialSnapshot = await profileReference.get();

    if (!initialSnapshot.exists) {
      await profileReference.set({
        'uid': user.id,
        'email': user.email,
        'displayName': user.displayName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    yield* profileReference.snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) {
        throw const FormatException('No se encontró el perfil del usuario.');
      }
      return UserProfile.fromMap(snapshot.id, data);
    });
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {
    if (userId.isEmpty) {
      throw const ProfileFailure('No hay una sesión activa.');
    }
    if (displayName.trim().isEmpty) {
      throw const ProfileFailure('El nombre no puede estar vacío.');
    }
    if (displayName.trim().length > GymTrackDataLimits.maxDisplayNameLength) {
      throw ProfileFailure(
        'El nombre no puede superar '
        '${GymTrackDataLimits.maxDisplayNameLength} caracteres.',
      );
    }

    try {
      await _firestore.collection('users').doc(userId).update({
        'displayName': displayName.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw ProfileFailure(_messageFor(error.code));
    }
  }

  String _messageFor(String code) {
    return switch (code) {
      'permission-denied' => 'No tienes permiso para actualizar este perfil.',
      'not-found' => 'No se encontró el perfil. Intenta actualizarlo de nuevo.',
      'unavailable' => 'No hay conexión con Firestore. Comprueba tu conexión e inténtalo de nuevo.',
      _ => 'No se pudo actualizar el perfil. Inténtalo de nuevo.',
    };
  }
}
