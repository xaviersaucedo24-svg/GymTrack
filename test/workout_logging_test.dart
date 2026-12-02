import 'package:finalproject/app/app.dart';
import 'package:finalproject/features/auth/domain/auth_gateway.dart';
import 'package:finalproject/features/auth/presentation/providers/auth_providers.dart';
import 'package:finalproject/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:finalproject/features/routines/presentation/providers/routine_providers.dart';
import 'package:finalproject/features/workouts/domain/workout_session.dart';
import 'package:finalproject/features/workouts/presentation/providers/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_auth_gateway.dart';
import 'support/fake_routine_repository.dart';
import 'support/fake_user_profile_repository.dart';
import 'support/fake_workout_repository.dart';

void main() {
  testWidgets('a free workout saves exercise sets for the signed-in user', (
    tester,
  ) async {
    const userId = 'athlete-456';
    final authGateway = FakeAuthGateway(
      initialUser: const AuthUser(id: userId, email: 'athlete@example.com'),
    );
    final profileRepository = FakeUserProfileRepository();
    final routineRepository = FakeRoutineRepository();
    final workoutRepository = FakeWorkoutRepository();
    addTearDown(authGateway.dispose);
    addTearDown(profileRepository.dispose);
    addTearDown(routineRepository.dispose);
    addTearDown(workoutRepository.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authGatewayProvider.overrideWithValue(authGateway),
          userProfileRepositoryProvider.overrideWithValue(profileRepository),
          routineRepositoryProvider.overrideWithValue(routineRepository),
          workoutRepositoryProvider.overrideWithValue(workoutRepository),
        ],
        child: const GymTrackApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.fitness_center_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar entrenamiento libre'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finalizar y guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Añade al menos un ejercicio.'), findsOneWidget);
    expect(workoutRepository.savedWorkout, isNull);

    await tester.tap(find.text('Añadir ejercicio'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Press de banca'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir (1)'));
    await tester.pumpAndSettle();

    final inputFields = find.byType(TextField);
    await tester.enterText(inputFields.at(0), '10');
    await tester.enterText(inputFields.at(1), '40.5');
    await tester.tap(find.text('Añadir serie'));
    await tester.pumpAndSettle();
    final updatedFields = find.byType(TextField);
    await tester.enterText(updatedFields.at(2), '8');
    await tester.enterText(updatedFields.at(3), '45');

    await tester.tap(find.text('Finalizar y guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Entrenamiento guardado. ¡Buen trabajo!'), findsOneWidget);
    expect(workoutRepository.lastUserId, userId);
    final savedWorkout = workoutRepository.savedWorkout!;
    expect(savedWorkout.exercises, hasLength(1));
    expect(savedWorkout.exercises.single.exerciseId, 'barbell-bench-press');
    expect(savedWorkout.exercises.single.sets, hasLength(2));
    expect(savedWorkout.exercises.single.sets.first.reps, 10);
    expect(savedWorkout.exercises.single.sets.first.weightKg, 40.5);
    expect(savedWorkout.exercises.single.sets.last.reps, 8);
    expect(savedWorkout.exercises.single.sets.last.weightKg, 45);
  });

  test('workout document map retains completed exercise and set values', () {
    final workout = WorkoutSession(
      startedAt: DateTime.utc(2026, 12, 1, 18),
      completedAt: DateTime.utc(2026, 12, 1, 19),
      exercises: const [
        WorkoutExerciseEntry(
          exerciseId: 'barbell-bench-press',
          exerciseName: 'Press de banca',
          sets: [WorkoutSet(reps: 8, weightKg: 50)],
        ),
      ],
    );

    final map = workout.toMap();
    expect(map['startedAt'], DateTime.utc(2026, 12, 1, 18));
    expect(map['completedAt'], DateTime.utc(2026, 12, 1, 19));
    final exercises = map['exercises']! as List<Map<String, Object>>;
    final sets = exercises.single['sets']! as List<Map<String, Object>>;
    expect(sets.single, {'reps': 8, 'weightKg': 50.0});

    final restored = WorkoutSession.fromMap(
      'workout-1',
      Map<String, dynamic>.from(map),
    );
    expect(restored.id, 'workout-1');
    expect(restored.completedAt, DateTime.utc(2026, 12, 1, 19));
    expect(restored.exercises.single.sets.single.weightKg, 50);
  });
}
