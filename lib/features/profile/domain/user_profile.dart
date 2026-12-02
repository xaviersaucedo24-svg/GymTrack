import '../../../core/validation/gym_track_data_limits.dart';

class UserProfile {
  const UserProfile({required this.id, required this.email, this.displayName});

  final String id;
  final String email;
  final String? displayName;

  factory UserProfile.fromMap(String documentId, Map<String, dynamic> data) {
    final id = data['uid'];
    final email = data['email'];
    final displayName = data['displayName'];

    if (id is! String || id != documentId) {
      throw const FormatException('El identificador del perfil no es válido.');
    }
    if (email is! String ||
        email.trim().isEmpty ||
        email.length > GymTrackDataLimits.maxEmailLength) {
      throw const FormatException('El correo del perfil no es válido.');
    }
    if (displayName != null &&
        (displayName is! String ||
            displayName.trim().isEmpty ||
            displayName.length > GymTrackDataLimits.maxDisplayNameLength)) {
      throw const FormatException('El nombre del perfil no es válido.');
    }

    return UserProfile(
      id: id,
      email: email,
      displayName: displayName as String?,
    );
  }
}
