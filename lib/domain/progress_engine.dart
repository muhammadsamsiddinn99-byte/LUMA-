import 'models.dart';

class ProgressResult {
  const ProgressResult({required this.changed, required this.periodCompleted});
  final bool changed;
  final bool periodCompleted;
}

/// Owns the rules for converting task actions into rhythm progress.
/// It deliberately does not know about persistence, UI or world visuals.
class ProgressEngine {
  const ProgressEngine();

  ProgressResult completeTask({
    required Rhythm rhythm,
    required LumaTask task,
    required DateTime now,
  }) {
    if (rhythm.status != RhythmStatus.active) return const ProgressResult(changed: false, periodCompleted: false);
    if (task.status != TaskStatus.planned) return const ProgressResult(changed: false, periodCompleted: false);
    if (task.date.isAfter(now)) return const ProgressResult(changed: false, periodCompleted: false);

    final period = rhythm.current(now);
    if (period.finalized || task.periodKey != period.key) {
      return const ProgressResult(changed: false, periodCompleted: false);
    }

    task.status = TaskStatus.completed;
    period.completed++;
    return ProgressResult(changed: true, periodCompleted: period.completed >= period.expected);
  }

  bool canMakeUp(LumaTask task) => task.status == TaskStatus.postponed;
}
