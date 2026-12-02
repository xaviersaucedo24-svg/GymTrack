import '../../auth/domain/auth_gateway.dart';
import 'user_profile.dart';

abstract interface class UserProfileRepository {
  Stream<UserProfile> watchProfile(AuthUser user);

  Future<void> updateDisplayName(String userId, String displayName);
}

class ProfileFailure implements Exception {
  const ProfileFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
