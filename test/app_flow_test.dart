import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rumbo/app/app.dart';
import 'package:rumbo/app/providers.dart';
import 'package:rumbo/features/tasks/domain/task.dart';
import 'package:rumbo/features/tasks/domain/task_repository.dart';

class InMemoryTaskRepository implements TaskRepository {
  final _tasks = <Task>[];
  var _next = 1;

  @override
  Future<List<Task>> all() async => List.of(_tasks);
  @override
  Future<Task> create(Task task) async {
    final t = task.copyWith(id: _next++);
    _tasks.add(t);
    return t;
  }

  @override
  Future<void> update(Task task) async => _tasks[_tasks.indexWhere((t) => t.id == task.id)] = task;
  @override
  Future<void> setDone(int id, {required bool done, required DateTime at}) async {
    final i = _tasks.indexWhere((t) => t.id == id);
    _tasks[i] = _tasks[i].copyWith(completedAt: done ? at : null);
  }

  @override
  Future<void> delete(int id) async => _tasks.removeWhere((t) => t.id == id || t.parentId == id);
}

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  testWidgets('quick add creates a task with priority and it shows on the home list', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final repo = InMemoryTaskRepository();

    await tester.pumpWidget(ProviderScope(overrides: [taskRepositoryProvider.overrideWithValue(repo)], child: const RumboApp()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Todo en calma'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(find.byType(TextField), 'Adelantar informe mañana !alta');
    await tester.pump();
    expect(find.text('Alta'), findsOneWidget, reason: 'priority chip reflects the parsed text');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pump(const Duration(milliseconds: 600));

    final saved = await repo.all();
    expect(saved.single.title, 'Adelantar informe');
    expect(saved.single.priority, Priority.high);
    expect(saved.single.dueDate, isNotNull);

    Navigator.of(tester.element(find.byType(TextField))).pop();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Adelantar informe'), findsWidgets);
    expect(find.text('TU SIGUIENTE PASO'), findsOneWidget);
  });
}
