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
  testWidgets('exercise catalog searches and filters by muscle group', (
    tester,
  ) async {
    final authGateway = FakeAuthGateway(
      initialUser: const AuthUser(
        id: 'athlete-123',
        email: 'athlete@example.com',
      ),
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

    await tester.tap(find.byIcon(Icons.view_list_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Catálogo de ejercicios'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Press de banca');
    await tester.pumpAndSettle();
    expect(find.text('Press de banca'), findsWidgets);
    expect(find.text('Sentadilla con barra'), findsNothing);

    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Piernas'));
    await tester.pumpAndSettle();
    expect(find.text('Sentadilla con barra'), findsOneWidget);
    expect(find.text('Prensa de piernas'), findsOneWidget);
    expect(find.text('Press de banca'), findsNothing);
  });
}
