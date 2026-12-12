import 'package:flutter_test/flutter_test.dart';
import 'package:rumbo/features/reminders/domain/digest.dart';
import 'package:rumbo/features/tasks/domain/task.dart';

void main() {
  final now = DateTime(2026, 12, 11, 8);
  Task t(
    int id,
    String title, {
    int? parent,
    DateTime? done,
    DateTime? due,
    TaskKind kind = TaskKind.task,
    Priority p = Priority.none,
  }) => Task(
    id: id,
    parentId: parent,
    title: title,
    createdAt: DateTime(2026, 12, 1),
    completedAt: done,
    dueDate: due,
    kind: kind,
    priority: p,
  );

  test('nothing pending gives a calm message', () {
    final d = Digest.build([t(1, 'Hecho', done: DateTime(2026, 12, 10))], now: now);
    expect(d.title, 'Todo al día ✨');
    expect(d.hasPending, isFalse);
  });

  test('summarizes pending, due today, overdue, yesterday progress and next goal step', () {
    final tasks = [
      t(1, 'App nueva', kind: TaskKind.goal),
      t(2, 'Crear la base de datos', parent: 1, done: DateTime(2026, 12, 10, 15)),
      t(3, 'Planear el mockup', parent: 1),
      t(4, 'Hablar con proveedores', parent: 1),
      t(5, 'Pagar servicios', due: DateTime(2026, 12, 11), p: Priority.high),
      t(6, 'Enviar informe', due: DateTime(2026, 12, 9)),
    ];
    final d = Digest.build(tasks, now: now);
    expect(d.title, 'Tienes 4 pendientes · 1 vence hoy');
    expect(d.lines, [
      '⚠️ 1 vencida: Enviar informe',
      '📌 Hoy: Pagar servicios',
      '🎯 App nueva (1/3) → sigue: Planear el mockup',
      '✅ Ayer avanzaste 1',
    ]);
    expect(d.body, d.lines.join('\n'));
  });
}
