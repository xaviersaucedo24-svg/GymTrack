import '../../../core/validation/gym_track_data_limits.dart';

class WorkoutSet {
  const WorkoutSet({required this.reps, required this.weightKg});

  final int reps;
  final double weightKg;

  factory WorkoutSet.fromMap(Map<String, dynamic> data) {
    final reps = data['reps'];
    final weightKg = data['weightKg'];
    if (reps is! int ||
        reps <= 0 ||
        reps > GymTrackDataLimits.maxRepetitionsPerSet) {
      throw const FormatException(
        'Las repeticiones del registro no son válidas.',
      );
    }
    if (weightKg is! num ||
        !weightKg.isFinite ||
        weightKg < 0 ||
        weightKg > GymTrackDataLimits.maxWeightKg) {
      throw const FormatException('El peso del registro no es válido.');
    }
    return WorkoutSet(reps: reps, weightKg: weightKg.toDouble());
  }

  Map<String, Object> toMap() {
    if (reps <= 0 || reps > GymTrackDataLimits.maxRepetitionsPerSet) {
      throw const FormatException(
        'Las repeticiones del registro no son válidas.',
      );
    }
    if (!weightKg.isFinite ||
        weightKg < 0 ||
        weightKg > GymTrackDataLimits.maxWeightKg) {
      throw const FormatException('El peso del registro no es válido.');
    }
    return {'reps': reps, 'weightKg': weightKg};
  }
}

class WorkoutExerciseEntry {
  const WorkoutExerciseEntry({
    required this.exerciseId,
    required this.exerciseName,
    required this.sets,
  });

  final String exerciseId;
  final String exerciseName;
  final List<WorkoutSet> sets;

  factory WorkoutExerciseEntry.fromMap(Map<String, dynamic> data) {
    final exerciseId = data['exerciseId'];
    final exerciseName = data['exerciseName'];
    final rawSets = data['sets'];
    if (exerciseId is! String ||
        exerciseId.trim().isEmpty ||
        exerciseId != exerciseId.trim() ||
        exerciseId.length > GymTrackDataLimits.maxExerciseIdLength) {
      throw const FormatException('El ejercicio del registro no es válido.');
    }
    if (exerciseName is! String ||
        exerciseName.trim().isEmpty ||
        exerciseName.length > GymTrackDataLimits.maxExerciseNameLength) {
      throw const FormatException('El nombre del ejercicio no es válido.');
    }
    if (rawSets is! List ||
        rawSets.isEmpty ||
        rawSets.length > GymTrackDataLimits.maxSetsPerExercise) {
      throw const FormatException('El ejercicio no contiene series.');
    }

    final entry = WorkoutExerciseEntry(
      exerciseId: exerciseId,
      exerciseName: exerciseName,
      sets: List<WorkoutSet>.unmodifiable(
        rawSets.map((set) {
          if (set is! Map<String, dynamic>) {
            throw const FormatException(
              'El registro de una serie no es válido.',
            );
          }
          return WorkoutSet.fromMap(set);
        }),
      ),
    );
    entry.toMap();
    return entry;
  }

  Map<String, Object> toMap() {
    if (exerciseId.trim().isEmpty ||
        exerciseId != exerciseId.trim() ||
        exerciseId.length > GymTrackDataLimits.maxExerciseIdLength) {
      throw const FormatException('El ejercicio del registro no es válido.');
    }
    if (exerciseName.trim().isEmpty ||
        exerciseName.length > GymTrackDataLimits.maxExerciseNameLength) {
      throw const FormatException('El nombre del ejercicio no es válido.');
    }
    if (sets.isEmpty || sets.length > GymTrackDataLimits.maxSetsPerExercise) {
      throw const FormatException('El ejercicio no contiene series válidas.');
    }
    return {
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'sets': sets.map((set) => set.toMap()).toList(growable: false),
    };
  }
}

class WorkoutSession {
  const WorkoutSession({
    this.id = '',
    required this.startedAt,
    required this.completedAt,
    required this.exercises,
    this.routineId,
    this.routineName,
  });

  final String id;
  final DateTime startedAt;
  final DateTime completedAt;
  final String? routineId;
  final String? routineName;
  final List<WorkoutExerciseEntry> exercises;

  factory WorkoutSession.fromMap(String id, Map<String, dynamic> data) {
    final startedAt = data['startedAt'];
    final completedAt = data['completedAt'];
    final routineId = data['routineId'];
    final routineName = data['routineName'];
    final rawExercises = data['exercises'];

    if (startedAt is! DateTime || completedAt is! DateTime) {
      throw const FormatException(
        'Las fechas del entrenamiento no son válidas.',
      );
    }
    if (routineId != null &&
        (routineId is! String ||
            routineId.isEmpty ||
            routineId.length > GymTrackDataLimits.maxWorkoutRoutineIdLength)) {
      throw const FormatException('La rutina del entrenamiento no es válida.');
    }
    if (routineName != null &&
        (routineName is! String ||
            routineName.trim().isEmpty ||
            routineName.length > GymTrackDataLimits.maxRoutineNameLength)) {
      throw const FormatException('El nombre de la rutina no es válido.');
    }
    if (rawExercises is! List || rawExercises.isEmpty) {
      throw const FormatException('El entrenamiento no contiene ejercicios.');
    }

    final session = WorkoutSession(
      id: id,
      startedAt: startedAt,
      completedAt: completedAt,
      routineId: routineId as String?,
      routineName: routineName as String?,
      exercises: List<WorkoutExerciseEntry>.unmodifiable(
        rawExercises.map((exercise) {
          if (exercise is! Map<String, dynamic>) {
            throw const FormatException(
              'El registro de un ejercicio no es válido.',
            );
          }
          return WorkoutExerciseEntry.fromMap(exercise);
        }),
      ),
    );
    session.toMap();
    return session;
  }

  Map<String, Object?> toMap() {
    if (routineId != null &&
        (routineId!.isEmpty ||
            routineId!.length > GymTrackDataLimits.maxWorkoutRoutineIdLength)) {
      throw const FormatException('La rutina del entrenamiento no es válida.');
    }
    if (routineName != null &&
        (routineName!.trim().isEmpty ||
            routineName!.length > GymTrackDataLimits.maxRoutineNameLength)) {
      throw const FormatException('El nombre de la rutina no es válido.');
    }
    if (exercises.isEmpty ||
        exercises.length > GymTrackDataLimits.maxExercisesPerWorkout ||
        exercises.map((exercise) => exercise.exerciseId).toSet().length !=
            exercises.length) {
      throw const FormatException(
        'El entrenamiento no contiene ejercicios válidos.',
      );
    }
    return {
      'startedAt': startedAt.toUtc(),
      'completedAt': completedAt.toUtc(),
      'routineId': routineId,
      'routineName': routineName,
      'exercises': exercises
          .map((exercise) => exercise.toMap())
          .toList(growable: false),
    };
  }
}
