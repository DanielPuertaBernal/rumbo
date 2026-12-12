import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../core/database/app_database.dart';
import '../features/reminders/domain/reminder_scheduler.dart';
import '../features/stats/domain/stats.dart';
import '../features/tasks/data/sqlite_task_repository.dart';
import '../features/tasks/domain/task.dart';
import '../features/tasks/domain/task_repository.dart';
import '../features/tasks/domain/task_tree.dart';

/// Composition root: main() overrides these with the real adapters.
final databaseProvider = Provider<Database>((ref) => throw UnimplementedError('override in main'));
final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) => NoopReminderScheduler());
final initialSettingsProvider = Provider<AppSettings>((ref) => const AppSettings());

final taskRepositoryProvider = Provider<TaskRepository>((ref) => SqliteTaskRepository(ref.watch(databaseProvider)));

class AppSettings {
  const AppSettings({this.themeMode = ThemeMode.system, this.remindersOn = true, this.digestHour = 8});

  final ThemeMode themeMode;
  final bool remindersOn;
  final int digestHour;

  AppSettings copyWith({ThemeMode? themeMode, bool? remindersOn, int? digestHour}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    remindersOn: remindersOn ?? this.remindersOn,
    digestHour: digestHour ?? this.digestHour,
  );

  static Future<AppSettings> load(Database db) async {
    final theme = await AppDatabase.readSetting(db, 'theme_mode');
    final on = await AppDatabase.readSetting(db, 'reminders_on');
    final hour = await AppDatabase.readSetting(db, 'digest_hour');
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere((m) => m.name == theme, orElse: () => ThemeMode.system),
      remindersOn: on != 'false',
      digestHour: int.tryParse(hour ?? '') ?? 8,
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Database get _db => ref.read(databaseProvider);

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await AppDatabase.writeSetting(_db, 'theme_mode', mode.name);
  }

  Future<void> setReminders({bool? on, int? hour}) async {
    if (on == true) await ref.read(reminderSchedulerProvider).requestPermission();
    state = state.copyWith(remindersOn: on, digestHour: hour);
    await AppDatabase.writeSetting(_db, 'reminders_on', '${state.remindersOn}');
    await AppDatabase.writeSetting(_db, 'digest_hour', '${state.digestHour}');
    await ref.read(tasksProvider.notifier).syncReminders();
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Application service for tasks: every change persists, refreshes the
/// state and reschedules reminders.
class TasksController extends AsyncNotifier<List<Task>> {
  TaskRepository get _repo => ref.read(taskRepositoryProvider);

  @override
  Future<List<Task>> build() async {
    final tasks = await _repo.all();
    Future.microtask(syncReminders);
    return tasks;
  }

  Future<void> _reload() async {
    state = AsyncData(await _repo.all());
    await syncReminders();
  }

  Future<void> syncReminders() async {
    final tasks = state.value;
    if (tasks == null) return;
    final s = ref.read(settingsProvider);
    try {
      await ref.read(reminderSchedulerProvider).reschedule(tasks, enabled: s.remindersOn, hour: s.digestHour);
    } catch (_) {
      // Reminders are best effort; a scheduling failure must not block tasks.
    }
  }

  Future<Task> add(Task task) async {
    final created = await _repo.create(task);
    await _reload();
    return created;
  }

  Future<void> save(Task task) async {
    await _repo.update(task);
    await _reload();
  }

  Future<void> toggle(Task task) async {
    await _repo.setDone(task.id!, done: !task.isDone, at: DateTime.now());
    await _reload();
  }

  /// Deletes [task] and its subtasks, returning them so they can be restored.
  Future<List<Task>> remove(Task task) async {
    final all = state.value ?? await _repo.all();
    final removed = <Task>[];
    void collect(int id) {
      for (final t in all) {
        if (t.id == id) removed.add(t);
      }
      for (final t in all.where((t) => t.parentId == id)) {
        collect(t.id!);
      }
    }

    collect(task.id!);
    await _repo.delete(task.id!);
    await _reload();
    return removed;
  }

  /// Re-inserts tasks returned by [remove], parents before children.
  Future<void> restore(List<Task> removed) async {
    final newIds = <int, int>{};
    for (final t in removed) {
      final parent = t.parentId == null ? null : (newIds[t.parentId] ?? t.parentId);
      final created = await _repo.create(t.copyWith(id: null, parentId: parent));
      newIds[t.id!] = created.id!;
    }
    await _reload();
  }
}

final tasksProvider = AsyncNotifierProvider<TasksController, List<Task>>(TasksController.new);

final treeProvider = Provider<List<TaskNode>>((ref) => buildTree(ref.watch(tasksProvider).value ?? const []));

final statsProvider = Provider<Stats>((ref) => Stats.compute(ref.watch(tasksProvider).value ?? const [], now: DateTime.now()));

/// Finds a node anywhere in the tree by id.
final nodeProvider = Provider.family<TaskNode?, int>((ref, id) {
  TaskNode? find(List<TaskNode> nodes) {
    for (final n in nodes) {
      if (n.task.id == id) return n;
      final hit = find(n.children);
      if (hit != null) return hit;
    }
    return null;
  }

  return find(ref.watch(treeProvider));
});
