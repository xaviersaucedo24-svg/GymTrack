import 'dart:async';

import 'package:finalproject/features/workouts/domain/workout_repository.dart';
import 'package:finalproject/features/workouts/domain/workout_session.dart';

class FakeWorkoutRepository implements WorkoutRepository {
  FakeWorkoutRepository({List<WorkoutSession> initialWorkouts = const []})
    : _workouts = [...initialWorkouts];

  final List<WorkoutSession> _workouts;
  final StreamController<List<WorkoutSession>> _changes =
      StreamController<List<WorkoutSession>>.broadcast(sync: true);
  String? lastUserId;
  WorkoutSession? savedWorkout;

  @override
  Stream<List<WorkoutSession>> watchWorkouts(String userId) async* {
    lastUserId = userId;
    yield List.unmodifiable(_workouts);
    yield* _changes.stream;
  }

  @override
  Future<String> saveWorkout(String userId, WorkoutSession workout) async {
    lastUserId = userId;
    savedWorkout = workout;
    _workouts.insert(0, workout);
    _changes.add(List.unmodifiable(_workouts));
    return 'workout-1';
  }

  Future<void> dispose() => _changes.close();
}
