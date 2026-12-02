import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/workout_analytics.dart';
import '../../domain/workout_session.dart';
import '../providers/workout_providers.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});

  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  String? _selectedExerciseId;

  @override
  Widget build(BuildContext context) {
    final workoutsState = ref.watch(workoutsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tu progreso')),
      body: workoutsState.when(
        data: (sessions) => sessions.isEmpty
            ? _EmptyProgress(onStartWorkout: () => context.go('/workout'))
            : _buildProgress(sessions),
        error: (error, stackTrace) =>
            _ProgressError(onRetry: () => ref.invalidate(workoutsProvider)),
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _buildProgress(List<WorkoutSession> sessions) {
    final records = WorkoutAnalytics.personalRecords(sessions);
    final exerciseNames = <String, String>{};
    for (final session in sessions) {
      for (final exercise in session.exercises) {
        exerciseNames.putIfAbsent(
          exercise.exerciseId,
          () => exercise.exerciseName,
        );
      }
    }
    final exercises = exerciseNames.entries.toList()
      ..sort((first, second) => first.value.compareTo(second.value));
    if (exercises.isNotEmpty &&
        !exerciseNames.containsKey(_selectedExerciseId)) {
      _selectedExerciseId = exercises.first.key;
    }
    final selectedExerciseId = _selectedExerciseId;
    final progression = selectedExerciseId == null
        ? const <ExerciseProgressPoint>[]
        : WorkoutAnalytics.exerciseProgress(sessions, selectedExerciseId);
    final activities = WorkoutAnalytics.lastSevenDays(
      sessions,
      now: DateTime.now(),
    );
    final now = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        Text(
          'Tus números, tu progreso.',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Un resumen basado en tus entrenamientos registrados.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        _SummaryCards(sessions: sessions, now: now),
        const SizedBox(height: 24),
        _SectionHeading(
          title: 'Frecuencia semanal',
          subtitle: 'Entrenamientos en los últimos 7 días',
        ),
        const SizedBox(height: 12),
        _WeeklyActivityChart(activities: activities),
        const SizedBox(height: 24),
        _SectionHeading(
          title: 'Marcas personales',
          subtitle: 'Tu serie más pesada por ejercicio',
        ),
        const SizedBox(height: 12),
        if (records.isEmpty)
          const _EmptySectionCard(
            message: 'Aún no hay series con las que calcular marcas.',
          )
        else
          ...records.map((record) => _PersonalRecordCard(record: record)),
        const SizedBox(height: 24),
        _SectionHeading(
          title: 'Progresión de carga',
          subtitle: 'Peso máximo registrado por sesión',
        ),
        const SizedBox(height: 12),
        if (exercises.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            initialValue: selectedExerciseId,
            decoration: const InputDecoration(
              labelText: 'Ejercicio',
              prefixIcon: Icon(Icons.fitness_center_rounded),
            ),
            items: exercises
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(growable: false),
            onChanged: (value) => setState(() => _selectedExerciseId = value),
          ),
          const SizedBox(height: 12),
          _ExerciseProgressChart(points: progression),
        ],
        const SizedBox(height: 24),
        _SectionHeading(
          title: 'Historial',
          subtitle: '${sessions.length} sesiones guardadas',
        ),
        const SizedBox(height: 12),
        ...sessions.map((session) => _WorkoutHistoryCard(session: session)),
      ],
    );
  }
}

class _SummaryCards extends StatelessWidget {
  const _SummaryCards({required this.sessions, required this.now});

  final List<WorkoutSession> sessions;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final weeklyCount = WorkoutAnalytics.sessionsThisWeek(sessions, now: now);
    final sets = WorkoutAnalytics.totalSets(sessions);
    final volume = WorkoutAnalytics.totalVolumeKg(sessions);

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.65,
      children: [
        _SummaryCard(
          label: 'Sesiones',
          value: '${sessions.length}',
          detail: '$weeklyCount esta semana',
          icon: Icons.bolt_rounded,
        ),
        _SummaryCard(
          label: 'Series registradas',
          value: '$sets',
          detail: 'en total',
          icon: Icons.format_list_numbered_rounded,
        ),
        _SummaryCard(
          label: 'Volumen movido',
          value: '${_formatNumber(volume)} kg',
          detail: 'peso × repeticiones',
          icon: Icons.fitness_center_rounded,
        ),
        _SummaryCard(
          label: 'Marcas',
          value: '${WorkoutAnalytics.personalRecords(sessions).length}',
          detail: 'ejercicios registrados',
          icon: Icons.emoji_events_outlined,
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _WeeklyActivityChart extends StatelessWidget {
  const _WeeklyActivityChart({required this.activities});

  final List<WorkoutDayActivity> activities;

  @override
  Widget build(BuildContext context) {
    final highestCount = activities.fold<int>(
      0,
      (highest, activity) =>
          activity.count > highest ? activity.count : highest,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 12),
        child: SizedBox(
          height: 190,
          child: BarChart(
            BarChartData(
              maxY: (highestCount + 1).toDouble(),
              minY: 0,
              barGroups: activities.indexed
                  .map(
                    (entry) => BarChartGroupData(
                      x: entry.$1,
                      barRods: [
                        BarChartRodData(
                          toY: entry.$2.count.toDouble(),
                          color: AppColors.accent,
                          width: 18,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ],
                    ),
                  )
                  .toList(growable: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) =>
                    FlLine(color: AppColors.border, strokeWidth: 0.8),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    interval: 1,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        value.toInt().toString(),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= activities.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          activities[index].label,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
      ),
    );
  }
}

class _ExerciseProgressChart extends StatelessWidget {
  const _ExerciseProgressChart({required this.points});

  final List<ExerciseProgressPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const _EmptySectionCard(
        message: 'No hay registros para mostrar en este ejercicio.',
      );
    }
    final maxWeight = points.fold<double>(
      0,
      (maximum, point) => point.weightKg > maximum ? point.weightKg : maximum,
    );
    final maxY = maxWeight == 0 ? 1.0 : maxWeight * 1.15;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 12),
        child: SizedBox(
          height: 210,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: points.length > 1 ? (points.length - 1).toDouble() : 1,
              minY: 0,
              maxY: maxY,
              lineBarsData: [
                LineChartBarData(
                  spots: points.indexed
                      .map(
                        (entry) =>
                            FlSpot(entry.$1.toDouble(), entry.$2.weightKg),
                      )
                      .toList(growable: false),
                  color: AppColors.accent,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: AppColors.accent.withValues(alpha: 0.12),
                  ),
                ),
              ],
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) =>
                    FlLine(color: AppColors.border, strokeWidth: 0.8),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 42,
                    getTitlesWidget: (value, meta) => SideTitleWidget(
                      meta: meta,
                      child: Text(
                        _formatNumber(value),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    interval: points.length > 4
                        ? (points.length / 4).ceilToDouble()
                        : 1,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= points.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          _shortDate(points[index].completedAt),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            duration: const Duration(milliseconds: 250),
          ),
        ),
      ),
    );
  }
}

class _PersonalRecordCard extends StatelessWidget {
  const _PersonalRecordCard({required this.record});

  final WorkoutPersonalRecord record;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0x1FC6FF00),
          child: Icon(Icons.emoji_events_rounded, color: AppColors.accent),
        ),
        title: Text(
          record.exerciseName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${record.reps} reps · ${_shortDate(record.completedAt)}',
        ),
        trailing: Text(
          '${_formatNumber(record.weightKg)} kg',
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: AppColors.accent, fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}

class _WorkoutHistoryCard extends StatelessWidget {
  const _WorkoutHistoryCard({required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final setCount = session.exercises.fold<int>(
      0,
      (total, exercise) => total + exercise.sets.length,
    );
    final volume = session.exercises.fold<double>(
      0,
      (total, exercise) =>
          total +
          exercise.sets.fold(
            0.0,
            (exerciseTotal, set) => exerciseTotal + set.reps * set.weightKg,
          ),
    );
    final title = session.routineName?.trim().isNotEmpty == true
        ? session.routineName!
        : 'Entrenamiento libre';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.surface,
          child: Icon(Icons.history_rounded, color: AppColors.accent),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${_formatDate(session.completedAt)} · ${session.exercises.length} ejercicios · '
          '$setCount series · ${_formatNumber(volume)} kg',
        ),
        children: [
          for (final exercise in session.exercises)
            _HistoryExerciseTile(exercise: exercise),
        ],
      ),
    );
  }
}

class _HistoryExerciseTile extends StatelessWidget {
  const _HistoryExerciseTile({required this.exercise});

  final WorkoutExerciseEntry exercise;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(72, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            exercise.exerciseName,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            exercise.sets
                .asMap()
                .entries
                .map(
                  (entry) =>
                      '${entry.key + 1}: ${entry.value.reps} reps × '
                      '${_formatNumber(entry.value.weightKg)} kg',
                )
                .join('   ·   '),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _EmptyProgress extends StatelessWidget {
  const _EmptyProgress({required this.onStartWorkout});

  final VoidCallback onStartWorkout;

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
                  Icons.insights_rounded,
                  color: AppColors.accent,
                  size: 36,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Tu progreso empieza aquí',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Registra tu primer entrenamiento para ver el historial, '
                'estadísticas y marcas personales.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: onStartWorkout,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Registrar entrenamiento'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySectionCard extends StatelessWidget {
  const _EmptySectionCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _ProgressError extends StatelessWidget {
  const _ProgressError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.error,
              size: 40,
            ),
            const SizedBox(height: 16),
            Text(
              'No se pudo cargar tu historial',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Comprueba la conexión e inténtalo de nuevo.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatNumber(double value) {
  final rounded = value.toStringAsFixed(1);
  return rounded.endsWith('.0')
      ? rounded.substring(0, rounded.length - 2)
      : rounded;
}

String _shortDate(DateTime dateTime) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final date = dateTime.toLocal();
  return '${date.day} ${months[date.month - 1]}';
}

String _formatDate(DateTime dateTime) {
  const weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  final date = dateTime.toLocal();
  return '${weekdays[date.weekday - 1]} ${_shortDate(date)}';
}
