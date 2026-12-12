import 'package:flutter_test/flutter_test.dart';
import 'package:rumbo/features/quick_add/domain/quick_add_parser.dart';
import 'package:rumbo/features/tasks/domain/task.dart';

void main() {
  // Friday, 2026-12-11.
  final now = DateTime(2026, 12, 11, 15, 30);
  QuickAdd parse(String s) => QuickAddParser.parse(s, now: now);

  test('plain text becomes the title with no dates or priority', () {
    final r = parse('Adelantar el informe');
    expect(r.title, 'Adelantar el informe');
    expect(r.startDate, isNull);
    expect(r.dueDate, isNull);
    expect(r.priority, Priority.none);
    expect(r.kind, TaskKind.task);
  });

  test('relative due dates: hoy, mañana, pasado mañana, en N días', () {
    expect(parse('Pagar hoy').dueDate, DateTime(2026, 12, 11));
    expect(parse('Pagar mañana').dueDate, DateTime(2026, 12, 12));
    expect(parse('Pagar manana').dueDate, DateTime(2026, 12, 12));
    expect(parse('Pagar pasado mañana').dueDate, DateTime(2026, 12, 13));
    expect(parse('Pagar en 3 días').dueDate, DateTime(2026, 12, 14));
    expect(parse('Pagar en 2 semanas').dueDate, DateTime(2026, 12, 25));
    expect(parse('Pagar mañana').title, 'Pagar');
  });

  test('weekday names point to the next occurrence, today included', () {
    expect(parse('Reunión lunes').dueDate, DateTime(2026, 12, 14));
    expect(parse('Reunión el miércoles').dueDate, DateTime(2026, 12, 16));
    expect(parse('Reunión viernes').dueDate, DateTime(2026, 12, 11));
    expect(parse('Reunión el sabado').title, 'Reunión');
  });

  test('numeric dates roll to next year when already past', () {
    expect(parse('Entrega 20/12').dueDate, DateTime(2026, 12, 20));
    expect(parse('Entrega 5/1').dueDate, DateTime(2027, 1, 5));
    expect(parse('Entrega 3/2/2027').dueDate, DateTime(2027, 2, 3));
  });

  test('start and end: "del X al Y", "desde X", "hasta X"', () {
    final r = parse('Sprint del 14/12 al 20/12');
    expect(r.title, 'Sprint');
    expect(r.startDate, DateTime(2026, 12, 14));
    expect(r.dueDate, DateTime(2026, 12, 20));

    final s = parse('Curso desde lunes hasta 30/12');
    expect(s.startDate, DateTime(2026, 12, 14));
    expect(s.dueDate, DateTime(2026, 12, 30));
    expect(parse('Leer para mañana').dueDate, DateTime(2026, 12, 12));
    expect(parse('Leer para mañana').title, 'Leer');
  });

  test('priority tokens and goal tags', () {
    expect(parse('Llamar !alta').priority, Priority.high);
    expect(parse('Llamar !!!').priority, Priority.high);
    expect(parse('Llamar !media').priority, Priority.medium);
    expect(parse('Llamar !baja').priority, Priority.low);
    final g = parse('App nueva #meta !alta');
    expect(g.kind, TaskKind.goal);
    expect(g.title, 'App nueva');
    expect(parse('Correr 10k #objetivo').kind, TaskKind.goal);
  });

  test('words that only look like keywords stay in the title', () {
    final r = parse('Comprar regalo para mamá');
    expect(r.title, 'Comprar regalo para mamá');
    expect(r.dueDate, isNull);
  });

  test('a start after the due date is dropped instead of failing', () {
    final r = parse('X desde 25/12 hasta 20/12');
    expect(r.dueDate, DateTime(2026, 12, 20));
    expect(r.startDate, isNull);
  });

  test('isValid is false when only tokens were written', () {
    expect(parse('mañana !alta').isValid, isFalse);
    expect(parse('Algo').isValid, isTrue);
  });
}
