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
  testWidgets('routines can be created, updated, and deleted', (tester) async {
    final userId = 'athlete-123';
    final authGateway = FakeAuthGateway(
      initialUser: AuthUser(id: userId, email: 'athlete@example.com'),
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
    expect(find.text('Aún no tienes rutinas'), findsOneWidget);

    await tester.tap(find.text('Crear mi primera rutina'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Empuje lunes');
    await tester.tap(find.byType(CheckboxListTile).first);

    final createButton = find.widgetWithText(FilledButton, 'Crear rutina');
    await tester.dragUntilVisible(
      createButton,
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Empuje lunes'), findsOneWidget);
    expect(find.text('Press de banca'), findsOneWidget);
    expect(routineRepository.lastWriteUserId, userId);

    await tester.tap(find.byTooltip('Opciones de rutina'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Empuje superior');
    final updateButton = find.widgetWithText(FilledButton, 'Guardar cambios');
    await tester.dragUntilVisible(
      updateButton,
      find.byType(ListView).last,
      const Offset(0, -300),
    );
    await tester.tap(updateButton);
    await tester.pumpAndSettle();
    expect(find.text('Empuje superior'), findsOneWidget);

    await tester.tap(find.byTooltip('Opciones de rutina'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes rutinas'), findsOneWidget);
  });
}
