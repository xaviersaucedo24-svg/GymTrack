import 'dart:async';

import 'package:finalproject/features/routines/domain/routine.dart';
import 'package:finalproject/features/routines/domain/routine_repository.dart';

class FakeRoutineRepository implements RoutineRepository {
  final StreamController<List<Routine>> _changes =
      StreamController<List<Routine>>.broadcast(sync: true);
  final List<Routine> _routines = [];
  int _nextId = 1;
  String? lastWatchedUserId;
  String? lastWriteUserId;

  @override
  Stream<List<Routine>> watchRoutines(String userId) async* {
    lastWatchedUserId = userId;
    yield List.unmodifiable(_routines);
    yield* _changes.stream;
  }

  @override
  Future<String> createRoutine(String userId, Routine routine) async {
    lastWriteUserId = userId;
    final id = 'routine-${_nextId++}';
    _routines.add(
      Routine(
        id: id,
        name: routine.name,
        description: routine.description,
        exerciseIds: routine.exerciseIds,
      ),
    );
    _changes.add(List.unmodifiable(_routines));
    return id;
  }

  @override
  Future<void> updateRoutine(String userId, Routine routine) async {
    lastWriteUserId = userId;
    final index = _routines.indexWhere((item) => item.id == routine.id);
    if (index < 0) throw const RoutineFailure('Rutina no encontrada.');
    _routines[index] = routine;
    _changes.add(List.unmodifiable(_routines));
  }

  @override
  Future<void> deleteRoutine(String userId, String routineId) async {
    lastWriteUserId = userId;
    _routines.removeWhere((routine) => routine.id == routineId);
    _changes.add(List.unmodifiable(_routines));
  }

  Future<void> dispose() => _changes.close();
}
