import '../../tasks/domain/task.dart';
import '../../tasks/domain/task_tree.dart';

/// The daily reminder: what is pending, what was advanced, what comes next.
class Digest {
  const Digest({required this.title, required this.lines, required this.hasPending});

  factory Digest.build(List<Task> tasks, {required DateTime now}) {
    final today = DateTime(now.year, now.month, now.day);
    final roots = buildTree(tasks);
    final nodes = <TaskNode>[];
    void walk(TaskNode n) {
      nodes.add(n);
      n.children.forEach(walk);
    }

    roots.forEach(walk);
    final leaves = nodes.where((n) => !n.hasChildren).map((n) => n.task).toList();
    final pending = leaves.where((t) => !t.isDone).toList()
      ..sort((a, b) => b.priority.index.compareTo(a.priority.index));
    bool isDay(DateTime? d, DateTime day) => d != null && d.year == day.year && d.month == day.month && d.day == day.day;

    if (pending.isEmpty) {
      return const Digest(title: 'Todo al día ✨', lines: ['No tienes pendientes. Disfruta el día.'], hasPending: false);
    }

    final overdue = pending.where((t) => t.isOverdue(now)).toList();
    final dueToday = pending.where((t) => isDay(t.dueDate, today)).toList();
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final advanced = leaves.where((t) => isDay(t.completedAt, yesterday)).length;

    String names(List<Task> list) => list.take(2).map((t) => t.title).join(', ') + (list.length > 2 ? '…' : '');
    String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';

    final lines = <String>[
      if (overdue.isNotEmpty) '⚠️ ${plural(overdue.length, 'vencida', 'vencidas')}: ${names(overdue)}',
      if (dueToday.isNotEmpty) '📌 Hoy: ${names(dueToday)}',
      for (final goal in nodes.where((n) => n.task.isGoal && !n.task.isDone && n.nextStep != null).take(2))
        '🎯 ${goal.task.title} (${goal.doneLeafCount}/${goal.leafCount}) → sigue: ${goal.nextStep!.task.title}',
      if (advanced > 0) '✅ Ayer avanzaste $advanced',
    ];
    if (lines.isEmpty) lines.add('Lo más importante: ${pending.first.title}');

    var title = 'Tienes ${plural(pending.length, 'pendiente', 'pendientes')}';
    if (dueToday.isNotEmpty) title += ' · ${dueToday.length} ${dueToday.length == 1 ? 'vence' : 'vencen'} hoy';
    return Digest(title: title, lines: lines, hasPending: true);
  }

  final String title;
  final List<String> lines;
  final bool hasPending;

  String get body => lines.join('\n');
}
