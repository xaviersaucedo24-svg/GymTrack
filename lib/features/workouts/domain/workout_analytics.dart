import 'workout_session.dart';

class WorkoutDayActivity {
  const WorkoutDayActivity({required this.day, required this.count});

  final DateTime day;
  final int count;

  String get label =>
      const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'][day.weekday - 1];
}

class WorkoutPersonalRecord {
  const WorkoutPersonalRecord({
    required this.exerciseId,
    required this.exerciseName,
    required this.weightKg,
    required this.reps,
    required this.completedAt,
  });

  final String exerciseId;
  final String exerciseName;
  final double weightKg;
  final int reps;
  final DateTime completedAt;
}

class ExerciseProgressPoint {
  const ExerciseProgressPoint({
    required this.completedAt,
    required this.weightKg,
  });

  final DateTime completedAt;
  final double weightKg;
}

class WorkoutAnalytics {
  const WorkoutAnalytics._();

  static int totalSets(Iterable<WorkoutSession> sessions) {
    return sessions.fold(
      0,
      (total, session) =>
          total +
          session.exercises.fold(
            0,
            (exerciseTotal, exercise) => exerciseTotal + exercise.sets.length,
          ),
    );
  }

  static double totalVolumeKg(Iterable<WorkoutSession> sessions) {
    return sessions.fold(0, (total, session) {
      return total +
          session.exercises.fold(0.0, (exerciseTotal, exercise) {
            return exerciseTotal +
                exercise.sets.fold(
                  0.0,
                  (setTotal, set) => setTotal + set.weightKg * set.reps,
                );
          });
    });
  }

  static int sessionsThisWeek(
    Iterable<WorkoutSession> sessions, {
    required DateTime now,
  }) {
    final today = _dateOnly(now);
    final firstDay = today.subtract(const Duration(days: 6));
    return sessions.where((session) {
      final date = _dateOnly(session.completedAt.toLocal());
      return !date.isBefore(firstDay) && !date.isAfter(today);
    }).length;
  }

  static List<WorkoutDayActivity> lastSevenDays(
    Iterable<WorkoutSession> sessions, {
    required DateTime now,
  }) {
    final today = _dateOnly(now);
    final firstDay = today.subtract(const Duration(days: 6));
    final dayCounts = <DateTime, int>{};
    for (var index = 0; index < 7; index++) {
      dayCounts[firstDay.add(Duration(days: index))] = 0;
    }

    for (final session in sessions) {
      final date = _dateOnly(session.completedAt.toLocal());
      if (dayCounts.containsKey(date)) {
        dayCounts.update(date, (count) => count + 1);
      }
    }

    return dayCounts.entries
        .map((entry) => WorkoutDayActivity(day: entry.key, count: entry.value))
        .toList(growable: false);
  }

  static List<WorkoutPersonalRecord> personalRecords(
    Iterable<WorkoutSession> sessions,
  ) {
    final records = <String, WorkoutPersonalRecord>{};
    for (final session in sessions) {
      for (final exercise in session.exercises) {
        for (final set in exercise.sets) {
          final current = records[exercise.exerciseId];
          if (current == null ||
              set.weightKg > current.weightKg ||
              (set.weightKg == current.weightKg && set.reps > current.reps)) {
            records[exercise.exerciseId] = WorkoutPersonalRecord(
              exerciseId: exercise.exerciseId,
              exerciseName: exercise.exerciseName,
              weightKg: set.weightKg,
              reps: set.reps,
              completedAt: session.completedAt,
            );
          }
        }
      }
    }
    return records.values.toList(growable: false)..sort((first, second) {
      final byWeight = second.weightKg.compareTo(first.weightKg);
      if (byWeight != 0) return byWeight;
      return first.exerciseName.compareTo(second.exerciseName);
    });
  }

  static List<ExerciseProgressPoint> exerciseProgress(
    Iterable<WorkoutSession> sessions,
    String exerciseId,
  ) {
    final points = <ExerciseProgressPoint>[];
    final chronologicalSessions = sessions.toList()
      ..sort(
        (first, second) => first.completedAt.compareTo(second.completedAt),
      );

    for (final session in chronologicalSessions) {
      for (final exercise in session.exercises) {
        if (exercise.exerciseId != exerciseId || exercise.sets.isEmpty) {
          continue;
        }
        final maxWeight = exercise.sets
            .map((set) => set.weightKg)
            .reduce((first, second) => first > second ? first : second);
        points.add(
          ExerciseProgressPoint(
            completedAt: session.completedAt,
            weightKg: maxWeight,
          ),
        );
      }
    }
    return points;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
