import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/topic.dart';
import '../models/user_progress.dart';
import '../providers/app_providers.dart';
import '../services/answer_evaluator.dart';
import '../widgets/engineering_tools_panel.dart';
import '../widgets/math_text.dart';
import '../widgets/task_player_widget.dart';

enum _ExamPhase { lobby, running, finished }

class _ExamPreset {
  final String id;
  final String title;
  final String variantKind;
  final String subtitle;
  final int taskCount;

  const _ExamPreset({
    required this.id,
    required this.title,
    required this.variantKind,
    required this.subtitle,
    required this.taskCount,
  });
}

const _presets = [
  _ExamPreset(
    id: 'spb_format',
    title: 'Тренировочный вариант по формату СПб 2025/26',
    variantKind: 'Формат СПб (авторская подборка)',
    subtitle: 'Акцент на Arduino C++, механике, мобильных роботах и электротехнике.',
    taskCount: 10,
  ),
  _ExamPreset(
    id: 'msk_format',
    title: 'Тренировочный вариант по формату Москвы 2025/26',
    variantKind: 'Формат Москва (авторская подборка)',
    subtitle: '14 задач: много схемотехники, логических схем, датчиков и одометрии.',
    taskCount: 14,
  ),
  _ExamPreset(
    id: 'author_26_27',
    title: 'Полный авторский пробник 2026/27 (ТК + ТА)',
    variantKind: 'Авторский пробник (ЦПМК ТК+ТА)',
    subtitle: 'Включает классические расчёты ТК и стохастическую обработку датчиков ТА.',
    taskCount: 12,
  ),
];

class MockExamScreen extends ConsumerStatefulWidget {
  const MockExamScreen({super.key});

  @override
  ConsumerState<MockExamScreen> createState() => _MockExamScreenState();
}

class _MockExamScreenState extends ConsumerState<MockExamScreen> {
  _ExamPhase _phase = _ExamPhase.lobby;
  _ExamPreset _preset = _presets.first;
  int _durationMinutes = 120;

  List<TaskItem> _examTasks = [];
  int _curIdx = 0;
  final Map<String, String> _answers = {};
  final Set<String> _flagged = {};
  Timer? _timer;
  int _remainingSec = 7200;
  int _elapsedSec = 0;
  final Map<String, EvaluationResult> _graded = {};

  @override
  void initState() {
    super.initState();
    _durationMinutes = ref.read(settingsProvider).defaultExamMinutes;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<TaskItem> _buildVariant(List<TaskItem> all, _ExamPreset preset) {
    final rng = math.Random(DateTime.now().millisecondsSinceEpoch & 0xFFFF);
    List<TaskItem> pool;
    if (preset.id == 'spb_format') {
      final spbFirst = all
          .where((t) =>
              t.region.contains('СПб') ||
              t.topic == TopicId.arduinoMcu ||
              t.topic == TopicId.mechanics ||
              t.topic == TopicId.mobileRobotics ||
              t.topic == TopicId.electronics)
          .toList()
        ..shuffle(rng);
      pool = spbFirst;
    } else if (preset.id == 'msk_format') {
      final mskFirst = all
          .where((t) =>
              t.region.contains('Москва') ||
              t.difficulty != DifficultyLevel.basic)
          .toList()
        ..shuffle(rng);
      pool = mskFirst;
    } else {
      pool = all
          .where((t) => t.difficulty != DifficultyLevel.basic)
          .toList()
        ..shuffle(rng);
    }

    final chosen = <TaskItem>[];
    // Ensure breadth across topics before filling remaining slots
    for (final topic in TopicId.values) {
      if (chosen.length >= preset.taskCount) break;
      final hit = pool.where((t) => t.topic == topic && !chosen.contains(t));
      if (hit.isNotEmpty) chosen.add(hit.first);
    }
    for (final t in pool) {
      if (chosen.length >= preset.taskCount) break;
      if (!chosen.contains(t)) chosen.add(t);
    }
    if (chosen.length < preset.taskCount) {
      for (final t in all) {
        if (chosen.length >= preset.taskCount) break;
        if (!chosen.contains(t)) chosen.add(t);
      }
    }
    return chosen;
  }

  void _startExam(List<TaskItem> allTasks) {
    final tasks = _buildVariant(allTasks, _preset);
    if (tasks.isEmpty) return;
    _timer?.cancel();
    setState(() {
      _examTasks = tasks;
      _curIdx = 0;
      _answers.clear();
      _flagged.clear();
      _graded.clear();
      _remainingSec = _durationMinutes * 60;
      _elapsedSec = 0;
      _phase = _ExamPhase.running;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSec <= 1) {
        _finishExam();
      } else {
        setState(() {
          _remainingSec--;
          _elapsedSec++;
        });
      }
    });
  }

  Future<void> _finishExam() async {
    _timer?.cancel();
    var earned = 0;
    var maxPts = 0;
    var okCount = 0;
    final topicCounts = <TopicId, (int ok, int total)>{};

    for (final t in _examTasks) {
      final ans = _answers[t.id] ?? '';
      final eval = ans.trim().isEmpty
          ? const EvaluationResult(
              isCorrect: false,
              feedback: 'Ответ не дан',
              errorCategory: 'formula',
            )
          : AnswerEvaluator.evaluate(t, ans, selectedUnit: t.unit);
      _graded[t.id] = eval;
      maxPts += t.points;
      if (eval.isCorrect) {
        earned += t.points;
        okCount++;
      }
      final prev = topicCounts[t.topic] ?? (0, 0);
      topicCounts[t.topic] = (prev.$1 + (eval.isCorrect ? 1 : 0), prev.$2 + 1);

      await ref.read(progressProvider.notifier).recordAttempt(
            AttemptRecord(
              taskId: t.id,
              topic: t.topic,
              difficulty: t.difficulty,
              userAnswer: ans.isEmpty ? '(пусто)' : ans,
              isCorrect: eval.isCorrect,
              timeSpentSec: (_elapsedSec / math.max(1, _examTasks.length)).round(),
              errorCategory: eval.errorCategory,
              timestamp: DateTime.now(),
            ),
          );
    }

    final topicAcc = <TopicId, double>{};
    for (final e in topicCounts.entries) {
      topicAcc[e.key] = (e.value.$1 / e.value.$2) * 100.0;
    }

    await ref.read(progressProvider.notifier).saveMockExam(
          MockExamResult(
            title: _preset.title,
            variantKind: _preset.variantKind,
            earnedPoints: earned,
            maxPoints: maxPts,
            solvedCorrect: okCount,
            totalTasks: _examTasks.length,
            durationSec: _elapsedSec,
            topicAccuracy: topicAcc,
            completedAt: DateTime.now(),
          ),
        );

    if (mounted) {
      setState(() => _phase = _ExamPhase.finished);
    }
  }

  String _formatTimer(int totalSec) {
    final h = totalSec ~/ 3600;
    final m = (totalSec % 3600) ~/ 60;
    final s = totalSec % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final history = ref.watch(progressProvider).asData?.value.mockExams ?? [];
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки: $err')),
      data: (allTasks) {
        if (_phase == _ExamPhase.lobby) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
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
                              'Пробная олимпиада (режим теоретического тура)',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'По регламенту ЦПМК 2026/27 теоретический тур для 9–11 классов длится 120 минут. Во время тура решения и подсказки заблокированы, работает обратный отсчёт.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            RadioGroup<_ExamPreset>(
                              groupValue: _preset,
                              onChanged: (v) {
                                if (v != null) setState(() => _preset = v);
                              },
                              child: Column(
                                children: _presets
                                    .map(
                                      (p) => RadioListTile<_ExamPreset>(
                                        value: p,
                                        title: Text(
                                          p.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        subtitle: Text(
                                            '${p.variantKind} • ${p.taskCount} задач • ${p.subtitle}'),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Text('Длительность тура (мин): ',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w600)),
                                const SizedBox(width: 8),
                                ...[60, 90, 120, 150].map(
                                  (m) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text('$m мин'),
                                      selected: _durationMinutes == m,
                                      onSelected: (_) =>
                                          setState(() => _durationMinutes = m),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: () => _startExam(allTasks),
                              icon: const Icon(Icons.timer),
                              label: const Text('Начать пробную олимпиаду'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'История завершённых пробных туров',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...history.take(5).map(
                                    (h) => ListTile(
                                      leading: const Icon(
                                          Icons.emoji_events_outlined),
                                      title: Text(h.title),
                                      subtitle: Text(
                                          '${h.variantKind} • Верно: ${h.solvedCorrect}/${h.totalTasks} • Время: ${h.durationSec ~/ 60} мин'),
                                      trailing: Text(
                                        '${h.earnedPoints}/${h.maxPoints} б.',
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
                  ],
                ),
              ),
            ),
          );
        }

        if (_phase == _ExamPhase.running) {
          final task = _examTasks[_curIdx];
          final lowTime = _remainingSec <= 300;
          return Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  border:
                      Border(bottom: BorderSide(color: scheme.outlineVariant)),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          color: lowTime ? scheme.error : scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatTimer(_remainingSec),
                          style: textTheme.titleMedium?.copyWith(
                            fontFamily: 'DejaVuSansMono',
                            fontWeight: FontWeight.w700,
                            color: lowTime ? scheme.error : scheme.primary,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        IconButton.outlined(
                          tooltip: 'Отметить вопрос',
                          onPressed: () => setState(() {
                            if (_flagged.contains(task.id)) {
                              _flagged.remove(task.id);
                            } else {
                              _flagged.add(task.id);
                            }
                          }),
                          icon: Icon(
                            _flagged.contains(task.id)
                                ? Icons.flag
                                : Icons.flag_outlined,
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              builder: (_) => const SizedBox(
                                height: 500,
                                child: EngineeringToolsPanel(
                                  scratchpadKey: 'mock_exam_notes',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.calculate_outlined),
                          label: const Text('Калькулятор / черновик'),
                        ),
                        FilledButton(
                          onPressed: _finishExam,
                          child: const Text('Завершить тур'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Question Palette Strip
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _examTasks.asMap().entries.map((e) {
                      final i = e.key;
                      final t = e.value;
                      final answered = (_answers[t.id] ?? '').trim().isNotEmpty;
                      final flagged = _flagged.contains(t.id);
                      final active = i == _curIdx;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(
                            '${i + 1}${flagged ? " ⚑" : ""}',
                          ),
                          selected: active,
                          avatar: answered
                              ? const Icon(Icons.check_circle, size: 15)
                              : null,
                          onSelected: (_) => setState(() => _curIdx = i),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 880),
                      child: TaskPlayerWidget(
                        key: ValueKey('exam_task_${task.id}'),
                        task: task,
                        examMode: true,
                        initialAnswer: _answers[task.id],
                        onAnswerChanged: (val) =>
                            setState(() => _answers[task.id] = val),
                        onNextTask: _curIdx + 1 < _examTasks.length
                            ? () => setState(() => _curIdx++)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        // Finished Summary View
        var earned = 0;
        var maxPts = 0;
        var okCount = 0;
        for (final t in _examTasks) {
          maxPts += t.points;
          if (_graded[t.id]?.isCorrect == true) {
            earned += t.points;
            okCount++;
          }
        }
        final pct = maxPts == 0 ? 0.0 : (earned / maxPts) * 100.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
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
                            'Итоги пробного тура',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Chip(
                                backgroundColor: scheme.primaryContainer,
                                label: Text(
                                  'Баллы: $earned / $maxPts (${pct.toStringAsFixed(0)}%)',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              Chip(
                                label: Text(
                                    'Решено задач: $okCount из ${_examTasks.length}'),
                              ),
                              Chip(
                                label: Text(
                                    'Затрачено: ${_elapsedSec ~/ 60} мин ${_elapsedSec % 60} с'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            children: [
                              FilledButton.icon(
                                onPressed: () =>
                                    setState(() => _phase = _ExamPhase.lobby),
                                icon: const Icon(Icons.replay),
                                label: const Text('Выбрать другой вариант'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(activeNavIndexProvider.notifier)
                                    .setIndex(6),
                                icon: const Icon(Icons.build_circle_outlined),
                                label: const Text('Отработать ошибки'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._examTasks.asMap().entries.map((entry) {
                    final i = entry.key;
                    final t = entry.value;
                    final ev = _graded[t.id];
                    final ok = ev?.isCorrect == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ExpansionTile(
                        leading: Icon(
                          ok ? Icons.check_circle : Icons.cancel,
                          color: ok ? const Color(0xFF10B981) : scheme.error,
                        ),
                        title: Text(
                          '${i + 1}. ${t.topic.shortTitleRu} (${t.points} б.) — ${ok ? "Верно" : "Ошибка"}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Ваш ответ: ${_answers[t.id]?.isNotEmpty == true ? _answers[t.id] : "(пусто)"} | Эталон: ${t.answer}${t.unit != null ? " ${t.unit}" : ""}',
                        ),
                        childrenPadding:
                            const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        children: [
                          MathText(t.condition),
                          const Divider(),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Подробный разбор:',
                                style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(height: 4),
                          MathText(t.solution),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
