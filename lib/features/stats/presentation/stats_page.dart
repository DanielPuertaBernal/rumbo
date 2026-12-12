import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../app/theme.dart';
import '../../../core/ui/components.dart';
import '../../../core/ui/format.dart';
import '../../tasks/domain/task.dart';
import '../../tasks/presentation/task_detail_page.dart';
import '../domain/stats.dart';

class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(statsProvider);
    final scheme = Theme.of(context).colorScheme;
    final cards = <Widget>[
      _Hero(stats: stats),
      Row(
        children: [
          Expanded(
            child: _Metric(emoji: '🔥', value: stats.streak, label: stats.streak == 1 ? 'día de racha' : 'días de racha'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Metric(emoji: '⚡', value: stats.completedThisWeek, label: 'esta semana'),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: _Metric(emoji: '📌', value: stats.dueToday, label: 'vencen hoy'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Metric(emoji: '⏰', value: stats.overdue, label: 'vencidas', alert: stats.overdue > 0),
          ),
        ],
      ),
      _Card(
        title: 'Últimos 7 días',
        child: _WeekChart(values: stats.lastSevenDays),
      ),
      _Card(
        title: 'Pendientes por prioridad',
        child: _PriorityBreakdown(stats: stats),
      ),
      if (stats.goals.isNotEmpty)
        _Card(
          title: 'Metas',
          child: Column(
            children: [
              for (final g in stats.goals)
                Pressable(
                  onTap: () => openTaskDetail(context, g.task.id!),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '🎯 ${g.task.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            Text(
                              '${(g.progress * 100).round()}%',
                              style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        GradientBar(value: g.progress),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
    ];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 140),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text('Tu progreso', style: Theme.of(context).textTheme.headlineSmall),
        ),
        for (final (i, card) in cards.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: card.animate(delay: (60 * i).ms).fadeIn(duration: 380.ms).slideY(begin: 0.12, curve: Curves.easeOutCubic),
          ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({this.title, required this.child, this.padding = const EdgeInsets.all(18)});

  final String? title;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[Text(title!, style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 14)],
          child,
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.stats});

  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final message = switch (stats.completionRate) {
      _ when stats.total == 0 => 'Agrega tu primera tarea y empieza el rumbo.',
      >= 0.8 => '¡Vas volando! Casi todo resuelto.',
      >= 0.5 => 'Buen ritmo, más de la mitad lista.',
      >= 0.2 => 'Paso a paso, vas avanzando.',
      _ => 'Un pequeño avance hoy cuenta mucho.',
    };
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.3), blurRadius: 24, offset: const Offset(0, 10))],
      ),
      child: Row(
        children: [
          ProgressRing(
            value: stats.completionRate,
            size: 96,
            stroke: 10,
            color: Colors.white,
            track: Colors.white.withValues(alpha: 0.25),
            child: _Counter(
              value: (stats.completionRate * 100).round(),
              suffix: '%',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${stats.done} de ${stats.total} resueltas',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(message, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.emoji, required this.value, required this.label, this.alert = false});

  final String emoji;
  final int value;
  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Card(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 26)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Counter(
                  value: value,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: alert ? AppColors.coral : scheme.onSurface),
                ),
                Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.value, required this.style, this.suffix = ''});

  final int value;
  final TextStyle style;
  final String suffix;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text('${v.round()}$suffix', style: style),
  );
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final max = values.fold(0, (a, b) => a > b ? a : b);
    return SizedBox(
      height: 170,
      child: BarChart(
        BarChartData(
          maxY: (max < 3 ? 3 : max + 1).toDouble(),
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => scheme.onSurface,
              getTooltipItem: (group, _, rod, _) =>
                  BarTooltipItem('${rod.toY.round()}', TextStyle(color: scheme.surface, fontWeight: FontWeight.w800)),
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final day = now.subtract(Duration(days: 6 - value.toInt()));
                  final label = value.toInt() == 6 ? 'Hoy' : DateFormat('EEE', 'es').format(day).substring(0, 2);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      label,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: scheme.onSurfaceVariant),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i].toDouble(),
                    width: 22,
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xFF8E7CFF), Color(0xFFFF9F8A)],
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: (max < 3 ? 3 : max + 1).toDouble(),
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

class _PriorityBreakdown extends StatelessWidget {
  const _PriorityBreakdown({required this.stats});

  final Stats stats;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = stats.pending;
    final order = Priority.values.reversed.toList();
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 14,
            child: total == 0
                ? Container(color: scheme.outlineVariant)
                : Row(
                    children: [
                      for (final p in order)
                        if (stats.pendingByPriority[p]! > 0)
                          Expanded(
                            flex: stats.pendingByPriority[p]!,
                            child: Container(color: AppColors.priority(p, scheme)),
                          ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 14,
          runSpacing: 8,
          children: [
            for (final p in order)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: AppColors.priority(p, scheme), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${priorityLabel(p)} · ${stats.pendingByPriority[p]}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
