import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/ui/components.dart';
import '../../../core/ui/format.dart';
import '../../tasks/domain/task.dart';
import '../domain/quick_add_parser.dart';

Future<void> showQuickAdd(BuildContext context) =>
    showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => const QuickAddSheet());

/// One line to capture: type naturally, tap chips to adjust, send, repeat.
class QuickAddSheet extends ConsumerStatefulWidget {
  const QuickAddSheet({super.key});

  @override
  ConsumerState<QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends ConsumerState<QuickAddSheet> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  // Manual choices from chips override what the text says.
  DateTime? _due;
  DateTime? _start;
  Priority? _priority;
  bool? _goal;
  int? _parentId;
  int _added = 0;
  String? _lastAdded;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  QuickAdd get _parsed => QuickAddParser.parse(_text.text);
  DateTime? get _effectiveDue => _due ?? _parsed.dueDate;
  DateTime? get _effectiveStart => _start ?? _parsed.startDate;
  Priority get _effectivePriority => _priority ?? _parsed.priority;
  bool get _effectiveGoal => _goal ?? _parsed.kind == TaskKind.goal;

  Future<void> _submit() async {
    final parsed = _parsed;
    if (!parsed.isValid) {
      HapticFeedback.heavyImpact();
      return;
    }
    var start = _effectiveStart;
    final due = _effectiveDue;
    if (start != null && due != null && start.isAfter(due)) start = null;
    HapticFeedback.mediumImpact();
    await ref
        .read(tasksProvider.notifier)
        .add(
          Task.draft(
            title: parsed.title,
            parentId: _parentId,
            kind: _parentId == null && _effectiveGoal ? TaskKind.goal : TaskKind.task,
            priority: _effectivePriority,
            startDate: start,
            dueDate: due,
          ),
        );
    setState(() {
      _added++;
      _lastAdded = parsed.title;
      _text.clear();
      _due = null;
      _start = null;
      _priority = null;
      _goal = null;
    });
    _focus.requestFocus();
  }

  Future<DateTime?> _pick(DateTime? initial) async {
    final d = await showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    _focus.requestFocus();
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final goals = ref.watch(treeProvider).where((n) => n.task.isGoal && !n.task.isDone).toList();
    final due = _effectiveDue;
    final start = _effectiveStart;
    final priority = _effectivePriority;
    final pColor = AppColors.priority(priority, scheme);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(_parentId == null ? 'Nueva tarea' : 'Nuevo paso', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (c, a) => ScaleTransition(
                        scale: a,
                        child: FadeTransition(opacity: a, child: c),
                      ),
                      child: _added == 0
                          ? const SizedBox.shrink()
                          : Pill(
                              key: ValueKey(_added),
                              icon: Icons.check_rounded,
                              label: _added == 1 ? '«$_lastAdded» lista' : '$_added agregadas',
                              color: AppColors.mint,
                            ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(hintText: '¿Qué tienes pendiente?'),
                  ),
                ),
                const SizedBox(width: 10),
                Pressable(
                  onTap: _submit,
                  scale: 0.9,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _parsed.isValid ? 1 : 0.45,
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(gradient: AppColors.gradient, shape: BoxShape.circle),
                      child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tip: «Informe viernes !alta», «Sprint del 14/12 al 20/12», «App nueva #meta»',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Pill(
                  icon: Icons.wb_sunny_rounded,
                  label: 'Hoy',
                  color: AppColors.peach,
                  filled: due == today,
                  onTap: () => setState(() => _due = due == today ? null : today),
                ),
                Pill(
                  icon: Icons.nightlight_round,
                  label: 'Mañana',
                  color: AppColors.peach,
                  filled: due == tomorrow,
                  onTap: () => setState(() => _due = due == tomorrow ? null : tomorrow),
                ),
                Pill(
                  icon: Icons.event_rounded,
                  label: due != null && due != today && due != tomorrow ? 'Fin: ${friendlyDate(due, now: now)}' : 'Fecha',
                  color: AppColors.peach,
                  filled: due != null && due != today && due != tomorrow,
                  onTap: () async {
                    final d = await _pick(due);
                    if (d != null) setState(() => _due = d);
                  },
                ),
                Pill(
                  icon: Icons.play_arrow_rounded,
                  label: start == null ? 'Inicio' : 'Inicio: ${friendlyDate(start, now: now)}',
                  color: scheme.primary,
                  filled: start != null,
                  onTap: () async {
                    final d = await _pick(start);
                    if (d != null) setState(() => _start = d);
                  },
                  onClear: start == null ? null : () => setState(() => _start = null),
                ),
                Pill(
                  icon: Icons.flag_rounded,
                  label: priority == Priority.none ? 'Prioridad' : priorityLabel(priority),
                  color: priority == Priority.none ? scheme.onSurfaceVariant : pColor,
                  filled: priority != Priority.none,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _priority = Priority.values[(priority.index + 1) % Priority.values.length]);
                  },
                ),
                if (_parentId == null)
                  Pill(
                    icon: Icons.track_changes_rounded,
                    label: 'Meta',
                    color: AppColors.mint,
                    filled: _effectiveGoal,
                    onTap: () => setState(() => _goal = !_effectiveGoal),
                  ),
              ],
            ),
            if (goals.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'AGREGAR COMO PASO DE',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final g in goals)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Pill(
                          icon: Icons.track_changes_rounded,
                          label: g.task.title,
                          color: scheme.primary,
                          filled: _parentId == g.task.id,
                          onTap: () => setState(() => _parentId = _parentId == g.task.id ? null : g.task.id),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ).animate().fadeIn(duration: 250.ms),
    );
  }
}
