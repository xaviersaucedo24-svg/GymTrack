import 'routine.dart';

abstract interface class RoutineRepository {
  Stream<List<Routine>> watchRoutines(String userId);

  Future<String> createRoutine(String userId, Routine routine);

  Future<void> updateRoutine(String userId, Routine routine);

  Future<void> deleteRoutine(String userId, String routineId);
}

class RoutineFailure implements Exception {
  const RoutineFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
