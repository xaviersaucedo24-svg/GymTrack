import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/validation/gym_track_data_limits.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../exercises/data/exercise_catalog.dart';
import '../../../exercises/domain/exercise.dart';
import '../../domain/routine.dart';
import '../../domain/routine_repository.dart';
import '../providers/routine_providers.dart';

class RoutineEditorScreen extends ConsumerWidget {
  const RoutineEditorScreen({this.routineId, super.key});

  final String? routineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (routineId == null) {
      return const _RoutineEditorForm();
    }

    return ref
        .watch(routinesProvider)
        .when(
          data: (routines) {
            final matches = routines.where(
              (routine) => routine.id == routineId,
            );
            if (matches.isEmpty) {
              return Scaffold(
                appBar: AppBar(title: const Text('Editar rutina')),
                body: const _EditorMessage(
                  title: 'No se encontró la rutina',
                  message:
                      'Puede que se haya eliminado desde otro dispositivo.',
                ),
              );
            }
            return _RoutineEditorForm(initialRoutine: matches.first);
          },
          error: (error, stackTrace) => Scaffold(
            appBar: AppBar(title: const Text('Editar rutina')),
            body: _EditorMessage(
              title: 'No se pudo cargar la rutina',
              message: 'Comprueba la conexión e inténtalo de nuevo.',
              action: TextButton(
                onPressed: () => ref.invalidate(routinesProvider),
                child: const Text('Reintentar'),
              ),
            ),
          ),
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Editar rutina')),
            body: const Center(child: CircularProgressIndicator()),
          ),
        );
  }
}

class _RoutineEditorForm extends ConsumerStatefulWidget {
  const _RoutineEditorForm({this.initialRoutine});

  final Routine? initialRoutine;

  @override
  ConsumerState<_RoutineEditorForm> createState() => _RoutineEditorFormState();
}

class _RoutineEditorFormState extends ConsumerState<_RoutineEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  final _searchController = TextEditingController();
  late final Set<String> _selectedExerciseIds;
  String _query = '';
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialRoutine?.name ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.initialRoutine?.description ?? '',
    );
    _selectedExerciseIds = {...?widget.initialRoutine?.exerciseIds};
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<Exercise> get _filteredExercises {
    final normalizedQuery = _query.trim().toLowerCase();
    return ExerciseCatalog.all
        .where(
          (exercise) =>
              normalizedQuery.isEmpty ||
              exercise.name.toLowerCase().contains(normalizedQuery) ||
              exercise.muscleGroup.toLowerCase().contains(normalizedQuery),
        )
        .toList(growable: false);
  }

  Future<void> _saveRoutine() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedExerciseIds.isEmpty) {
      setState(() => _errorMessage = 'Selecciona al menos un ejercicio.');
      return;
    }

    final userId = ref.read(authStateProvider).asData?.value?.id;
    if (userId == null) {
      setState(
        () => _errorMessage = 'Tu sesión expiró. Inicia sesión de nuevo.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final routine = Routine(
      id: widget.initialRoutine?.id ?? '',
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      exerciseIds: _selectedExerciseIds.toList(growable: false),
    );

    try {
      final repository = ref.read(routineRepositoryProvider);
      if (widget.initialRoutine == null) {
        await repository.createRoutine(userId, routine);
      } else {
        await repository.updateRoutine(userId, routine);
      }
      if (mounted) context.pop();
    } on RoutineFailure catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialRoutine != null;
    final visibleExercises = _filteredExercises;
    final selectedExercises = ExerciseCatalog.all
        .where((exercise) => _selectedExerciseIds.contains(exercise.id))
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar rutina' : 'Nueva rutina')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            TextFormField(
              controller: _nameController,
              maxLength: GymTrackDataLimits.maxRoutineNameLength,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre de la rutina',
                hintText: 'Ej. Tren superior',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Escribe un nombre para la rutina.';
                }
                if (value.trim().length >
                    GymTrackDataLimits.maxRoutineNameLength) {
                  return 'El nombre no puede superar '
                      '${GymTrackDataLimits.maxRoutineNameLength} caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLength: GymTrackDataLimits.maxRoutineDescriptionLength,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if ((value?.trim().length ?? 0) >
                    GymTrackDataLimits.maxRoutineDescriptionLength) {
                  return 'La descripción no puede superar '
                      '${GymTrackDataLimits.maxRoutineDescriptionLength} caracteres.';
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Ejercicios',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${_selectedExerciseIds.length} seleccionados',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Buscar ejercicio',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            if (selectedExercises.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: selectedExercises
                    .map(
                      (exercise) => InputChip(
                        label: Text(exercise.name),
                        onDeleted: _isSaving
                            ? null
                            : () => setState(
                                () => _selectedExerciseIds.remove(exercise.id),
                              ),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            const SizedBox(height: 10),
            ...visibleExercises.map((exercise) {
              final isSelected = _selectedExerciseIds.contains(exercise.id);
              return CheckboxListTile(
                value: isSelected,
                onChanged: _isSaving
                    ? null
                    : (selected) {
                        setState(() {
                          if (selected == true) {
                            _selectedExerciseIds.add(exercise.id);
                          } else {
                            _selectedExerciseIds.remove(exercise.id);
                          }
                          _errorMessage = null;
                        });
                      },
                title: Text(exercise.name),
                subtitle: Text(
                  '${exercise.muscleGroup} · ${exercise.equipment}',
                ),
                secondary: const Icon(
                  Icons.fitness_center_rounded,
                  color: AppColors.accent,
                ),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.trailing,
              );
            }),
            if (visibleExercises.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text('No hay ejercicios con esa búsqueda.'),
                ),
              ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              _RoutineFormError(message: _errorMessage!),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSaving ? null : _saveRoutine,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : Text(isEditing ? 'Guardar cambios' : 'Crear rutina'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutineFormError extends StatelessWidget {
  const _RoutineFormError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
    );
  }
}

class _EditorMessage extends StatelessWidget {
  const _EditorMessage({
    required this.title,
    required this.message,
    this.action,
  });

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
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
