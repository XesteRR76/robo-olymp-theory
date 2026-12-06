import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/topic.dart';
import '../providers/app_providers.dart';

class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(progressProvider);
    final tasksTotal = ref.watch(tasksProvider).asData?.value.length ?? 320;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return progressAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка статистики: $err')),
      data: (progress) {
        final topicList = TopicId.values
            .map((t) => progress.topicStats[t] ??
                TopicStat(
                    topic: t,
                    totalAttempts: 0,
                    correctAttempts: 0,
                    uniqueSolved: 0))
            .toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Статистика и аналитика подготовки',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Chip(
                                  label: Text(
                                      'Уникально решено: ${progress.uniqueSolvedCount} / $tasksTotal')),
                              Chip(
                                  label: Text(
                                      'Всего попыток: ${progress.totalAttempts}')),
                              Chip(
                                  label: Text(
                                      'Точность: ${progress.overallAccuracyPct.toStringAsFixed(1)}%')),
                              Chip(
                                  label: Text(
                                      'В избранном: ${progress.bookmarks.length}')),
                              Chip(
                                  label: Text(
                                      'К повторению (SM-2): ${progress.dueReviews.length}')),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'График освоения по темам ВсОШ (%)',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 220,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _TopicBarChartPainter(
                                stats: topicList,
                                scheme: scheme,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...topicList.map(
                            (st) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Icon(st.topic.icon, size: 17),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text(st.topic.titleRu)),
                                  Text(
                                    'Попыток: ${st.totalAttempts} • Точность: ${st.accuracy.toStringAsFixed(0)}% • Частота ВсОШ: ${st.topic.olympiadFrequencyPct}%',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Категории ошибок',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Chip(
                                avatar: const Icon(Icons.functions, size: 16),
                                label: Text(
                                    'Формулы / теория: ${progress.errorCategories['formula'] ?? 0}'),
                              ),
                              Chip(
                                avatar: const Icon(Icons.calculate, size: 16),
                                label: Text(
                                    'Вычисления / единицы: ${progress.errorCategories['calculation'] ?? 0}'),
                              ),
                              Chip(
                                avatar: const Icon(Icons.code, size: 16),
                                label: Text(
                                    'Программирование C++: ${progress.errorCategories['programming'] ?? 0}'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'История пробных олимпиад',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (progress.mockExams.isEmpty)
                            const Text(
                                'Пробные туры ещё не пройдены. Перейдите в раздел «Пробная олимпиада».')
                          else
                            ...progress.mockExams.map(
                              (ex) => ListTile(
                                dense: true,
                                leading:
                                    const Icon(Icons.emoji_events_outlined),
                                title: Text(ex.title),
                                subtitle: Text(
                                  '${ex.variantKind} • Верно ${ex.solvedCorrect}/${ex.totalTasks} • ${ex.durationSec ~/ 60} мин',
                                ),
                                trailing: Text(
                                  '${ex.earnedPoints}/${ex.maxPoints} б.',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopicBarChartPainter extends CustomPainter {
  final List<TopicStat> stats;
  final ColorScheme scheme;

  _TopicBarChartPainter({required this.stats, required this.scheme});

  @override
  void paint(Canvas canvas, Size size) {
    if (stats.isEmpty) return;
    final chartH = size.height - 46;
    final n = stats.length;
    final groupW = (size.width - 24) / n;
    final barW = (groupW * 0.56).clamp(14.0, 38.0);

    canvas.drawLine(
      Offset(12, chartH),
      Offset(size.width - 12, chartH),
      Paint()
        ..color = scheme.outlineVariant
        ..strokeWidth = 1.5,
    );

    for (var i = 0; i < n; i++) {
      final st = stats[i];
      final xCenter = 12 + i * groupW + groupW / 2;
      final acc = st.totalAttempts == 0 ? 0.0 : st.accuracy.clamp(0.0, 100.0);
      final bh = (acc / 100.0) * (chartH - 18);

      final rect = Rect.fromLTWH(
        xCenter - barW / 2,
        chartH - bh,
        barW,
        bh,
      );
      final color = acc >= 75
          ? const Color(0xFF10B981)
          : (acc >= 45 ? scheme.primary : scheme.error);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          rect,
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        Paint()..color = color.withValues(alpha: 0.85),
      );

      final labelTp = TextPainter(
        text: TextSpan(
          text: st.topic.shortTitleRu.split(' ').first,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 9.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      labelTp.paint(
        canvas,
        Offset(xCenter - labelTp.width / 2, chartH + 6),
      );

      final pctTp = TextPainter(
        text: TextSpan(
          text: '${acc.round()}%',
          style: TextStyle(
              color: scheme.onSurface,
              fontSize: 10,
              fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      pctTp.paint(
        canvas,
        Offset(xCenter - pctTp.width / 2, mathMax(2.0, chartH - bh - 15)),
      );
    }
  }

  double mathMax(double a, double b) => a > b ? a : b;

  @override
  bool shouldRepaint(covariant _TopicBarChartPainter oldDelegate) => true;
}
