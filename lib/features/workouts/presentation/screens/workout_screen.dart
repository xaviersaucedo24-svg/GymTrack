import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/validation/gym_track_data_limits.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../exercises/data/exercise_catalog.dart';
import '../../../exercises/domain/exercise.dart';
import '../../../routines/domain/routine.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../domain/workout_repository.dart';
import '../../domain/workout_session.dart';
import '../providers/workout_providers.dart';

class WorkoutScreen extends ConsumerStatefulWidget {
  const WorkoutScreen({super.key});

  @override
  ConsumerState<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends ConsumerState<WorkoutScreen> {
  String? _selectedRoutineId;
  Routine? _activeRoutine;
  DateTime? _startedAt;
  List<_ExerciseDraft> _exerciseDrafts = [];
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void dispose() {
    _disposeDrafts(_exerciseDrafts);
    super.dispose();
  }

  void _startWorkout({Routine? routine}) {
    _disposeDrafts(_exerciseDrafts);
    setState(() {
      _startedAt = DateTime.now();
      _activeRoutine = routine;
      _exerciseDrafts = routine == null
          ? []
          : routine.exerciseIds
                .map(ExerciseCatalog.findById)
                .whereType<Exercise>()
                .map(_ExerciseDraft.new)
                .toList();
      _errorMessage = null;
    });
  }

  void _addSet(_ExerciseDraft draft) {
    if (draft.sets.length >= GymTrackDataLimits.maxSetsPerExercise) {
      setState(
        () => _errorMessage =
            'Cada ejercicio admite hasta '
            '${GymTrackDataLimits.maxSetsPerExercise} series.',
      );
      return;
    }
    setState(() {
      draft.sets.add(_SetDraft());
      _errorMessage = null;
    });
  }

  void _removeSet(_ExerciseDraft draft, _SetDraft set) {
    if (draft.sets.length <= 1) return;
    setState(() {
      draft.sets.remove(set);
      set.dispose();
      _errorMessage = null;
    });
  }

  Future<void> _addExercises() async {
    final selectedIds = await showDialog<Set<String>>(
      context: context,
      builder: (context) => _ExercisePickerDialog(
        excludedIds: _exerciseDrafts.map((draft) => draft.exercise.id).toSet(),
      ),
    );
    if (selectedIds == null || !mounted) return;

    final exercises = selectedIds
        .map(ExerciseCatalog.findById)
        .whereType<Exercise>();
    setState(() {
      _exerciseDrafts.addAll(exercises.map(_ExerciseDraft.new));
      _errorMessage = null;
    });
  }

  Future<void> _finishWorkout() async {
    final userId = ref.read(authStateProvider).asData?.value?.id;
    if (userId == null) {
      setState(
        () => _errorMessage = 'Tu sesión expiró. Inicia sesión de nuevo.',
      );
      return;
    }

    if (_exerciseDrafts.isEmpty) {
      setState(() => _errorMessage = 'Añade al menos un ejercicio.');
      return;
    }

    final exerciseEntries = <WorkoutExerciseEntry>[];
    for (final draft in _exerciseDrafts) {
      if (draft.sets.isEmpty) {
        setState(
          () =>
              _errorMessage = 'Cada ejercicio debe incluir al menos una serie.',
        );
        return;
      }
      if (draft.sets.length > GymTrackDataLimits.maxSetsPerExercise) {
        setState(
          () => _errorMessage =
              'Cada ejercicio admite hasta '
              '${GymTrackDataLimits.maxSetsPerExercise} series.',
        );
        return;
      }

      final sets = <WorkoutSet>[];
      for (var index = 0; index < draft.sets.length; index++) {
        final set = draft.sets[index];
        final reps = int.tryParse(set.repsController.text.trim());
        final weight = double.tryParse(
          set.weightController.text.trim().replaceAll(',', '.'),
        );
        if (reps == null ||
            reps <= 0 ||
            reps > GymTrackDataLimits.maxRepetitionsPerSet) {
          setState(
            () => _errorMessage =
                'Ingresa entre 1 y '
                '${GymTrackDataLimits.maxRepetitionsPerSet} repeticiones en '
                '${draft.exercise.name}, serie ${index + 1}.',
          );
          return;
        }
        if (weight == null ||
            !weight.isFinite ||
            weight < 0 ||
            weight > GymTrackDataLimits.maxWeightKg) {
          setState(
            () => _errorMessage =
                'Ingresa un peso entre 0 y '
                '${GymTrackDataLimits.maxWeightKg} kg en '
                '${draft.exercise.name}, serie ${index + 1}.',
          );
          return;
        }
        sets.add(WorkoutSet(reps: reps, weightKg: weight));
      }

      exerciseEntries.add(
        WorkoutExerciseEntry(
          exerciseId: draft.exercise.id,
          exerciseName: draft.exercise.name,
          sets: sets,
        ),
      );
    }

    final session = WorkoutSession(
      startedAt: _startedAt!,
      completedAt: DateTime.now(),
      routineId: _activeRoutine?.id,
      routineName: _activeRoutine?.name,
      exercises: exerciseEntries,
    );

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      await ref.read(workoutRepositoryProvider).saveWorkout(userId, session);
      if (!mounted) return;
      _disposeDrafts(_exerciseDrafts);
      setState(() {
        _exerciseDrafts = [];
        _startedAt = null;
        _activeRoutine = null;
        _selectedRoutineId = null;
        _isSaving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Entrenamiento guardado. ¡Buen trabajo!')),
      );
    } on WorkoutFailure catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isSaving = false;
        });
      }
    }
  }

  Routine? _selectedRoutine(WidgetRef ref) {
    final routines =
        ref.read(routinesProvider).asData?.value ?? const <Routine>[];
    for (final routine in routines) {
      if (routine.id == _selectedRoutineId) return routine;
    }
    return null;
  }

  Future<void> _cancelWorkout() async {
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar entrenamiento'),
        content: const Text(
          'Se perderán las series que aún no hayas guardado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir entrenando'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (shouldDiscard != true || !mounted) return;

    _disposeDrafts(_exerciseDrafts);
    setState(() {
      _exerciseDrafts = [];
      _startedAt = null;
      _activeRoutine = null;
      _selectedRoutineId = null;
      _errorMessage = null;
    });
  }

  void _disposeDrafts(List<_ExerciseDraft> drafts) {
    for (final draft in drafts) {
      draft.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final routineState = ref.watch(routinesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_startedAt == null ? 'Entrenamiento' : 'Sesión en curso'),
        actions: [
          if (_startedAt != null)
            IconButton(
              onPressed: _isSaving ? null : _cancelWorkout,
              tooltip: 'Descartar entrenamiento',
              icon: const Icon(Icons.close_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: authState.when(
        data: (user) {
          if (user == null) {
            return const _WorkoutEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Inicia sesión',
              message: 'Tu cuenta es necesaria para guardar entrenamientos.',
            );
          }
          return _startedAt == null
              ? _buildStartView(routineState)
              : _buildActiveWorkout();
        },
        error: (error, stackTrace) => const _WorkoutEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'No se pudo validar la sesión',
          message: 'Vuelve a iniciar sesión para registrar tu entrenamiento.',
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _buildStartView(AsyncValue<List<Routine>> routineState) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              colors: [Color(0xFF252A19), Color(0xFF171914)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.fitness_center_rounded,
                color: AppColors.accent,
                size: 30,
              ),
              const SizedBox(height: 16),
              Text(
                'Cada repetición cuenta.',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                'Elige una rutina o empieza una sesión libre. Registra tus series, '
                'repeticiones y peso al terminar cada ejercicio.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary, height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Entrenar con una rutina',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        routineState.when(
          data: (routines) => routines.isEmpty
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Aún no tienes rutinas. Puedes iniciar una sesión libre.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : DropdownButtonFormField<String>(
                  initialValue: _selectedRoutineId,
                  decoration: const InputDecoration(
                    labelText: 'Selecciona una rutina',
                    prefixIcon: Icon(Icons.view_list_rounded),
                  ),
                  items: routines
                      .map(
                        (routine) => DropdownMenuItem(
                          value: routine.id,
                          child: Text(
                            routine.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (value) =>
                      setState(() => _selectedRoutineId = value),
                ),
          error: (error, stackTrace) => Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_rounded, color: AppColors.error),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('No se pudieron cargar tus rutinas.'),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(routinesProvider),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
          loading: () => const LinearProgressIndicator(),
        ),
        if (_selectedRoutineId != null) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () {
              final routine = _selectedRoutine(ref);
              if (routine != null) _startWorkout(routine: routine);
            },
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('Iniciar rutina'),
          ),
        ],
        const SizedBox(height: 22),
        OutlinedButton.icon(
          onPressed: () => _startWorkout(),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Empezar entrenamiento libre'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            foregroundColor: AppColors.accent,
            side: const BorderSide(color: AppColors.accent),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveWorkout() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'Iniciada ${TimeOfDay.fromDateTime(_startedAt!).format(context)}',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (_exerciseDrafts.isEmpty)
          const _WorkoutEmptyState(
            icon: Icons.playlist_add_rounded,
            title: 'Añade ejercicios',
            message: 'Selecciona qué ejercicios vas a realizar hoy.',
          )
        else
          ..._exerciseDrafts.asMap().entries.map(
            (entry) => _WorkoutExerciseCard(
              index: entry.key,
              draft: entry.value,
              isSaving: _isSaving,
              onAddSet: () => _addSet(entry.value),
              onRemoveSet: (set) => _removeSet(entry.value, set),
              onRemoveExercise: () {
                setState(() {
                  final draft = _exerciseDrafts.removeAt(entry.key);
                  draft.dispose();
                  _errorMessage = null;
                });
              },
              onSetChanged: () => setState(() => _errorMessage = null),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _addExercises,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Añadir ejercicio'),
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: 16),
          _WorkoutError(message: _errorMessage!),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _isSaving ? null : _finishWorkout,
          icon: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
              : const Icon(Icons.check_rounded),
          label: Text(_isSaving ? 'Guardando...' : 'Finalizar y guardar'),
        ),
      ],
    );
  }
}

class _ExerciseDraft {
  _ExerciseDraft(this.exercise) : sets = [_SetDraft()];

  final Exercise exercise;
  final List<_SetDraft> sets;

  void dispose() {
    for (final set in sets) {
      set.dispose();
    }
  }
}

class _SetDraft {
  final repsController = TextEditingController();
  final weightController = TextEditingController();

  void dispose() {
    repsController.dispose();
    weightController.dispose();
  }
}

class _WorkoutExerciseCard extends StatelessWidget {
  const _WorkoutExerciseCard({
    required this.index,
    required this.draft,
    required this.isSaving,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onRemoveExercise,
    required this.onSetChanged,
  });

  final int index;
  final _ExerciseDraft draft;
  final bool isSaving;
  final VoidCallback onAddSet;
  final ValueChanged<_SetDraft> onRemoveSet;
  final VoidCallback onRemoveExercise;
  final VoidCallback onSetChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EJERCICIO ${index + 1}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        draft.exercise.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isSaving ? null : onRemoveExercise,
                  tooltip: 'Quitar ejercicio',
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                SizedBox(width: 32, child: Text('#')),
                Expanded(child: Text('Repeticiones')),
                SizedBox(width: 12),
                Expanded(child: Text('Peso (kg)')),
                SizedBox(width: 40),
              ],
            ),
            const SizedBox(height: 8),
            ...draft.sets.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${entry.key + 1}',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: entry.value.repsController,
                        enabled: !isSaving,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => onSetChanged(),
                        decoration: const InputDecoration(
                          hintText: '0',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: entry.value.weightController,
                        enabled: !isSaving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*([.,]\d{0,2})?$'),
                          ),
                        ],
                        onChanged: (_) => onSetChanged(),
                        decoration: const InputDecoration(
                          hintText: '0',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      child: IconButton(
                        onPressed: isSaving || draft.sets.length <= 1
                            ? null
                            : () => onRemoveSet(entry.value),
                        tooltip: 'Quitar serie',
                        icon: const Icon(Icons.remove_circle_outline),
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: isSaving ? null : onAddSet,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Añadir serie'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExercisePickerDialog extends StatefulWidget {
  const _ExercisePickerDialog({required this.excludedIds});

  final Set<String> excludedIds;

  @override
  State<_ExercisePickerDialog> createState() => _ExercisePickerDialogState();
}

class _ExercisePickerDialogState extends State<_ExercisePickerDialog> {
  final _searchController = TextEditingController();
  final Set<String> _selectedIds = {};
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final exercises = ExerciseCatalog.all
        .where(
          (exercise) =>
              !widget.excludedIds.contains(exercise.id) &&
              (query.isEmpty ||
                  exercise.name.toLowerCase().contains(query) ||
                  exercise.muscleGroup.toLowerCase().contains(query)),
        )
        .toList(growable: false);

    return AlertDialog(
      title: const Text('Añadir ejercicios'),
      content: SizedBox(
        width: 440,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Buscar ejercicio',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: exercises.isEmpty
                  ? const Center(
                      child: Text('No hay ejercicios con esa búsqueda.'),
                    )
                  : ListView.builder(
                      itemCount: exercises.length,
                      itemBuilder: (context, index) {
                        final exercise = exercises[index];
                        return CheckboxListTile(
                          value: _selectedIds.contains(exercise.id),
                          onChanged: (selected) {
                            setState(() {
                              if (selected == true) {
                                _selectedIds.add(exercise.id);
                              } else {
                                _selectedIds.remove(exercise.id);
                              }
                            });
                          },
                          title: Text(exercise.name),
                          subtitle: Text(exercise.muscleGroup),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.trailing,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _selectedIds.isEmpty
              ? null
              : () => Navigator.pop(context, Set<String>.of(_selectedIds)),
          child: Text('Añadir (${_selectedIds.length})'),
        ),
      ],
    );
  }
}

class _WorkoutEmptyState extends StatelessWidget {
  const _WorkoutEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.textSecondary),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutError extends StatelessWidget {
  const _WorkoutError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
