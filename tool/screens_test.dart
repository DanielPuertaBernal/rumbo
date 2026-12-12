// Renders the main screens to PNG for visual review:
//   flutter test tool/screens_test.dart --update-goldens
// Output goes to the directory in the SCREENS_DIR environment variable.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rumbo/app/app.dart';
import 'package:rumbo/app/providers.dart';
import 'package:rumbo/features/tasks/domain/task.dart';

import '../test/app_flow_test.dart' show InMemoryTaskRepository;

Future<void> _loadFonts() async {
  final jakarta = FontLoader('Jakarta');
  for (final w in [400, 500, 600, 700, 800]) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await jakarta.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.sublistView(File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync()),
      ),
    );
  await icons.load();
}

Future<InMemoryTaskRepository> _seed() async {
  final repo = InMemoryTaskRepository();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime d(int days) => today.add(Duration(days: days));
  final goal = await repo.create(Task.draft(title: 'Lanzar app nueva', kind: TaskKind.goal, priority: Priority.high));
  final db = await repo.create(Task.draft(title: 'Crear la base de datos', parentId: goal.id));
  await repo.create(Task.draft(title: 'Planear el mockup', parentId: goal.id, dueDate: d(2)));
  await repo.create(Task.draft(title: 'Hablar con proveedores', parentId: goal.id));
  await repo.setDone(db.id!, done: true, at: d(-1));
  final run = await repo.create(Task.draft(title: 'Correr 10k', kind: TaskKind.goal));
  final r1 = await repo.create(Task.draft(title: 'Correr 5k', parentId: run.id));
  await repo.create(Task.draft(title: 'Correr 8k', parentId: run.id));
  await repo.setDone(r1.id!, done: true, at: d(-3));
  await repo.create(Task.draft(title: 'Enviar informe a Laura', dueDate: d(-1), priority: Priority.medium));
  await repo.create(Task.draft(title: 'Adelantar informe del trimestre', dueDate: d(0), priority: Priority.high));
  await repo.create(Task.draft(title: 'Pagar servicios', dueDate: d(0), priority: Priority.low));
  await repo.create(Task.draft(title: 'Sprint de diseño', startDate: d(2), dueDate: d(6)));
  await repo.create(Task.draft(title: 'Ayudar a Juan con su CV'));
  for (final (i, ago) in [0, 0, 1, 2, 2, 4, 5].indexed) {
    final t = await repo.create(Task.draft(title: 'Hecha $i'));
    await repo.setDone(t.id!, done: true, at: d(-ago));
  }
  return repo;
}

void main() {
  final out = Platform.environment['SCREENS_DIR'] ?? 'build/screens';

  setUpAll(() async {
    await initializeDateFormatting('es');
    await _loadFonts();
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    testWidgets('screens $mode', (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final repo = await _seed();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(repo),
            initialSettingsProvider.overrideWithValue(AppSettings(themeMode: dark ? ThemeMode.dark : ThemeMode.light)),
          ],
          child: const RumboApp(),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      Future<void> snap(String name) async {
        await settle();
        await expectLater(find.byType(RumboApp), matchesGoldenFile('$out/$mode-$name.png'));
      }

      await snap('1-home');
      await tester.tap(find.byIcon(Icons.insights_rounded));
      await snap('2-stats');
      await tester.tap(find.byIcon(Icons.checklist_rounded));
      await settle();
      await tester.tap(find.text('Lanzar app nueva').first);
      await snap('3-goal-detail');
      await tester.tap(find.byIcon(Icons.arrow_back));
      await settle();
      await tester.tap(find.byIcon(Icons.add_rounded).last);
      await settle();
      await tester.enterText(find.byType(TextField), 'Llamar al banco viernes !alta');
      await snap('4-quick-add');
    });
  }
}
