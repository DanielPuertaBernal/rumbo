import 'package:flutter_test/flutter_test.dart';
import 'package:rumbo/core/database/app_database.dart';
import 'package:rumbo/features/tasks/data/sqlite_task_repository.dart';
import 'package:rumbo/features/tasks/domain/task.dart';
import 'package:rumbo/features/tasks/domain/task_tree.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();
  late Database db;
  late SqliteTaskRepository repo;

  setUp(() async {
    db = await AppDatabase.open(databaseFactoryFfi, inMemoryDatabasePath);
    repo = SqliteTaskRepository(db);
  });
  tearDown(() => db.close());

  test('persists a task with only a due date (start date is optional)', () async {
    final due = DateTime(2026, 12, 20);
    final created = await repo.create(Task.draft(title: 'Adelantar informe', dueDate: due, priority: Priority.high));

    final all = await repo.all();
    expect(all, hasLength(1));
    expect(all.single.id, created.id);
    expect(all.single.title, 'Adelantar informe');
    expect(all.single.startDate, isNull);
    expect(all.single.dueDate, due);
    expect(all.single.priority, Priority.high);
    expect(all.single.isDone, isFalse);
  });

  test('persists start and due dates together', () async {
    final t = await repo.create(Task.draft(title: 'Sprint', startDate: DateTime(2026, 12, 1), dueDate: DateTime(2026, 12, 15)));
    final saved = (await repo.all()).single;
    expect(saved.id, t.id);
    expect(saved.startDate, DateTime(2026, 12, 1));
    expect(saved.dueDate, DateTime(2026, 12, 15));
  });

  test('rejects a start date after the due date and an empty title', () {
    expect(() => Task.draft(title: 'X', startDate: DateTime(2026, 12, 10), dueDate: DateTime(2026, 12, 1)), throwsArgumentError);
    expect(() => Task.draft(title: '   '), throwsArgumentError);
  });

  test('toggling marks done with a timestamp and back to pending', () async {
    final t = await repo.create(Task.draft(title: 'Llamar'));
    final now = DateTime(2026, 12, 12, 9);
    await repo.setDone(t.id!, done: true, at: now);
    expect((await repo.all()).single.completedAt, now);
    await repo.setDone(t.id!, done: false, at: now);
    expect((await repo.all()).single.isDone, isFalse);
  });

  test('a goal accumulates subtasks over time and reports progress', () async {
    final goal = await repo.create(Task.draft(title: 'App nueva', kind: TaskKind.goal));
    final db1 = await repo.create(Task.draft(title: 'Crear la base de datos', parentId: goal.id));
    await repo.create(Task.draft(title: 'Planear el mockup', parentId: goal.id));
    await repo.create(Task.draft(title: 'Hablar con proveedores', parentId: goal.id));
    await repo.setDone(db1.id!, done: true, at: DateTime(2026, 12, 12));

    final roots = buildTree(await repo.all());
    expect(roots, hasLength(1));
    final node = roots.single;
    expect(node.task.kind, TaskKind.goal);
    expect(node.children.map((c) => c.task.title), ['Crear la base de datos', 'Planear el mockup', 'Hablar con proveedores']);
    expect(node.progress, closeTo(1 / 3, 1e-9));
    expect(node.nextStep?.task.title, 'Planear el mockup');
  });

  test('progress counts nested leaves and is 1 or 0 for a leaf', () {
    final tasks = [
      Task(id: 1, title: 'Meta', kind: TaskKind.goal, createdAt: DateTime(2026)),
      Task(id: 2, parentId: 1, title: 'A', createdAt: DateTime(2026)),
      Task(id: 3, parentId: 2, title: 'A1', createdAt: DateTime(2026), completedAt: DateTime(2026)),
      Task(id: 4, parentId: 2, title: 'A2', createdAt: DateTime(2026)),
      Task(id: 5, parentId: 1, title: 'B', createdAt: DateTime(2026), completedAt: DateTime(2026)),
    ];
    final root = buildTree(tasks).single;
    expect(root.progress, closeTo(2 / 3, 1e-9));
    expect(root.children.last.progress, 1);
  });

  test('updating edits fields and deleting a parent removes its subtasks', () async {
    final goal = await repo.create(Task.draft(title: 'Meta', kind: TaskKind.goal));
    await repo.create(Task.draft(title: 'Paso', parentId: goal.id));
    await repo.update(goal.copyWith(title: 'Meta grande', priority: Priority.medium));
    expect((await repo.all()).firstWhere((t) => t.id == goal.id).title, 'Meta grande');

    await repo.delete(goal.id!);
    expect(await repo.all(), isEmpty);
  });

  test('settings store and read values', () async {
    expect(await AppDatabase.readSetting(db, 'theme'), isNull);
    await AppDatabase.writeSetting(db, 'theme', 'dark');
    expect(await AppDatabase.readSetting(db, 'theme'), 'dark');
  });
}
