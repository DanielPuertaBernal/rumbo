import 'package:sqflite_common/sqlite_api.dart';

import '../domain/task.dart';
import '../domain/task_repository.dart';

/// SQLite adapter for [TaskRepository].
class SqliteTaskRepository implements TaskRepository {
  SqliteTaskRepository(this._db);

  final Database _db;

  @override
  Future<List<Task>> all() async {
    final rows = await _db.query('tasks', orderBy: 'id ASC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<Task> create(Task task) async {
    task.validate();
    final id = await _db.insert('tasks', _toRow(task)..remove('id'));
    return task.copyWith(id: id);
  }

  @override
  Future<void> update(Task task) async {
    task.validate();
    await _db.update('tasks', _toRow(task), where: 'id = ?', whereArgs: [task.id]);
  }

  @override
  Future<void> setDone(int id, {required bool done, required DateTime at}) async {
    await _db.update(
      'tasks',
      {'completed_at': done ? at.millisecondsSinceEpoch : null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> delete(int id) async {
    await _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  static Map<String, Object?> _toRow(Task t) => {
        'id': t.id,
        'parent_id': t.parentId,
        'title': t.title,
        'notes': t.notes,
        'kind': t.kind.index,
        'priority': t.priority.index,
        'start_date': t.startDate?.millisecondsSinceEpoch,
        'due_date': t.dueDate?.millisecondsSinceEpoch,
        'created_at': t.createdAt.millisecondsSinceEpoch,
        'completed_at': t.completedAt?.millisecondsSinceEpoch,
      };

  static DateTime? _date(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);

  static Task _fromRow(Map<String, Object?> r) => Task(
        id: r['id'] as int,
        parentId: r['parent_id'] as int?,
        title: r['title'] as String,
        notes: r['notes'] as String?,
        kind: TaskKind.values[r['kind'] as int],
        priority: Priority.values[r['priority'] as int],
        startDate: _date(r['start_date']),
        dueDate: _date(r['due_date']),
        createdAt: _date(r['created_at'])!,
        completedAt: _date(r['completed_at']),
      );
}
