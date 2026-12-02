import 'dart:async';

import 'package:finalproject/features/auth/domain/auth_gateway.dart';
import 'package:finalproject/features/profile/domain/user_profile.dart';
import 'package:finalproject/features/profile/domain/user_profile_repository.dart';

class FakeUserProfileRepository implements UserProfileRepository {
  final Map<String, UserProfile> _profiles = {};
  final StreamController<UserProfile> _changes =
      StreamController<UserProfile>.broadcast(sync: true);
  String? lastWatchedUserId;
  String? lastUpdatedUserId;

  @override
  Stream<UserProfile> watchProfile(AuthUser user) async* {
    lastWatchedUserId = user.id;
    final profile = _profiles.putIfAbsent(
      user.id,
      () => UserProfile(
        id: user.id,
        email: user.email,
        displayName: user.displayName ?? 'Athlete',
      ),
    );
    yield profile;
    yield* _changes.stream.where((changed) => changed.id == user.id);
  }

  @override
  Future<void> updateDisplayName(String userId, String displayName) async {
    lastUpdatedUserId = userId;
    final profile = _profiles[userId];
    if (profile == null) {
      throw const ProfileFailure('No se encontró el perfil.');
    }
    final updatedProfile = UserProfile(
      id: userId,
      email: profile.email,
      displayName: displayName.trim(),
    );
    _profiles[userId] = updatedProfile;
    _changes.add(updatedProfile);
  }

  Future<void> dispose() => _changes.close();
}
