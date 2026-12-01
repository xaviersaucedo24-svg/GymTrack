import 'package:cloud_firestore/cloud_firestore.dart';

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
}
