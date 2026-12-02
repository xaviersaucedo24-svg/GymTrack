import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/firestore_workout_repository.dart';
import '../../domain/workout_repository.dart';
import '../../domain/workout_session.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final workoutRepositoryProvider = Provider<WorkoutRepository>((ref) {
  return FirestoreWorkoutRepository(FirebaseFirestore.instance);
});

final workoutsProvider = StreamProvider<List<WorkoutSession>>((ref) {
  final userId = ref.watch(authStateProvider).asData?.value?.id;
  if (userId == null) return const Stream<List<WorkoutSession>>.empty();

  return ref.watch(workoutRepositoryProvider).watchWorkouts(userId);
});
