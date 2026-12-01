import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/exercise_catalog.dart';
import '../../domain/exercise.dart';

class ExerciseCatalogScreen extends StatefulWidget {
  const ExerciseCatalogScreen({super.key});

  @override
  State<ExerciseCatalogScreen> createState() => _ExerciseCatalogScreenState();
}

class _ExerciseCatalogScreenState extends State<ExerciseCatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _selectedMuscleGroup;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Exercise> get _filteredExercises {
    final normalizedQuery = _query.trim().toLowerCase();
    return ExerciseCatalog.all
        .where((exercise) {
          final matchesGroup =
              _selectedMuscleGroup == null ||
              exercise.muscleGroup == _selectedMuscleGroup;
          final matchesQuery =
              normalizedQuery.isEmpty ||
              exercise.name.toLowerCase().contains(normalizedQuery) ||
              exercise.muscleGroup.toLowerCase().contains(normalizedQuery) ||
              exercise.equipment.toLowerCase().contains(normalizedQuery);
          return matchesGroup && matchesQuery;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final groups = ['Todos', ...ExerciseCatalog.muscleGroups];
    final exercises = _filteredExercises;

    return Scaffold(
      appBar: AppBar(title: const Text('Catálogo de ejercicios')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Buscar ejercicio o equipo',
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
          const SizedBox(height: 16),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: groups.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final group = groups[index];
                final value = group == 'Todos' ? null : group;
                return ChoiceChip(
                  label: Text(group),
                  selected: _selectedMuscleGroup == value,
                  onSelected: (_) =>
                      setState(() => _selectedMuscleGroup = value),
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '${exercises.length} ejercicios',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (exercises.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('No hay ejercicios con esos filtros.')),
            )
          else
            ...exercises.map((exercise) => _ExerciseCard(exercise: exercise)),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                _iconFor(exercise.muscleGroup),
                color: AppColors.accent,
                size: 21,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${exercise.muscleGroup} · ${exercise.equipment}',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.accent),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    exercise.description,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String muscleGroup) {
    return switch (muscleGroup) {
      'Pecho' => Icons.accessibility_new_rounded,
      'Espalda' => Icons.airline_seat_recline_extra_rounded,
      'Piernas' => Icons.directions_run_rounded,
      'Hombros' => Icons.sports_gymnastics_rounded,
      'Brazos' => Icons.fitness_center_rounded,
      _ => Icons.self_improvement_rounded,
    };
  }
}
