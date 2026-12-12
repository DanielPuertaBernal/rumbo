import 'dart:ui' show Color;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../tasks/domain/task.dart' show Task;
import '../domain/digest.dart';
import '../domain/reminder_scheduler.dart';

/// Schedules one morning digest per day for the coming week, each written
/// for its own day so "hoy" and "vencidas" stay right even if the app is not
/// opened. Everything is rescheduled whenever tasks change.
class LocalNotificationScheduler implements ReminderScheduler {
  LocalNotificationScheduler._(this._plugin);

  static const _daysAhead = 7;
  static const _digestBaseId = 100;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_digest',
      'Resumen diario',
      channelDescription: 'Lo que tienes pendiente y lo que sigue en tus metas',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_rumbo',
      color: Color(0xFF7C6CF2),
    ),
  );

  final FlutterLocalNotificationsPlugin _plugin;

  static Future<LocalNotificationScheduler> create() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('America/Bogota'));
    }
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(settings: const InitializationSettings(android: AndroidInitializationSettings('ic_stat_rumbo')));
    return LocalNotificationScheduler._(plugin);
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? true;

  @override
  Future<void> reschedule(List<Task> tasks, {required bool enabled, required int hour}) async {
    await _plugin.cancelAll();
    if (!enabled) return;
    final now = tz.TZDateTime.now(tz.local);
    for (var day = 0; day <= _daysAhead; day++) {
      final at = tz.TZDateTime(tz.local, now.year, now.month, now.day + day, hour);
      if (!at.isAfter(now)) continue;
      final digest = Digest.build(tasks, now: DateTime(at.year, at.month, at.day, at.hour));
      if (!digest.hasPending) continue;
      await _plugin.zonedSchedule(
        id: _digestBaseId + day,
        scheduledDate: at,
        notificationDetails: _withBigText(digest),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: digest.title,
        body: digest.body,
      );
    }
  }

  @override
  Future<void> showNow(List<Task> tasks) async {
    final digest = Digest.build(tasks, now: DateTime.now());
    await _plugin.show(id: 1, title: digest.title, body: digest.body, notificationDetails: _withBigText(digest));
  }

  NotificationDetails _withBigText(Digest d) => NotificationDetails(
    android: AndroidNotificationDetails(
      _details.android!.channelId,
      _details.android!.channelName,
      channelDescription: _details.android!.channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_rumbo',
      color: const Color(0xFF7C6CF2),
      styleInformation: BigTextStyleInformation(d.body, contentTitle: d.title),
    ),
  );
}
