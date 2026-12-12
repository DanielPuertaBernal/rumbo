import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/ui/components.dart';
import '../../../core/ui/format.dart';
import '../../settings/presentation/settings_sheet.dart';
import '../application/task_sections.dart';
import '../domain/task_tree.dart';
import 'task_detail_page.dart';
import 'widgets/task_card.dart';

final taskFilterProvider = NotifierProvider<TaskFilterController, TaskFilter>(TaskFilterController.new);

class TaskFilterController extends Notifier<TaskFilter> {
  @override
  TaskFilter build() => TaskFilter.all;
  void set(TaskFilter f) => state = f;
}

class TasksPage extends ConsumerWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(tasksProvider);
    final roots = ref.watch(treeProvider);
    final filter = ref.watch(taskFilterProvider);
    final now = DateTime.now();
    final sections = groupForHome(roots, filter, now: now);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      slivers: [
        SliverToBoxAdapter(child: _Header(now: now)),
        SliverToBoxAdapter(
          child: _FocusCard(roots: roots, now: now),
        ),
        SliverToBoxAdapter(child: _FilterBar(selected: filter)),
        if (async.isLoading && !async.hasValue)
          const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
        else if (sections.isEmpty)
          SliverToBoxAdapter(
            child: _empty(filter).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95)),
          )
        else
          for (final section in sections) ...[
            SliverToBoxAdapter(child: _SectionTitle(section: section)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverList.builder(
                itemCount: section.nodes.length,
                itemBuilder: (context, i) => TaskCard(
                  key: ValueKey(section.nodes[i].task.id),
                  node: section.nodes[i],
                ).animate(delay: (40 * i).ms).fadeIn(duration: 320.ms).slideY(begin: 0.15, curve: Curves.easeOutCubic),
              ),
            ),
          ],
        const SliverToBoxAdapter(child: SizedBox(height: 140)),
      ],
    );
  }

  Widget _empty(TaskFilter f) => switch (f) {
    TaskFilter.done => const EmptyState(
      emoji: '🌱',
      title: 'Aún nada terminado',
      message: 'Cuando completes algo, aparecerá aquí.',
    ),
    TaskFilter.goals => const EmptyState(
      emoji: '🎯',
      title: 'Sin metas todavía',
      message: 'Escribe algo como «App nueva #meta» y ve agregándole pasos con el tiempo.',
    ),
    TaskFilter.today => const EmptyState(emoji: '☕', title: 'Nada para hoy', message: 'Respira. Hoy no tienes nada urgente.'),
    _ => const EmptyState(
      emoji: '🌤️',
      title: 'Todo en calma',
      message: 'Toca + y escribe lo que tienes pendiente. Ej: «Informe viernes !alta».',
    ),
  };
}

class _Header extends ConsumerWidget {
  const _Header({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final stats = ref.watch(statsProvider);
    final today = stats.lastSevenDays.last;
    final open = stats.dueToday + stats.overdue;
    final ratio = today + open == 0 ? 0.0 : today / (today + open);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${greeting(now)} 👋',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(longToday(now), style: Theme.of(context).textTheme.headlineSmall),
              ],
            ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.05),
          ),
          ProgressRing(
            value: ratio,
            size: 50,
            stroke: 5,
            child: Text('$today', style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            tooltip: 'Ajustes',
            onPressed: () => showSettingsSheet(context),
            icon: Icon(Icons.tune_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Highlights the single most useful next action, with its goal context.
class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.roots, required this.now});

  final List<TaskNode> roots;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final focus = _pickFocus(roots, now);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(a), child: child),
      ),
      child: focus == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              key: ValueKey(focus.$1.task.id),
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: Pressable(
                onTap: () => openTaskDetail(context, (focus.$2 ?? focus.$1).task.id!),
                child:
                    Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: AppColors.gradient,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.violet.withValues(alpha: 0.35),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      focus.$2 == null ? 'TU SIGUIENTE PASO' : 'PARA «${focus.$2!.task.title.toUpperCase()}»',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.8),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      focus.$1.task.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        height: 1.2,
                                      ),
                                    ),
                                    if (focus.$1.task.dueDate != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '📅 ${friendlyDate(focus.$1.task.dueDate!, now: now)}',
                                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.22), shape: BoxShape.circle),
                                child: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                              ),
                            ],
                          ),
                        )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .shimmer(duration: 2400.ms, delay: 1800.ms, color: Colors.white24),
              ),
            ),
    );
  }

  /// Most urgent pending leaf: overdue/today first, then by priority and date.
  /// Returns the leaf and, when it belongs to a goal, that goal.
  static (TaskNode, TaskNode?)? _pickFocus(List<TaskNode> roots, DateTime now) {
    final candidates = <(TaskNode, TaskNode?)>[];
    for (final root in roots.where((r) => !r.task.isDone)) {
      if (root.hasChildren) {
        final next = root.nextStep;
        if (next != null) candidates.add((next, root.task.isGoal ? root : null));
      } else if (!root.task.isGoal) {
        candidates.add((root, null));
      }
    }
    if (candidates.isEmpty) return null;
    final today = DateTime(now.year, now.month, now.day);
    int score((TaskNode, TaskNode?) c) {
      final t = c.$1.task;
      final due = t.dueDate;
      var s = t.priority.index * 10;
      if (due != null) {
        final days = due.difference(today).inDays;
        s += days <= 0 ? 40 : (days < 3 ? 20 : 5);
      }
      if (c.$2 != null) s += 3;
      return s;
    }

    candidates.sort((a, b) => score(b).compareTo(score(a)));
    return candidates.first;
  }
}

class _FilterBar extends ConsumerWidget {
  const _FilterBar({required this.selected});

  final TaskFilter selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
        children: [
          for (final f in TaskFilter.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Pressable(
                scale: 0.92,
                onTap: () => ref.read(taskFilterProvider.notifier).set(f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: f == selected ? scheme.onSurface : scheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 260),
                    style: TextStyle(
                      fontFamily: AppTheme.font,
                      fontWeight: FontWeight.w700,
                      color: f == selected ? scheme.surface : scheme.onSurfaceVariant,
                    ),
                    child: Text(f.label),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.section});

  final TaskSection section;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = section.title == 'Vencidas' ? AppColors.coral : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 6),
      child: Row(
        children: [
          Text(
            section.title.toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: color),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(99)),
            child: Text(
              '${section.nodes.length}',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
