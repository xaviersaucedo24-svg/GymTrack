import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/firestore_routine_repository.dart';
import '../../domain/routine.dart';
import '../../domain/routine_repository.dart';

final routineRepositoryProvider = Provider<RoutineRepository>((ref) {
  return FirestoreRoutineRepository(FirebaseFirestore.instance);
});

final routinesProvider = StreamProvider<List<Routine>>((ref) {
  final userId = ref.watch(authStateProvider).asData?.value?.id;
  if (userId == null) return const Stream<List<Routine>>.empty();

  return ref.watch(routineRepositoryProvider).watchRoutines(userId);
});
