import 'workout_session.dart';

abstract interface class WorkoutRepository {
  Future<String> saveWorkout(String userId, WorkoutSession workout);

  Stream<List<WorkoutSession>> watchWorkouts(String userId);
}

class WorkoutFailure implements Exception {
  const WorkoutFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
