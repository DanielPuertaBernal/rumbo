import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/providers.dart';
import '../../../../app/theme.dart';
import '../../../../core/ui/components.dart';
import '../../../../core/ui/format.dart';
import '../../domain/task.dart';
import '../../domain/task_tree.dart';
import '../task_detail_page.dart';

/// One row of the home list. Swipe right to complete, left to delete.
class TaskCard extends ConsumerWidget {
  const TaskCard({super.key, required this.node});

  final TaskNode node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = node.task;
    final controller = ref.read(tasksProvider.notifier);

    return Dismissible(
      key: ValueKey('task-${task.id}'),
      background: _SwipeBackground(
        color: AppColors.mint,
        icon: task.isDone ? Icons.undo_rounded : Icons.check_rounded,
        alignLeft: true,
      ),
      secondaryBackground: const _SwipeBackground(color: AppColors.coral, icon: Icons.delete_outline_rounded, alignLeft: false),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await controller.toggle(task);
          return false;
        }
        return true;
      },
      onDismissed: (_) => deleteWithUndo(context, ref, task),
      child: Pressable(
        onTap: () => openTaskDetail(context, task.id!),
        child: Hero(
          tag: 'task-card-${task.id}',
          flightShuttleBuilder: (_, a, _, _, toCtx) => Material(type: MaterialType.transparency, child: toCtx.widget),
          child: Material(
            type: MaterialType.transparency,
            child: task.isGoal ? _GoalBody(node: node) : _TaskBody(node: node),
          ),
        ),
      ),
    );
  }
}

class _TaskBody extends ConsumerWidget {
  const _TaskBody({required this.node});

  final TaskNode node;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = node.task;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final pColor = AppColors.priority(task.priority, scheme);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      decoration: _cardDecoration(scheme),
      child: Row(
        children: [
          CheckBubble(done: task.isDone, color: pColor, onTap: () => ref.read(tasksProvider.notifier).toggle(task)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: TextStyle(
                    fontFamily: AppTheme.font,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: task.isDone ? scheme.onSurfaceVariant : scheme.onSurface,
                    decoration: task.isDone ? TextDecoration.lineThrough : null,
                    decorationColor: scheme.onSurfaceVariant,
                  ),
                  child: Text(task.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
                if (_hasMeta(task, node)) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: _meta(task, node, scheme, now)),
                ],
              ],
            ),
          ),
          if (task.priority == Priority.high && !task.isDone) Icon(Icons.local_fire_department_rounded, color: pColor, size: 20),
        ],
      ),
    );
  }
}

class _GoalBody extends StatelessWidget {
  const _GoalBody({required this.node});

  final TaskNode node;

  @override
  Widget build(BuildContext context) {
    final task = node.task;
    final scheme = Theme.of(context).colorScheme;
    final next = node.nextStep;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(scheme),
      child: Row(
        children: [
          ProgressRing(
            value: node.progress,
            size: 52,
            stroke: 6,
            child: Text('${(node.progress * 100).round()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('🎯 ', style: TextStyle(fontSize: 14)),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  node.hasChildren
                      ? next == null
                            ? '¡Todos los pasos listos! 🎉'
                            : 'Sigue: ${next.task.title}'
                      : 'Agrega los pasos para llegar ahí',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: GradientBar(value: node.progress, height: 6)),
                    const SizedBox(width: 10),
                    Text(
                      '${node.hasChildren ? node.doneLeafCount : 0}/${node.hasChildren ? node.leafCount : 0}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _cardDecoration(ColorScheme scheme) => BoxDecoration(
  color: scheme.surfaceContainerLow,
  borderRadius: BorderRadius.circular(22),
  border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
  boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.06), blurRadius: 18, offset: const Offset(0, 6))],
);

bool _hasMeta(Task t, TaskNode n) => t.dueDate != null || t.startDate != null || n.hasChildren || t.priority != Priority.none;

List<Widget> _meta(Task t, TaskNode n, ColorScheme scheme, DateTime now) => [
  if (t.startDate != null)
    Pill(
      icon: Icons.play_arrow_rounded,
      label: friendlyDate(t.startDate!, now: now),
    ),
  if (t.dueDate != null)
    Pill(
      icon: Icons.event_rounded,
      label: friendlyDate(t.dueDate!, now: now),
      color: t.isOverdue(now) ? AppColors.coral : null,
    ),
  if (n.hasChildren) Pill(icon: Icons.checklist_rounded, label: '${n.doneLeafCount}/${n.leafCount}', color: scheme.primary),
  if (t.priority != Priority.none && !t.isDone)
    Pill(icon: Icons.flag_rounded, label: priorityLabel(t.priority), color: AppColors.priority(t.priority, scheme)),
];

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.color, required this.icon, required this.alignLeft});

  final Color color;
  final IconData icon;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    padding: const EdgeInsets.symmetric(horizontal: 24),
    alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(22)),
    child: Icon(icon, color: color, size: 26),
  );
}

/// Deletes a task (and its subtasks) offering an undo.
Future<void> deleteWithUndo(BuildContext context, WidgetRef ref, Task task) async {
  final messenger = ScaffoldMessenger.of(context);
  final controller = ref.read(tasksProvider.notifier);
  final removed = await controller.remove(task);
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text('Eliminada: ${task.title}'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => controller.restore(removed)),
      ),
    );
}
