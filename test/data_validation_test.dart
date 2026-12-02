import 'package:finalproject/core/validation/gym_track_data_limits.dart';
import 'package:finalproject/features/routines/domain/routine.dart';
import 'package:finalproject/features/workouts/domain/workout_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('routine validation', () {
    test('rejects names exceeding the persisted limit', () {
      final overlongName = List.filled(
        GymTrackDataLimits.maxRoutineNameLength + 1,
        'n',
      ).join();
      expect(
        () => Routine.fromMap('routine-1', {
          'name': overlongName,
          'description': '',
          'exerciseIds': ['bench'],
        }),
        throwsFormatException,
      );
    });

    test('rejects duplicate exercise IDs', () {
      expect(
        () => Routine.fromMap('routine-1', {
          'name': 'Upper body',
          'description': '',
          'exerciseIds': ['bench', 'bench'],
        }),
        throwsFormatException,
      );
    });
  });

  group('workout validation', () {
    test('rejects sets outside persisted repetition and weight limits', () {
      expect(
        () => WorkoutSet.fromMap({
          'reps': GymTrackDataLimits.maxRepetitionsPerSet + 1,
          'weightKg': 10,
        }),
        throwsFormatException,
      );
      expect(
        () => WorkoutSet.fromMap({
          'reps': 10,
          'weightKg': GymTrackDataLimits.maxWeightKg + 0.1,
        }),
        throwsFormatException,
      );
    });

    test('rejects duplicate exercises in a workout', () {
      expect(
        () => WorkoutSession(
          startedAt: DateTime.utc(2026, 1, 1),
          completedAt: DateTime.utc(2026, 1, 1, 1),
          exercises: List.filled(
            2,
            WorkoutExerciseEntry(
              exerciseId: 'bench',
              exerciseName: 'Bench press',
              sets: [WorkoutSet(reps: 8, weightKg: 50)],
            ),
          ),
        ).toMap(),
        throwsFormatException,
      );
    });
  });
}
