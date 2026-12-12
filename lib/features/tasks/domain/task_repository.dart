import 'task.dart';

/// Port for task persistence; the domain does not know about SQLite.
abstract interface class TaskRepository {
  /// Every task, ordered by creation.
  Future<List<Task>> all();
  Future<Task> create(Task task);
  Future<void> update(Task task);
  Future<void> setDone(int id, {required bool done, required DateTime at});

  /// Deletes the task and, in cascade, its subtasks.
  Future<void> delete(int id);
}
