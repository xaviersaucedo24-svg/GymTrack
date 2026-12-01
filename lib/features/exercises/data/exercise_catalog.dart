import '../domain/exercise.dart';

class ExerciseCatalog {
  ExerciseCatalog._();

  static const List<Exercise> all = [
    Exercise(
      id: 'barbell-bench-press',
      name: 'Press de banca',
      muscleGroup: 'Pecho',
      equipment: 'Barra y banco',
      description:
          'Empuja la barra desde el pecho manteniendo los pies firmes.',
    ),
    Exercise(
      id: 'incline-dumbbell-press',
      name: 'Press inclinado con mancuernas',
      muscleGroup: 'Pecho',
      equipment: 'Mancuernas y banco inclinado',
      description: 'Baja las mancuernas con control y empuja hacia arriba.',
    ),
    Exercise(
      id: 'cable-chest-fly',
      name: 'Aperturas en polea',
      muscleGroup: 'Pecho',
      equipment: 'Poleas',
      description: 'Junta las manos frente al pecho con los codos ligeramente flexionados.',
    ),
    Exercise(
      id: 'lat-pulldown',
      name: 'Jalón al pecho',
      muscleGroup: 'Espalda',
      equipment: 'Polea alta',
      description:
          'Lleva la barra hacia la parte alta del pecho sin balancearte.',
    ),
    Exercise(
      id: 'seated-cable-row',
      name: 'Remo sentado',
      muscleGroup: 'Espalda',
      equipment: 'Polea baja',
      description: 'Lleva el agarre hacia el torso y junta los omóplatos.',
    ),
    Exercise(
      id: 'dumbbell-row',
      name: 'Remo con mancuerna',
      muscleGroup: 'Espalda',
      equipment: 'Mancuerna y banco',
      description:
          'Tira de la mancuerna hacia la cadera con la espalda estable.',
    ),
    Exercise(
      id: 'barbell-squat',
      name: 'Sentadilla con barra',
      muscleGroup: 'Piernas',
      equipment: 'Barra y rack',
      description: 'Desciende con control y mantén el torso firme.',
    ),
    Exercise(
      id: 'leg-press',
      name: 'Prensa de piernas',
      muscleGroup: 'Piernas',
      equipment: 'Máquina de prensa',
      description: 'Baja la plataforma hasta un rango cómodo y empuja sin bloquear las rodillas.',
    ),
    Exercise(
      id: 'romanian-deadlift',
      name: 'Peso muerto rumano',
      muscleGroup: 'Piernas',
      equipment: 'Barra o mancuernas',
      description: 'Lleva la cadera atrás y baja el peso cerca de las piernas.',
    ),
    Exercise(
      id: 'dumbbell-shoulder-press',
      name: 'Press de hombros',
      muscleGroup: 'Hombros',
      equipment: 'Mancuernas',
      description:
          'Empuja las mancuernas sobre la cabeza sin arquear la espalda.',
    ),
    Exercise(
      id: 'lateral-raise',
      name: 'Elevaciones laterales',
      muscleGroup: 'Hombros',
      equipment: 'Mancuernas',
      description:
          'Eleva los brazos hacia los lados con un movimiento controlado.',
    ),
    Exercise(
      id: 'face-pull',
      name: 'Face pull',
      muscleGroup: 'Hombros',
      equipment: 'Polea y cuerda',
      description: 'Lleva la cuerda hacia la cara manteniendo los codos altos.',
    ),
    Exercise(
      id: 'barbell-curl',
      name: 'Curl de bíceps',
      muscleGroup: 'Brazos',
      equipment: 'Barra',
      description: 'Flexiona los codos sin balancear el torso.',
    ),
    Exercise(
      id: 'triceps-pushdown',
      name: 'Extensión de tríceps en polea',
      muscleGroup: 'Brazos',
      equipment: 'Polea alta',
      description: 'Extiende los codos manteniéndolos cerca del cuerpo.',
    ),
    Exercise(
      id: 'dumbbell-hammer-curl',
      name: 'Curl martillo',
      muscleGroup: 'Brazos',
      equipment: 'Mancuernas',
      description: 'Eleva las mancuernas con agarre neutro y sin impulso.',
    ),
    Exercise(
      id: 'front-plank',
      name: 'Plancha frontal',
      muscleGroup: 'Core',
      equipment: 'Peso corporal',
      description: 'Mantén el cuerpo alineado y el abdomen activo.',
    ),
    Exercise(
      id: 'cable-crunch',
      name: 'Crunch en polea',
      muscleGroup: 'Core',
      equipment: 'Polea alta y cuerda',
      description: 'Flexiona el tronco llevando las costillas hacia la pelvis.',
    ),
    Exercise(
      id: 'hanging-knee-raise',
      name: 'Elevación de rodillas',
      muscleGroup: 'Core',
      equipment: 'Barra de dominadas',
      description: 'Eleva las rodillas sin balancear el cuerpo.',
    ),
  ];

  static List<String> get muscleGroups =>
      all.map((exercise) => exercise.muscleGroup).toSet().toList();

  static Exercise? findById(String id) {
    for (final exercise in all) {
      if (exercise.id == id) return exercise;
    }
    return null;
  }
}
