import 'package:flutter_test/flutter_test.dart';
import 'package:rumbo/features/tasks/application/task_sections.dart';
import 'package:rumbo/features/tasks/domain/task.dart';
import 'package:rumbo/features/tasks/domain/task_tree.dart';

void main() {
  final now = DateTime(2026, 12, 11, 10);
  Task t(
    int id,
    String title, {
    int? parent,
    DateTime? due,
    DateTime? done,
    Priority p = Priority.none,
    TaskKind kind = TaskKind.task,
  }) => Task(
    id: id,
    parentId: parent,
    title: title,
    createdAt: DateTime(2026, 12, 1),
    dueDate: due,
    completedAt: done,
    priority: p,
    kind: kind,
  );

  final tasks = [
    t(1, 'Vencida', due: DateTime(2026, 12, 9)),
    t(2, 'Hoy baja', due: DateTime(2026, 12, 11), p: Priority.low),
    t(3, 'Hoy alta', due: DateTime(2026, 12, 11), p: Priority.high),
    t(4, 'Semana', due: DateTime(2026, 12, 15)),
    t(5, 'Luego', due: DateTime(2027, 1, 20)),
    t(6, 'Sin fecha'),
    t(7, 'Meta', kind: TaskKind.goal),
    t(8, 'Paso', parent: 7, due: DateTime(2026, 12, 11)),
    t(9, 'Hecha', done: DateTime(2026, 12, 10)),
  ];
  List<TaskNode> roots() => buildTree(tasks);
  Map<String, List<String>> view(TaskFilter f) => {
    for (final s in groupForHome(roots(), f, now: now)) s.title: s.nodes.map((n) => n.task.title).toList(),
  };

  test('"Todo" groups pending roots by urgency, goals apart, done hidden', () {
    expect(view(TaskFilter.all), {
      'Vencidas': ['Vencida'],
      'Hoy': ['Hoy alta', 'Hoy baja'],
      'Metas': ['Meta'],
      'Próximos 7 días': ['Semana'],
      'Más adelante': ['Luego'],
      'Sin fecha': ['Sin fecha'],
    });
  });

  test('other filters', () {
    expect(view(TaskFilter.today), {
      'Vencidas': ['Vencida'],
      'Hoy': ['Hoy alta', 'Hoy baja'],
    });
    expect(view(TaskFilter.goals), {
      'Metas': ['Meta'],
    });
    expect(view(TaskFilter.done), {
      'Hechas': ['Hecha'],
    });
    expect(view(TaskFilter.upcoming), {
      'Próximos 7 días': ['Semana'],
      'Más adelante': ['Luego'],
    });
  });
}
