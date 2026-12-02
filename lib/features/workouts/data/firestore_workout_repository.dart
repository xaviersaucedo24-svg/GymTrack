import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/workout_repository.dart';
import '../domain/workout_session.dart';

class FirestoreWorkoutRepository implements WorkoutRepository {
  FirestoreWorkoutRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<List<WorkoutSession>> watchWorkouts(String userId) {
    if (userId.isEmpty) {
      throw const WorkoutFailure('No hay una sesión activa.');
    }

    return _userWorkouts(userId)
        .orderBy('completedAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .where((document) => document.data()['completedAt'] != null)
              .map(
                (document) => WorkoutSession.fromMap(
                  document.id,
                  _normalizeTimestamps(document.data()),
                ),
              )
              .toList(growable: false);
        });
  }

  @override
  Future<String> saveWorkout(String userId, WorkoutSession workout) async {
    if (userId.isEmpty) {
      throw const WorkoutFailure('Tu sesión expiró. Inicia sesión de nuevo.');
    }

    try {
      final reference = _userWorkouts(userId).doc();
      await reference.set({
        ...workout.toMap(),
        'completedAt': FieldValue.serverTimestamp(),
      });
      return reference.id;
    } on FormatException catch (error) {
      throw WorkoutFailure(error.message);
    } on FirebaseException catch (error) {
      throw WorkoutFailure(_messageFor(error.code));
    }
  }

  CollectionReference<Map<String, dynamic>> _userWorkouts(String userId) {
    if (userId.isEmpty) {
      throw const WorkoutFailure('No hay una sesión activa.');
    }
    return _firestore.collection('users').doc(userId).collection('workouts');
  }

  Map<String, dynamic> _normalizeTimestamps(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is Timestamp) {
        return MapEntry(key, value.toDate());
      }
      if (value is List) {
        return MapEntry(
          key,
          value
              .map((item) {
                if (item is Map<String, dynamic>) {
                  return _normalizeTimestamps(item);
                }
                return item;
              })
              .toList(growable: false),
        );
      }
      return MapEntry(key, value);
    });
  }

  String _messageFor(String code) {
    return switch (code) {
      'permission-denied' =>
        'No tienes permiso para guardar este entrenamiento.',
      'unavailable' => 'No hay conexión con Firestore. Comprueba tu conexión e inténtalo de nuevo.',
      _ => 'No se pudo guardar el entrenamiento. Inténtalo de nuevo.',
    };
  }
}
