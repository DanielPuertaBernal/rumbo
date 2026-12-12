import '../domain/task_tree.dart';

enum TaskFilter { all, today, upcoming, goals, done }

extension TaskFilterLabel on TaskFilter {
  String get label => switch (this) {
    TaskFilter.all => 'Todo',
    TaskFilter.today => 'Hoy',
    TaskFilter.upcoming => 'Próximas',
    TaskFilter.goals => 'Metas',
    TaskFilter.done => 'Hechas',
  };
}

class TaskSection {
  const TaskSection(this.title, this.nodes);
  final String title;
  final List<TaskNode> nodes;
}

/// Groups root tasks into the sections shown on the home list.
List<TaskSection> groupForHome(List<TaskNode> roots, TaskFilter filter, {required DateTime now}) {
  final today = DateTime(now.year, now.month, now.day);
  final weekEnd = DateTime(today.year, today.month, today.day + 7);
  int byUrgency(TaskNode a, TaskNode b) {
    final p = b.task.priority.index.compareTo(a.task.priority.index);
    if (p != 0) return p;
    final ad = a.task.dueDate, bd = b.task.dueDate;
    if (ad != null && bd != null && ad != bd) return ad.compareTo(bd);
    return a.task.createdAt.compareTo(b.task.createdAt);
  }

  if (filter == TaskFilter.done) {
    final done = roots.where((n) => n.task.isDone).toList()..sort((a, b) => b.task.completedAt!.compareTo(a.task.completedAt!));
    return [if (done.isNotEmpty) TaskSection('Hechas', done)];
  }

  final pending = roots.where((n) => !n.task.isDone);
  final goals = pending.where((n) => n.task.isGoal).toList()..sort(byUrgency);
  final tasks = pending.where((n) => !n.task.isGoal);
  List<TaskNode> where(bool Function(DateTime? due) test) => tasks.where((n) => test(n.task.dueDate)).toList()..sort(byUrgency);

  final overdue = where((d) => d != null && d.isBefore(today));
  final dueToday = where((d) => d != null && !d.isBefore(today) && d.isBefore(DateTime(today.year, today.month, today.day + 1)));
  final week = where((d) => d != null && d.isAfter(today) && d.isBefore(weekEnd) && !_sameDay(d, today));
  final later = where((d) => d != null && !d.isBefore(weekEnd));
  final undated = where((d) => d == null);

  final sections = switch (filter) {
    TaskFilter.all => [
      TaskSection('Vencidas', overdue),
      TaskSection('Hoy', dueToday),
      TaskSection('Metas', goals),
      TaskSection('Próximos 7 días', week),
      TaskSection('Más adelante', later),
      TaskSection('Sin fecha', undated),
    ],
    TaskFilter.today => [TaskSection('Vencidas', overdue), TaskSection('Hoy', dueToday)],
    TaskFilter.upcoming => [TaskSection('Próximos 7 días', week), TaskSection('Más adelante', later)],
    TaskFilter.goals => [TaskSection('Metas', goals)],
    TaskFilter.done => <TaskSection>[],
  };
  return sections.where((s) => s.nodes.isNotEmpty).toList();
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
