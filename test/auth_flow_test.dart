import 'package:finalproject/app/app.dart';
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
  testWidgets('sign in and sign out update the protected app route', (
    tester,
  ) async {
    final authGateway = FakeAuthGateway();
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

    expect(find.text('Inicia sesión'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'athlete@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    final signInButton = find.widgetWithText(FilledButton, 'Iniciar sesión');
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    expect(find.text('Tu siguiente nivel\nempieza hoy.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar sesión'), findsOneWidget);

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('Inicia sesión'), findsOneWidget);
  });

  testWidgets('registration rejects mismatched passwords', (tester) async {
    final authGateway = FakeAuthGateway();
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

    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Alex Athlete');
    await tester.enterText(fields.at(1), 'athlete@example.com');
    await tester.enterText(fields.at(2), 'password123');
    await tester.enterText(fields.at(3), 'different123');
    final createButton = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(createButton);
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(find.text('Crea tu cuenta'), findsOneWidget);
  });
}
