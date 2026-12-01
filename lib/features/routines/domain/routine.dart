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

    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('El nombre de la rutina no es válido.');
    }
    if (description is! String) {
      throw const FormatException('La descripción de la rutina no es válida.');
    }
    if (exerciseIds is! List || exerciseIds.any((id) => id is! String)) {
      throw const FormatException('La selección de ejercicios no es válida.');
    }

    return Routine(
      id: id,
      name: name,
      description: description,
      exerciseIds: List<String>.unmodifiable(exerciseIds.cast<String>()),
    );
  }

  Map<String, Object?> toMap() => {
    'name': name.trim(),
    'description': description.trim(),
    'exerciseIds': exerciseIds,
  };
}
