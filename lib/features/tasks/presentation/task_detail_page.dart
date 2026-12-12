import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/ui/components.dart';
import '../../../core/ui/format.dart';
import '../../quick_add/domain/quick_add_parser.dart';
import '../domain/task.dart';
import '../domain/task_tree.dart';
import 'widgets/task_card.dart';

void openTaskDetail(BuildContext context, int id) {
  Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => TaskDetailPage(taskId: id),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class TaskDetailPage extends ConsumerStatefulWidget {
  const TaskDetailPage({super.key, required this.taskId});

  final int taskId;

  @override
  ConsumerState<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends ConsumerState<TaskDetailPage> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  final _subtask = TextEditingController();
  final _subtaskFocus = FocusNode();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController();
    _notes = TextEditingController();
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _subtask.dispose();
    _subtaskFocus.dispose();
    super.dispose();
  }

  TasksController get _controller => ref.read(tasksProvider.notifier);

  Future<void> _save(Task task) async {
    try {
      await _controller.save(task);
    } on ArgumentError catch (e) {
      _toast(e.name == 'startDate' ? 'El inicio no puede ser después del fin' : 'El título no puede estar vacío');
    }
  }

  void _toast(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _addSubtask(Task parent) async {
    final parsed = QuickAddParser.parse(_subtask.text);
    if (!parsed.isValid) return;
    HapticFeedback.selectionClick();
    await _controller.add(
      Task.draft(
        title: parsed.title,
        parentId: parent.id,
        priority: parsed.priority,
        startDate: parsed.startDate,
        dueDate: parsed.dueDate,
      ),
    );
    _subtask.clear();
    _subtaskFocus.requestFocus();
  }

  Future<DateTime?> _pickDate(DateTime? initial) => showDatePicker(
    context: context,
    initialDate: initial ?? DateTime.now(),
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
  );

  @override
  Widget build(BuildContext context) {
    final node = ref.watch(nodeProvider(widget.taskId));
    if (node == null) {
      return const Scaffold(body: Center(child: Text('Esta tarea ya no existe')));
    }
    final task = node.task;
    if (!_initialized) {
      _title.text = task.title;
      _notes.text = task.notes ?? '';
      _initialized = true;
    }
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final parent = task.parentId == null ? null : ref.watch(nodeProvider(task.parentId!));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            tooltip: 'Eliminar',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () {
              Navigator.of(context).pop();
              deleteWithUndo(context, ref, task);
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: [
          if (parent != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Pill(
                icon: Icons.subdirectory_arrow_left_rounded,
                label: 'Parte de: ${parent.task.title}',
                color: scheme.primary,
                onTap: () => openTaskDetail(context, parent.task.id!),
              ),
            ),
          Hero(
            tag: 'task-card-${task.id}',
            child: Material(
              type: MaterialType.transparency,
              child: TextField(
                controller: _title,
                maxLines: null,
                textInputAction: TextInputAction.done,
                style: Theme.of(context).textTheme.headlineMedium,
                decoration: const InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (v) => _save(task.copyWith(title: v)),
                onTapOutside: (_) {
                  FocusScope.of(context).unfocus();
                  if (_title.text.trim() != task.title && _title.text.trim().isNotEmpty)
                    _save(task.copyWith(title: _title.text.trim()));
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          _Label('Prioridad'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in Priority.values)
                Pill(
                  icon: Icons.flag_rounded,
                  label: priorityLabel(p),
                  color: AppColors.priority(p, scheme),
                  filled: task.priority == p,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _save(task.copyWith(priority: p));
                  },
                ),
            ],
          ),
          const SizedBox(height: 18),
          _Label('Fechas'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill(
                icon: Icons.play_arrow_rounded,
                label: task.startDate == null ? 'Inicio (opcional)' : 'Inicio: ${friendlyDate(task.startDate!, now: now)}',
                color: scheme.primary,
                filled: task.startDate != null,
                onTap: () async {
                  final d = await _pickDate(task.startDate);
                  if (d != null) _save(task.copyWith(startDate: d));
                },
                onClear: task.startDate == null ? null : () => _save(task.copyWith(startDate: null)),
              ),
              Pill(
                icon: Icons.event_rounded,
                label: task.dueDate == null ? 'Fecha límite' : 'Fin: ${friendlyDate(task.dueDate!, now: now)}',
                color: task.isOverdue(now) ? AppColors.coral : AppColors.peach,
                filled: task.dueDate != null,
                onTap: () async {
                  final d = await _pickDate(task.dueDate);
                  if (d != null) _save(task.copyWith(dueDate: d));
                },
                onClear: task.dueDate == null ? null : () => _save(task.copyWith(dueDate: null)),
              ),
              Pill(
                icon: Icons.track_changes_rounded,
                label: task.isGoal ? 'Es una meta' : 'Convertir en meta',
                color: AppColors.mint,
                filled: task.isGoal,
                onTap: () => _save(task.copyWith(kind: task.isGoal ? TaskKind.task : TaskKind.goal)),
              ),
            ],
          ),
          const SizedBox(height: 22),
          if (node.hasChildren) _ProgressCard(node: node).animate().fadeIn(duration: 350.ms).slideY(begin: 0.1),
          const SizedBox(height: 10),
          _Label(task.isGoal ? 'Pasos para llegar' : 'Subtareas'),
          ...[
            for (final (i, child) in node.children.indexed)
              _SubtaskRow(node: child).animate(delay: (30 * i).ms).fadeIn(duration: 260.ms).slideX(begin: 0.05),
          ],
          const SizedBox(height: 6),
          TextField(
            controller: _subtask,
            focusNode: _subtaskFocus,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _addSubtask(task),
            decoration: InputDecoration(
              hintText: task.isGoal ? 'Añadir paso… (ej: mockup viernes !alta)' : 'Añadir subtarea…',
              prefixIcon: Icon(Icons.add_rounded, color: scheme.primary),
              suffixIcon: IconButton(
                icon: Icon(Icons.arrow_upward_rounded, color: scheme.primary),
                onPressed: () => _addSubtask(task),
              ),
            ),
          ),
          const SizedBox(height: 22),
          _Label('Notas'),
          TextField(
            controller: _notes,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(hintText: 'Detalles, enlaces, ideas…'),
            onTapOutside: (_) {
              FocusScope.of(context).unfocus();
              final text = _notes.text.trim();
              if (text != (task.notes ?? '')) _save(task.copyWith(notes: text.isEmpty ? null : text));
            },
          ),
          const SizedBox(height: 28),
          Pressable(
            onTap: () {
              HapticFeedback.mediumImpact();
              _controller.toggle(task);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: task.isDone ? null : AppColors.gradient,
                color: task.isDone ? scheme.surfaceContainerHigh : null,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                task.isDone ? 'Reabrir' : (task.isGoal ? '¡Meta cumplida!' : 'Marcar como hecha'),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: task.isDone ? scheme.onSurface : Colors.white),
              ),
            ),
          ),
          if (task.isDone && task.completedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Completada ${friendlyDate(task.completedAt!, now: now).toLowerCase()} ✨',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 2),
    child: Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.node});

  final TaskNode node;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final next = node.nextStep;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(24)),
      child: Row(
        children: [
          ProgressRing(
            value: node.progress,
            size: 72,
            stroke: 8,
            child: Text('${(node.progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${node.doneLeafCount} de ${node.leafCount} listos', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  next == null ? '¡Lo lograste! 🎉' : 'Sigue: ${next.task.title}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtaskRow extends ConsumerWidget {
  const _SubtaskRow({required this.node});

  final TaskNode node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = node.task;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    return Dismissible(
      key: ValueKey('sub-${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.coral),
      ),
      onDismissed: (_) => deleteWithUndo(context, ref, task),
      child: Pressable(
        onTap: () => openTaskDetail(context, task.id!),
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
          decoration: BoxDecoration(color: scheme.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              CheckBubble(
                size: 24,
                done: task.isDone,
                color: AppColors.priority(task.priority, scheme),
                onTap: () => ref.read(tasksProvider.notifier).toggle(task),
              ),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                    color: task.isDone ? scheme.onSurfaceVariant : scheme.onSurface,
                  ),
                ),
              ),
              if (node.hasChildren)
                Text(
                  ' ${node.doneLeafCount}/${node.leafCount}',
                  style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700),
                ),
              if (task.dueDate != null)
                Text(
                  '  ${friendlyDate(task.dueDate!, now: now)}',
                  style: TextStyle(fontSize: 12.5, color: task.isOverdue(now) ? AppColors.coral : scheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
