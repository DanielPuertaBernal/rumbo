import 'package:flutter_test/flutter_test.dart';
import 'package:rumbo/features/stats/domain/stats.dart';
import 'package:rumbo/features/tasks/domain/task.dart';

void main() {
  final now = DateTime(2026, 12, 11, 18);
  Task t(int id, {int? parent, DateTime? done, DateTime? due, Priority p = Priority.none, TaskKind kind = TaskKind.task}) => Task(
    id: id,
    parentId: parent,
    title: 'T$id',
    createdAt: DateTime(2026, 12, 1),
    completedAt: done,
    dueDate: due,
    priority: p,
    kind: kind,
  );

  test('empty list yields zeros', () {
    final s = Stats.compute(const [], now: now);
    expect(s.total, 0);
    expect(s.completionRate, 0);
    expect(s.streak, 0);
    expect(s.lastSevenDays, List.filled(7, 0));
  });

  test('counts done, pending, overdue, due today and rate over actionable tasks', () {
    final tasks = [
      t(1, done: DateTime(2026, 12, 11, 9)),
      t(2, due: DateTime(2026, 12, 10)), // overdue
      t(3, due: DateTime(2026, 12, 11), p: Priority.high), // due today
      t(4, p: Priority.high),
      t(5, kind: TaskKind.goal), // goal with child: not actionable itself
      t(6, parent: 5, done: DateTime(2026, 12, 10)),
    ];
    final s = Stats.compute(tasks, now: now);
    expect(s.total, 5);
    expect(s.done, 2);
    expect(s.pending, 3);
    expect(s.overdue, 1);
    expect(s.dueToday, 1);
    expect(s.completionRate, closeTo(0.4, 1e-9));
    expect(s.pendingByPriority[Priority.high], 2);
    expect(s.pendingByPriority[Priority.none], 1);
    expect(s.goals.single.progress, 1);
  });

  test('last seven days ends today and streak counts consecutive days', () {
    final tasks = [
      t(1, done: DateTime(2026, 12, 11, 8)),
      t(2, done: DateTime(2026, 12, 10, 8)),
      t(3, done: DateTime(2026, 12, 10, 20)),
      t(4, done: DateTime(2026, 12, 9, 8)),
      t(5, done: DateTime(2026, 12, 7, 8)),
    ];
    final s = Stats.compute(tasks, now: now);
    expect(s.lastSevenDays, [0, 0, 1, 0, 1, 2, 1]);
    expect(s.completedThisWeek, 5);
    expect(s.streak, 3);
  });

  test('streak still counts from yesterday when nothing is done today yet', () {
    final s = Stats.compute([t(1, done: DateTime(2026, 12, 10)), t(2, done: DateTime(2026, 12, 9))], now: now);
    expect(s.streak, 2);
  });
}
