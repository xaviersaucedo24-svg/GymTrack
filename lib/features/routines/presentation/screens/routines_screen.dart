import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../exercises/data/exercise_catalog.dart';
import '../../../exercises/domain/exercise.dart';
import '../../domain/routine.dart';
import '../../domain/routine_repository.dart';
import '../providers/routine_providers.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tus rutinas'),
        actions: [
          IconButton(
            onPressed: () => context.push('/routines/exercises'),
            tooltip: 'Catálogo de ejercicios',
            icon: const Icon(Icons.menu_book_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/routines/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva rutina'),
      ),
      body: authState.when(
        data: (user) {
          if (user == null) {
            return const _RoutineMessage(
              icon: Icons.lock_outline_rounded,
              title: 'Inicia sesión',
              message: 'Tu cuenta es necesaria para ver tus rutinas.',
            );
          }
          return ref
              .watch(routinesProvider)
              .when(
                data: (routines) => routines.isEmpty
                    ? _EmptyRoutines(
                        onCreate: () => context.push('/routines/new'),
                      )
                    : _RoutineList(routines: routines, userId: user.id),
                error: (error, stackTrace) => _RoutineMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'No se pudieron cargar las rutinas',
                  message: 'Comprueba la conexión e inténtalo de nuevo.',
                  action: TextButton(
                    onPressed: () => ref.invalidate(routinesProvider),
                    child: const Text('Reintentar'),
                  ),
                ),
                loading: () => const Center(child: CircularProgressIndicator()),
              );
        },
        error: (error, stackTrace) => const _RoutineMessage(
          icon: Icons.error_outline_rounded,
          title: 'No se pudo validar la sesión',
          message: 'Vuelve a iniciar sesión para consultar tus rutinas.',
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _EmptyRoutines extends StatelessWidget {
  const _EmptyRoutines({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.view_list_rounded,
                  color: AppColors.accent,
                  size: 36,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Aún no tienes rutinas',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Organiza tus ejercicios en un plan listo para entrenar.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onCreate,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Crear mi primera rutina'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineList extends ConsumerWidget {
  const _RoutineList({required this.routines, required this.userId});

  final List<Routine> routines;
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 104),
      itemCount: routines.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final routine = routines[index];
        return _RoutineCard(
          routine: routine,
          onEdit: () => context.push('/routines/${routine.id}/edit'),
          onDelete: () => _confirmDelete(context, ref, routine),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Routine routine,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar rutina'),
        content: Text(
          '¿Quieres eliminar “${routine.name}”? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !context.mounted) return;

    try {
      await ref
          .read(routineRepositoryProvider)
          .deleteRoutine(userId, routine.id);
    } on RoutineFailure catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.onEdit,
    required this.onDelete,
  });

  final Routine routine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final exercises = routine.exerciseIds
        .map(ExerciseCatalog.findById)
        .whereType<Exercise>()
        .map((exercise) => exercise.name)
        .take(3)
        .join(' · ');
    final extraExercises = routine.exerciseIds.length - 3;
    final exerciseSummary = exercises.isEmpty
        ? '${routine.exerciseIds.length} ejercicios'
        : extraExercises > 0
        ? '$exercises y $extraExercises más'
        : exercises;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.fitness_center_rounded,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (routine.description.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          routine.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        exerciseSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.accent),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Opciones de rutina',
              onSelected: (value) {
                if (value == 'edit') onEdit();
                if (value == 'delete') onDelete();
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'edit',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Editar'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline_rounded),
                    title: Text('Eliminar'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineMessage extends StatelessWidget {
  const _RoutineMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
