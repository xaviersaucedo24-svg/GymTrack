import 'package:finalproject/app/app.dart';
import 'package:finalproject/features/auth/domain/auth_gateway.dart';
import 'package:finalproject/features/auth/presentation/providers/auth_providers.dart';
import 'package:finalproject/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:finalproject/features/routines/presentation/providers/routine_providers.dart';
import 'package:finalproject/features/workouts/domain/workout_analytics.dart';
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
  test('workout analytics calculate weekly counts, volume, and records', () {
    final now = DateTime(2026, 12, 1, 12);
    final recent = _session(
      completedAt: DateTime(2026, 12, 1, 10),
      sets: const [
        WorkoutSet(reps: 10, weightKg: 50),
        WorkoutSet(reps: 8, weightKg: 55),
      ],
    );
    final prior = _session(
      completedAt: DateTime(2026, 11, 29, 10),
      sets: const [WorkoutSet(reps: 12, weightKg: 45)],
    );
    final older = _session(
      completedAt: DateTime(2026, 11, 23, 10),
      sets: const [WorkoutSet(reps: 12, weightKg: 60)],
    );
    final sessions = [recent, prior, older];

    expect(WorkoutAnalytics.sessionsThisWeek(sessions, now: now), 2);
    expect(WorkoutAnalytics.totalSets(sessions), 4);
    expect(WorkoutAnalytics.totalVolumeKg(sessions), 2200);
    expect(WorkoutAnalytics.personalRecords(sessions).single.weightKg, 60);
    expect(
      WorkoutAnalytics.lastSevenDays(
        sessions,
        now: now,
      ).fold<int>(0, (total, day) => total + day.count),
      2,
    );
    expect(
      WorkoutAnalytics.exerciseProgress(
        sessions,
        'barbell-bench-press',
      ).map((point) => point.weightKg).toList(),
      [60, 45, 55],
    );
  });

  testWidgets('progress screen shows charts, records, and workout history', (
    tester,
  ) async {
    final authGateway = FakeAuthGateway(
      initialUser: const AuthUser(
        id: 'athlete-789',
        email: 'athlete@example.com',
      ),
    );
    final profileRepository = FakeUserProfileRepository();
    final routineRepository = FakeRoutineRepository();
    final workoutRepository = FakeWorkoutRepository(
      initialWorkouts: [
        _session(
          completedAt: DateTime.now(),
          sets: const [
            WorkoutSet(reps: 10, weightKg: 50),
            WorkoutSet(reps: 8, weightKg: 55),
          ],
        ),
        _session(
          completedAt: DateTime.now().subtract(const Duration(days: 2)),
          sets: const [WorkoutSet(reps: 12, weightKg: 45)],
        ),
      ],
    );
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

    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pumpAndSettle();

    final progressList = find.byType(ListView).last;
    await tester.dragUntilVisible(
      find.text('Frecuencia semanal'),
      progressList,
      const Offset(0, -250),
    );
    expect(find.text('Frecuencia semanal'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Marcas personales'),
      progressList,
      const Offset(0, -250),
    );
    expect(find.text('Marcas personales'), findsOneWidget);
    expect(find.text('55 kg'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Progresión de carga'),
      progressList,
      const Offset(0, -250),
    );
    expect(find.text('Progresión de carga'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Historial'),
      progressList,
      const Offset(0, -250),
    );
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('2 sesiones guardadas'), findsOneWidget);

    await tester.tap(find.text('Entrenamiento libre').first);
    await tester.pumpAndSettle();
    expect(
      find.text('1: 10 reps × 50 kg   ·   2: 8 reps × 55 kg'),
      findsOneWidget,
    );
  });
}

WorkoutSession _session({
  required DateTime completedAt,
  required List<WorkoutSet> sets,
}) {
  return WorkoutSession(
    startedAt: completedAt.subtract(const Duration(minutes: 50)),
    completedAt: completedAt,
    exercises: [
      WorkoutExerciseEntry(
        exerciseId: 'barbell-bench-press',
        exerciseName: 'Press de banca',
        sets: sets,
      ),
    ],
  );
}
