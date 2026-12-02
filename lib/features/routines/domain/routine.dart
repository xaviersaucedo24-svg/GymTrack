import '../../../core/validation/gym_track_data_limits.dart';

class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.description,
    required this.exerciseIds,
  });

  final String id;
  final String name;
  final String description;
  final List<String> exerciseIds;

  factory Routine.fromMap(String id, Map<String, dynamic> data) {
    final name = data['name'];
    final description = data['description'];
    final exerciseIds = data['exerciseIds'];

    if (name is! String ||
        name.trim().isEmpty ||
        name.trim().length > GymTrackDataLimits.maxRoutineNameLength) {
      throw const FormatException('El nombre de la rutina no es válido.');
    }
    if (description is! String ||
        description.trim().length >
            GymTrackDataLimits.maxRoutineDescriptionLength) {
      throw const FormatException('La descripción de la rutina no es válida.');
    }
    if (exerciseIds is! List ||
        exerciseIds.isEmpty ||
        exerciseIds.length > GymTrackDataLimits.maxExercisesPerRoutine ||
        exerciseIds.any(
          (id) =>
              id is! String ||
              id.trim().isEmpty ||
              id != id.trim() ||
              id.length > GymTrackDataLimits.maxExerciseIdLength,
        )) {
      throw const FormatException('La selección de ejercicios no es válida.');
    }
    final normalizedExerciseIds = exerciseIds.cast<String>();
    if (normalizedExerciseIds.toSet().length != normalizedExerciseIds.length) {
      throw const FormatException('La selección de ejercicios no es válida.');
    }

    final routine = Routine(
      id: id,
      name: name,
      description: description,
      exerciseIds: List<String>.unmodifiable(normalizedExerciseIds),
    );
    routine._validate();
    return routine;
  }

  Map<String, Object?> toMap() {
    _validate();
    return {
      'name': name.trim(),
      'description': description.trim(),
      'exerciseIds': exerciseIds,
    };
  }

  void _validate() {
    if (name.trim().isEmpty ||
        name.trim().length > GymTrackDataLimits.maxRoutineNameLength) {
      throw const FormatException('El nombre de la rutina no es válido.');
    }
    if (description.trim().length >
        GymTrackDataLimits.maxRoutineDescriptionLength) {
      throw const FormatException('La descripción de la rutina no es válida.');
    }
    if (exerciseIds.isEmpty ||
        exerciseIds.length > GymTrackDataLimits.maxExercisesPerRoutine ||
        exerciseIds.any(
          (id) =>
              id.trim().isEmpty ||
              id != id.trim() ||
              id.length > GymTrackDataLimits.maxExerciseIdLength,
        ) ||
        exerciseIds.toSet().length != exerciseIds.length) {
      throw const FormatException('La selección de ejercicios no es válida.');
    }
  }
}
