import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_tree.dart';

/// Progress figures for the dashboard. Actionable tasks are the leaves of
/// the task tree: a parent with subtasks is measured through them.
class Stats {
  const Stats({
    required this.total,
    required this.done,
    required this.overdue,
    required this.dueToday,
    required this.lastSevenDays,
    required this.streak,
    required this.pendingByPriority,
    required this.goals,
  });

  factory Stats.compute(List<Task> tasks, {required DateTime now}) {
    final today = DateTime(now.year, now.month, now.day);
    final roots = buildTree(tasks);
    final nodes = <TaskNode>[];
    void walk(TaskNode n) {
      nodes.add(n);
      n.children.forEach(walk);
    }

    roots.forEach(walk);
    final leaves = nodes.where((n) => !n.hasChildren).map((n) => n.task).toList();
    final pending = leaves.where((t) => !t.isDone);

    int daysAgo(DateTime d) => today.difference(DateTime(d.year, d.month, d.day)).inDays;
    final week = List.filled(7, 0);
    final doneDays = <int>{};
    for (final t in leaves) {
      final at = t.completedAt;
      if (at == null) continue;
      final ago = daysAgo(at);
      doneDays.add(ago);
      if (ago >= 0 && ago < 7) week[6 - ago]++;
    }

    var streak = 0;
    var day = doneDays.contains(0) ? 0 : 1;
    while (doneDays.contains(day)) {
      streak++;
      day++;
    }

    return Stats(
      total: leaves.length,
      done: leaves.length - pending.length,
      overdue: pending.where((t) => t.isOverdue(now)).length,
      dueToday: pending.where((t) => t.dueDate != null && daysAgo(t.dueDate!) == 0).length,
      lastSevenDays: week,
      streak: streak,
      pendingByPriority: {for (final p in Priority.values) p: pending.where((t) => t.priority == p).length},
      goals: nodes.where((n) => n.task.isGoal).toList(),
    );
  }

  final int total;
  final int done;
  final int overdue;
  final int dueToday;

  /// Completions per day, oldest first; the last entry is today.
  final List<int> lastSevenDays;

  /// Consecutive days with at least one completion, ending today or yesterday.
  final int streak;
  final Map<Priority, int> pendingByPriority;
  final List<TaskNode> goals;

  int get pending => total - done;
  int get completedThisWeek => lastSevenDays.fold(0, (a, b) => a + b);
  double get completionRate => total == 0 ? 0 : done / total;
}
