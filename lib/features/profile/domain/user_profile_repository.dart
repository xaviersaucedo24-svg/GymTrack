import '../../auth/domain/auth_gateway.dart';
import 'user_profile.dart';

abstract interface class UserProfileRepository {
  Stream<UserProfile> watchProfile(AuthUser user);
}
