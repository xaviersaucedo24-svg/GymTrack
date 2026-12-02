import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/routine.dart';
import '../domain/routine_repository.dart';

class FirestoreRoutineRepository implements RoutineRepository {
  FirestoreRoutineRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<List<Routine>> watchRoutines(String userId) {
    return _userRoutines(userId)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Routine.fromMap(document.id, document.data()))
              .toList(growable: false),
        );
  }

  @override
  Future<String> createRoutine(String userId, Routine routine) async {
    try {
      final reference = _userRoutines(userId).doc();
      await reference.set({
        ...routine.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return reference.id;
    } on FormatException catch (error) {
      throw RoutineFailure(error.message);
    } on FirebaseException catch (error) {
      throw RoutineFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> updateRoutine(String userId, Routine routine) async {
    try {
      await _userRoutines(userId).doc(routine.id).update({
        ...routine.toMap(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FormatException catch (error) {
      throw RoutineFailure(error.message);
    } on FirebaseException catch (error) {
      throw RoutineFailure(_messageFor(error.code));
    }
  }

  @override
  Future<void> deleteRoutine(String userId, String routineId) async {
    try {
      await _userRoutines(userId).doc(routineId).delete();
    } on FirebaseException catch (error) {
      throw RoutineFailure(_messageFor(error.code));
    }
  }

  CollectionReference<Map<String, dynamic>> _userRoutines(String userId) {
    if (userId.isEmpty) {
      throw const RoutineFailure('No hay una sesión activa.');
    }
    return _firestore.collection('users').doc(userId).collection('routines');
  }

  String _messageFor(String code) {
    return switch (code) {
      'permission-denied' => 'No tienes permiso para modificar esta rutina.',
      'unavailable' => 'No hay conexión con Firestore. Comprueba tu conexión e inténtalo de nuevo.',
      'not-found' =>
        'La rutina ya no existe. Actualiza la lista e inténtalo de nuevo.',
      _ => 'No se pudo guardar la rutina. Inténtalo de nuevo.',
    };
  }
}
