import '../../tasks/domain/task.dart';

/// What a single line of quick capture means.
class QuickAdd {
  const QuickAdd({
    required this.title,
    this.startDate,
    this.dueDate,
    this.priority = Priority.none,
    this.kind = TaskKind.task,
  });

  final String title;
  final DateTime? startDate;
  final DateTime? dueDate;
  final Priority priority;
  final TaskKind kind;

  bool get isValid => title.trim().isNotEmpty;
}

/// Parses Spanish shorthand such as "Informe del 14/12 al 20/12 !alta #meta".
///
/// Dates: hoy, mañana, pasado mañana, en N días/semanas, weekday names
/// (optionally after "el"), d/m and d/m/yyyy. "del"/"desde" mark a start date,
/// "al"/"hasta"/"para" a due date; a bare date is the due date.
/// Priority: !alta !media !baja or !!! !! !. Goal: #meta or #objetivo.
class QuickAddParser {
  static const _weekdays = {
    'lunes': DateTime.monday,
    'martes': DateTime.tuesday,
    'miercoles': DateTime.wednesday,
    'jueves': DateTime.thursday,
    'viernes': DateTime.friday,
    'sabado': DateTime.saturday,
    'domingo': DateTime.sunday,
  };
  static const _priorities = {
    '!alta': Priority.high,
    '!a': Priority.high,
    '!!!': Priority.high,
    '!media': Priority.medium,
    '!m': Priority.medium,
    '!!': Priority.medium,
    '!baja': Priority.low,
    '!b': Priority.low,
    '!': Priority.low,
  };
  static const _goalTags = {'#meta', '#objetivo', '#goal'};
  static const _startWords = {'del', 'desde'};
  static const _dueWords = {'al', 'hasta', 'para'};
  static final _numericDate = RegExp(r'^(\d{1,2})/(\d{1,2})(?:/(\d{2}|\d{4}))?$');

  static QuickAdd parse(String input, {DateTime? now}) {
    final today = _day(now ?? DateTime.now());
    final words = input.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final kept = <String>[];
    DateTime? start;
    DateTime? due;
    var priority = Priority.none;
    var kind = TaskKind.task;

    var i = 0;
    while (i < words.length) {
      final word = _norm(words[i]);
      final p = _priorities[word];
      if (p != null) {
        priority = p;
        i++;
        continue;
      }
      if (_goalTags.contains(word)) {
        kind = TaskKind.goal;
        i++;
        continue;
      }
      if (_startWords.contains(word) || _dueWords.contains(word)) {
        final match = _matchDate(words, i + 1, today);
        if (match != null) {
          if (_startWords.contains(word)) {
            start = match.date;
          } else {
            due = match.date;
          }
          i += 1 + match.length;
          continue;
        }
      }
      final match = _matchDate(words, i, today);
      if (match != null) {
        due = match.date;
        i += match.length;
        continue;
      }
      kept.add(words[i]);
      i++;
    }

    if (start != null && due != null && start.isAfter(due)) start = null;
    return QuickAdd(title: kept.join(' '), startDate: start, dueDate: due, priority: priority, kind: kind);
  }

  static ({DateTime date, int length})? _matchDate(List<String> words, int i, DateTime today) {
    if (i >= words.length) return null;
    String at(int k) => i + k < words.length ? _norm(words[i + k]) : '';
    final w = at(0);

    if (w == 'hoy') return (date: today, length: 1);
    if (w == 'pasado' && at(1) == 'manana') return (date: _add(today, 2), length: 2);
    if (w == 'manana') return (date: _add(today, 1), length: 1);
    if (w == 'en') {
      final n = int.tryParse(at(1));
      final unit = at(2);
      if (n != null && (unit == 'dia' || unit == 'dias')) return (date: _add(today, n), length: 3);
      if (n != null && (unit == 'semana' || unit == 'semanas')) return (date: _add(today, 7 * n), length: 3);
    }
    if (w == 'el' && _weekdays.containsKey(at(1))) {
      return (date: _nextWeekday(today, _weekdays[at(1)]!), length: 2);
    }
    if (_weekdays.containsKey(w)) return (date: _nextWeekday(today, _weekdays[w]!), length: 1);

    final m = _numericDate.firstMatch(w);
    if (m != null) {
      final day = int.parse(m.group(1)!);
      final month = int.parse(m.group(2)!);
      if (month < 1 || month > 12 || day < 1 || day > 31) return null;
      final yearText = m.group(3);
      var year = yearText == null ? today.year : int.parse(yearText);
      if (yearText != null && yearText.length == 2) year += 2000;
      var date = DateTime(year, month, day);
      if (date.month != month) return null; // e.g. 31/2
      if (yearText == null && date.isBefore(today)) date = DateTime(year + 1, month, day);
      return (date: date, length: 1);
    }
    return null;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _add(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);
  static DateTime _nextWeekday(DateTime today, int weekday) => _add(today, (weekday - today.weekday) % 7);

  static String _norm(String w) => w
      .toLowerCase()
      .replaceAll(RegExp(r'[.,;:]+$'), '')
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ñ', 'n');
}
