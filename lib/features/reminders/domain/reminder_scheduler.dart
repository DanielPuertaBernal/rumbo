import '../../tasks/domain/task.dart';

/// Port for delivering reminders; the adapter decides how (notifications).
abstract interface class ReminderScheduler {
  Future<void> reschedule(List<Task> tasks, {required bool enabled, required int hour});
  Future<bool> requestPermission();
  Future<void> showNow(List<Task> tasks);
}

class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<void> reschedule(List<Task> tasks, {required bool enabled, required int hour}) async {}
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> showNow(List<Task> tasks) async {}
}
