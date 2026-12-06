import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/topic.dart';
import '../providers/app_providers.dart';
import '../widgets/task_player_widget.dart';

enum _TrainingMode {
  mistakesSm2(
    'Повторить все ошибки (SM-2)',
    'Интервальное повторение задач, в которых ранее были допущены промахи.',
    Icons.replay_circle_filled_outlined,
  ),
  random10(
    '10 случайных задач',
    'Взвешенная подборка 10 задач с приоритетом ваших слабых тем.',
    Icons.shuffle_outlined,
  ),
  weakTopic(
    'Тренировать самую слабую тему',
    'Серия задач от базового к олимпиадному по теме с наименьшей точностью.',
    Icons.gps_fixed_outlined,
  ),
  quick15(
    'Быстрая тренировка (15 мин)',
    'Динамичная сессия с таймером на 15 минут: 6 разноуровневых задач.',
    Icons.timer_10_select_outlined,
  ),
  full60(
    'Полное занятие (60 мин)',
    'Глубокая тренировка на 60 минут: 15 задач по приоритетным разделам ВсОШ.',
    Icons.fitness_center_outlined,
  ),
  calcSprint(
    'Смешанный спринт по расчётам',
    'Только расчётные задачи с числами и единицами измерения для скорости вычислений.',
    Icons.calculate_outlined,
  );

  final String title;
  final String desc;
  final IconData icon;
  const _TrainingMode(this.title, this.desc, this.icon);
}

class ReviewMistakesScreen extends ConsumerStatefulWidget {
  const ReviewMistakesScreen({super.key});

  @override
  ConsumerState<ReviewMistakesScreen> createState() =>
      _ReviewMistakesScreenState();
}

class _ReviewMistakesScreenState extends ConsumerState<ReviewMistakesScreen> {
  _TrainingMode? _activeMode;
  List<TaskItem> _sessionTasks = [];
  int _idx = 0;
  Timer? _timer;
  int? _remainingSec;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startMode(
    _TrainingMode mode,
    List<TaskItem> allTasks,
    ProgressState progress,
  ) {
    final rng = math.Random(DateTime.now().millisecondsSinceEpoch & 0xFFFF);
    final taskMap = {for (final t in allTasks) t.id: t};
    var picked = <TaskItem>[];
    int? timerSec;

    switch (mode) {
      case _TrainingMode.mistakesSm2:
        final dueIds = progress.dueReviews.map((r) => r.taskId).toList();
        for (final id in dueIds) {
          if (taskMap.containsKey(id)) picked.add(taskMap[id]!);
        }
        if (picked.isEmpty) {
          // Include items sorted by wrongCount
          final wrongFirst = [...progress.srQueue]
            ..sort((a, b) => b.wrongCount.compareTo(a.wrongCount));
          for (final item in wrongFirst.where((w) => w.wrongCount > 0)) {
            if (taskMap.containsKey(item.taskId)) {
              picked.add(taskMap[item.taskId]!);
            }
          }
        }

      case _TrainingMode.random10:
        final weakTopics =
            progress.weakestTopics.take(3).map((e) => e.topic).toSet();
        final weighted = [
          ...allTasks.where((t) => weakTopics.contains(t.topic)),
          ...allTasks.where((t) => weakTopics.contains(t.topic)),
          ...allTasks,
        ]..shuffle(rng);
        final seen = <String>{};
        for (final t in weighted) {
          if (seen.add(t.id)) {
            picked.add(t);
            if (picked.length >= 10) break;
          }
        }

      case _TrainingMode.weakTopic:
        final targetTopic = progress.weakestTopics.isNotEmpty
            ? progress.weakestTopics.first.topic
            : TopicId.arduinoMcu;
        picked = allTasks.where((t) => t.topic == targetTopic).toList()
          ..sort((a, b) => a.difficulty.index.compareTo(b.difficulty.index));
        if (picked.length > 12) picked = picked.sublist(0, 12);

      case _TrainingMode.quick15:
        final copy = [...allTasks]..shuffle(rng);
        picked = copy.take(6).toList();
        timerSec = 15 * 60;

      case _TrainingMode.full60:
        final copy = [...allTasks]..shuffle(rng);
        picked = copy.take(15).toList();
        timerSec = 60 * 60;

      case _TrainingMode.calcSprint:
        final calc = allTasks
            .where((t) =>
                t.type == TaskType.numberInput ||
                t.type == TaskType.numberWithUnit)
            .toList()
          ..shuffle(rng);
        picked = calc.take(10).toList();
    }

    _timer?.cancel();
    setState(() {
      _activeMode = mode;
      _sessionTasks = picked;
      _idx = 0;
      _remainingSec = timerSec;
    });

    if (timerSec != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if ((_remainingSec ?? 0) <= 1) {
          _timer?.cancel();
          setState(() => _remainingSec = 0);
        } else {
          setState(() => _remainingSec = (_remainingSec ?? 1) - 1);
        }
      });
    }
  }

  void _stopSession() {
    _timer?.cancel();
    setState(() {
      _activeMode = null;
      _sessionTasks = [];
      _remainingSec = null;
    });
  }

  String _fmtTimer(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final progressAsync = ref.watch(progressProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки задач: $err')),
      data: (allTasks) => progressAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Ошибка прогресса: $err')),
        data: (progress) {
          if (_activeMode != null) {
            if (_sessionTasks.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_outline,
                              size: 48, color: Color(0xFF10B981)),
                          const SizedBox(height: 12),
                          const Text(
                            'Очередь ошибок SM-2 сейчас пуста!',
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Решите задачи из банка, диагностики или пробника — промахи автоматически попадут в интервальное повторение.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            onPressed: _stopSession,
                            child: const Text('Выбрать другой режим'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            final task = _sessionTasks[_idx];
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        alignment: WrapAlignment.spaceBetween,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _stopSession,
                            icon: const Icon(Icons.arrow_back),
                            label: const Text('К выбору режима'),
                          ),
                          Chip(
                            label: Text(
                                '${_activeMode!.title} • ${_idx + 1}/${_sessionTasks.length}'),
                          ),
                          if (_remainingSec != null)
                            Chip(
                              avatar: const Icon(Icons.timer_outlined, size: 16),
                              label: Text(_fmtTimer(_remainingSec!)),
                              backgroundColor: scheme.secondaryContainer,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TaskPlayerWidget(
                        key: ValueKey('review_${task.id}_$_idx'),
                        task: task,
                        onNextTask: _idx + 1 < _sessionTasks.length
                            ? () => setState(() => _idx++)
                            : _stopSession,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final due = progress.dueReviews;
          final weakTopic = progress.weakestTopics.isNotEmpty
              ? progress.weakestTopics.first.topic
              : TopicId.arduinoMcu;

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
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Работа над ошибками и адаптивные тренировки',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'К повторению по алгоритму SM-2 сейчас: ${due.length} задач. Рекомендуемая слабая тема: ${weakTopic.titleRu}.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (ctx, c) {
                        final cols =
                            c.maxWidth >= 820 ? 3 : (c.maxWidth >= 520 ? 2 : 1);
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _TrainingMode.values.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            mainAxisExtent: 148,
                          ),
                          itemBuilder: (_, i) {
                            final m = _TrainingMode.values[i];
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(m.icon, color: scheme.primary),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            m.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Expanded(
                                      child: Text(
                                        m.desc,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: FilledButton.tonal(
                                        onPressed: () =>
                                            _startMode(m, allTasks, progress),
                                        child: const Text('Запустить'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
