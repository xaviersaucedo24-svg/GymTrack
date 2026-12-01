import 'package:finalproject/features/auth/domain/auth_gateway.dart';
import 'package:finalproject/features/profile/domain/user_profile.dart';
import 'package:finalproject/features/profile/domain/user_profile_repository.dart';

class FakeUserProfileRepository implements UserProfileRepository {
  String? lastWatchedUserId;

  @override
  Stream<UserProfile> watchProfile(AuthUser user) async* {
    lastWatchedUserId = user.id;
    yield UserProfile(
      id: user.id,
      email: user.email,
      displayName: user.displayName ?? 'Athlete',
    );
  }
}
