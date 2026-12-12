import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/database/app_database.dart';
import 'features/reminders/data/local_notification_scheduler.dart';
import 'features/reminders/domain/reminder_scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initializeDateFormatting('es');

  final db = await AppDatabase.open(databaseFactory, p.join(await getDatabasesPath(), AppDatabase.fileName));
  final settings = await AppSettings.load(db);
  ReminderScheduler scheduler;
  try {
    scheduler = await LocalNotificationScheduler.create();
    if (settings.remindersOn) await scheduler.requestPermission();
  } catch (_) {
    scheduler = NoopReminderScheduler();
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        initialSettingsProvider.overrideWithValue(settings),
        reminderSchedulerProvider.overrideWithValue(scheduler),
      ],
      child: const RumboApp(),
    ),
  );
}
