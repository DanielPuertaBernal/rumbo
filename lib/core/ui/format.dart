import 'package:intl/intl.dart';

import '../../features/tasks/domain/task.dart';

/// Human-friendly Spanish date labels relative to [now].
String friendlyDate(DateTime date, {required DateTime now}) {
  final today = DateTime(now.year, now.month, now.day);
  final days = DateTime(date.year, date.month, date.day).difference(today).inDays;
  if (days == 0) return 'Hoy';
  if (days == 1) return 'Mañana';
  if (days == -1) return 'Ayer';
  if (days > 1 && days < 7) return _cap(DateFormat('EEEE', 'es').format(date));
  if (date.year == today.year) return DateFormat('d MMM', 'es').format(date).replaceAll('.', '');
  return DateFormat('d MMM y', 'es').format(date).replaceAll('.', '');
}

String longToday(DateTime now) => _cap(DateFormat("EEEE, d 'de' MMMM", 'es').format(now));

String greeting(DateTime now) {
  final h = now.hour;
  if (h < 12) return 'Buenos días';
  if (h < 19) return 'Buenas tardes';
  return 'Buenas noches';
}

String priorityLabel(Priority p) => switch (p) {
  Priority.high => 'Alta',
  Priority.medium => 'Media',
  Priority.low => 'Baja',
  Priority.none => 'Sin prioridad',
};

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
