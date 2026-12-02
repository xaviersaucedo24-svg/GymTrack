import 'package:finalproject/app/app.dart';
import 'package:finalproject/features/auth/domain/auth_gateway.dart';
import 'package:finalproject/features/auth/presentation/providers/auth_providers.dart';
import 'package:finalproject/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:finalproject/features/routines/presentation/providers/routine_providers.dart';
import 'package:finalproject/features/workouts/presentation/providers/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_auth_gateway.dart';
import 'support/fake_routine_repository.dart';
import 'support/fake_user_profile_repository.dart';
import 'support/fake_workout_repository.dart';

void main() {
  testWidgets('bottom navigation opens the main GymTrack sections', (
    tester,
  ) async {
    final authGateway = FakeAuthGateway(
      initialUser: const AuthUser(id: 'test-user', email: 'test@gymtrack.app'),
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

    expect(profileRepository.lastWatchedUserId, 'test-user');
    expect(find.text('HOLA, ATHLETE'), findsOneWidget);
    expect(find.text('Tu siguiente nivel\nempieza hoy.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Tus rutinas'), findsWidgets);

    await tester.tap(find.byIcon(Icons.fitness_center_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Entrenamiento'), findsWidgets);

    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Tu progreso'), findsWidgets);
  });
}
