import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/topic.dart';
import '../models/user_progress.dart';
import '../providers/app_providers.dart';
import '../services/answer_evaluator.dart';
import '../widgets/cpp_code_editor.dart';
import '../widgets/math_text.dart';
import '../widgets/task_diagram_painter.dart';

enum _DiagPhase { intro, active, summary }

class _DiagEntry {
  final TaskItem task;
  final String userAnswer;
  final bool isCorrect;
  final String errorCategory;

  const _DiagEntry({
    required this.task,
    required this.userAnswer,
    required this.isCorrect,
    required this.errorCategory,
  });
}

class DiagnosticScreen extends ConsumerStatefulWidget {
  const DiagnosticScreen({super.key});

  @override
  ConsumerState<DiagnosticScreen> createState() => _DiagnosticScreenState();
}

class _DiagnosticScreenState extends ConsumerState<DiagnosticScreen> {
  _DiagPhase _phase = _DiagPhase.intro;
  List<TaskItem> _diagTasks = [];
  int _idx = 0;

  final _textCtrl = TextEditingController();
  String? _selectedSingle;
  Set<String> _selectedMulti = {};
  List<String> _ordering = [];
  String? _selectedUnit;
  DateTime _itemStart = DateTime.now();

  final List<_DiagEntry> _results = [];

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  List<TaskItem> _selectDiagnosticSet(List<TaskItem> all) {
    final picked = <TaskItem>[];
    for (final topic in TopicId.values) {
      final pool = all.where((t) => t.topic == topic).toList();
      final basic = pool.where((t) => t.difficulty == DifficultyLevel.basic).take(1);
      final district =
          pool.where((t) => t.difficulty == DifficultyLevel.district).take(1);
      final hard = pool.where((t) => t.difficulty == DifficultyLevel.hard).take(1);
      final topicPicked = <TaskItem>[...basic, ...district, ...hard];
      if (topicPicked.length < 3) {
        for (final t in pool) {
          if (!topicPicked.contains(t) && topicPicked.length < 3) {
            topicPicked.add(t);
          }
        }
      }
      picked.addAll(topicPicked);
    }
    return picked;
  }

  void _startDiagnostic(List<TaskItem> allTasks) {
    final set = _selectDiagnosticSet(allTasks);
    if (set.isEmpty) return;
    setState(() {
      _diagTasks = set;
      _idx = 0;
      _results.clear();
      _phase = _DiagPhase.active;
      _prepareCurrentTask();
    });
  }

  void _prepareCurrentTask() {
    final t = _diagTasks[_idx];
    _textCtrl.clear();
    _selectedSingle = null;
    _selectedMulti = {};
    _ordering = List<String>.from(t.orderingItems);
    if (_ordering.length > 1) {
      _ordering = [_ordering.last, ..._ordering.sublist(0, _ordering.length - 1)];
    }
    _selectedUnit = t.unit ?? (t.allowedUnits.isNotEmpty ? t.allowedUnits.first : null);
    _itemStart = DateTime.now();
  }

  String _collectAnswer(TaskItem t) {
    if (t.choices.isNotEmpty && t.type == TaskType.multiChoice) {
      final list = _selectedMulti.toList()..sort();
      return list.join(',');
    }
    if (t.choices.isNotEmpty) {
      return _selectedSingle ?? '';
    }
    if (t.type == TaskType.ordering) {
      return _ordering.join('|');
    }
    return _textCtrl.text.trim();
  }

  Future<void> _submitCurrent({bool skip = false}) async {
    final t = _diagTasks[_idx];
    final ans = skip ? '' : _collectAnswer(t);
    final eval = skip
        ? const EvaluationResult(
            isCorrect: false,
            feedback: 'Пропущено',
            errorCategory: 'formula',
          )
        : AnswerEvaluator.evaluate(t, ans, selectedUnit: _selectedUnit);

    final elapsed = DateTime.now().difference(_itemStart).inSeconds.clamp(1, 3600);
    await ref.read(progressProvider.notifier).recordAttempt(
          AttemptRecord(
            taskId: t.id,
            topic: t.topic,
            difficulty: t.difficulty,
            userAnswer: ans.isEmpty ? '(пропуск)' : ans,
            isCorrect: eval.isCorrect,
            timeSpentSec: elapsed,
            errorCategory: eval.errorCategory,
            timestamp: DateTime.now(),
          ),
        );

    _results.add(
      _DiagEntry(
        task: t,
        userAnswer: ans.isEmpty ? '(пропуск)' : ans,
        isCorrect: eval.isCorrect,
        errorCategory: eval.errorCategory,
      ),
    );

    if (_idx + 1 < _diagTasks.length) {
      setState(() {
        _idx++;
        _prepareCurrentTask();
      });
    } else {
      await ref.read(settingsProvider.notifier).markDiagnosticCompleted();
      if (mounted) {
        setState(() => _phase = _DiagPhase.summary);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return tasksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки базы: $err')),
      data: (allTasks) {
        if (_phase == _DiagPhase.intro) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.fact_check_outlined,
                                size: 32, color: scheme.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Входная и контрольная диагностика знаний',
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Диагностика включает 24 разноуровневые задачи (по 3 на каждую из 8 тем ВсОШ по робототехнике: от закона Ома и редукторов до Arduino C++, энкодеров, одометрии и ПИД-управления).',
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Что вы получите после прохождения:',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              SizedBox(height: 6),
                              Text('• Точный процент освоения по каждому из 8 разделов'),
                              Text('• Классификацию ошибок: формулы, вычисления/единицы, C++/алгоритмы'),
                              Text('• Список тем для срочной доработки + готовый план на 24 ч и 2 дня'),
                              Text('• Автоматическое добавление ошибок в интервальное повторение SM-2'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: scheme.outlineVariant,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Обратите внимание: оценка готовности рассчитывается локально для построения вашего маршрута и не является официальным прогнозом проходного балла ВсОШ.',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => _startDiagnostic(allTasks),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Начать диагностику (24 задачи)'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        if (_phase == _DiagPhase.active) {
          final task = _diagTasks[_idx];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 880),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Задача ${_idx + 1} из ${_diagTasks.length}',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Chip(
                              avatar: Icon(task.topic.icon, size: 16),
                              label: Text(task.topic.shortTitleRu),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: (_idx + 1) / _diagTasks.length,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 14),
                        MathText(task.condition),
                        if (task.diagramSpec != null) ...[
                          const SizedBox(height: 12),
                          TaskDiagramBox(spec: task.diagramSpec!),
                        ],
                        if (task.codeSnippet != null) ...[
                          const SizedBox(height: 12),
                          CppCodeView(code: task.codeSnippet!),
                        ],
                        const SizedBox(height: 14),
                        _buildAnswerArea(task),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () => _submitCurrent(skip: true),
                              child: const Text('Не знаю / Пропустить'),
                            ),
                            FilledButton.icon(
                              onPressed: () => _submitCurrent(skip: false),
                              icon: Icon(_idx + 1 == _diagTasks.length
                                  ? Icons.done_all
                                  : Icons.arrow_forward),
                              label: Text(_idx + 1 == _diagTasks.length
                                  ? 'Завершить и получить план'
                                  : 'Ответить и далее'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Summary View
        final okCount = _results.where((r) => r.isCorrect).length;
        final totalCount = _results.length;
        final pct = totalCount == 0 ? 0.0 : (okCount / totalCount) * 100.0;

        final topicScores = <TopicId, (int ok, int total)>{};
        for (final t in TopicId.values) {
          final rows = _results.where((r) => r.task.topic == t).toList();
          if (rows.isNotEmpty) {
            topicScores[t] = (rows.where((r) => r.isCorrect).length, rows.length);
          }
        }
        final sortedTopics = topicScores.entries.toList()
          ..sort((a, b) {
            final pa = a.value.$1 / a.value.$2;
            final pb = b.value.$1 / b.value.$2;
            return pa.compareTo(pb);
          });

        final errFormula = _results
            .where((r) => !r.isCorrect && r.errorCategory == 'formula')
            .length;
        final errCalc = _results
            .where((r) => !r.isCorrect && r.errorCategory == 'calculation')
            .length;
        final errProg = _results
            .where((r) => !r.isCorrect && r.errorCategory == 'programming')
            .length;

        final urgentTopics = sortedTopics
            .where((e) => (e.value.$1 / e.value.$2) < 0.67)
            .map((e) => e.key)
            .toList();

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
                            'Результаты диагностики',
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              Chip(
                                label: Text(
                                  'Верно: $okCount из $totalCount (${pct.toStringAsFixed(0)}%)',
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                backgroundColor: scheme.primaryContainer,
                              ),
                              Chip(
                                label: Text(
                                  pct >= 80
                                      ? 'Сильная база'
                                      : (pct >= 50
                                          ? 'Рабочий уровень (есть пробелы)'
                                          : 'Рекомендуется системный разбор тем'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Важно: данная диагностика измеряет покрытие 8 тем на выборке из 24 задач и не предсказывает официальный проходной балл этапа ВсОШ.',
                            style: textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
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
                            'Карта тем (от слабых к сильным)',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ...sortedTopics.map((entry) {
                            final acc = entry.value.$1 / entry.value.$2;
                            final barColor = acc < 0.5
                                ? scheme.error
                                : (acc < 0.8
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFF10B981));
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(entry.key.icon, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${entry.key.titleRu} (частота ВсОШ: ${entry.key.olympiadFrequencyPct}%)',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                      Text(
                                        '${entry.value.$1}/${entry.value.$2} (${(acc * 100).round()}%)',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: barColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  LinearProgressIndicator(
                                    value: acc,
                                    color: barColor,
                                    minHeight: 7,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const Divider(height: 24),
                          Text(
                            'Структура допущенных ошибок: формулы и теория — $errFormula, вычисления и единицы — $errCalc, программирование/C++ — $errProg.',
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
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
                            'Персональный план подготовки',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (urgentTopics.isEmpty)
                            const Text(
                              'Все 8 тем диагностированы уверенно! Рекомендуем сразу перейти к решению сложных задач РЭ/ЗЭ и 120-минутным пробным олимпиадам.',
                            )
                          else
                            Text(
                              'Срочные темы в первую очередь: ${urgentTopics.map((e) => e.titleRu).join(", ")}.\n\n'
                              '• Шаг 1: Откройте «Изучение теории» по темам выше и разберите решённые примеры.\n'
                              '• Шаг 2: Закрепите физику в разделе «Симуляторы» (особенно цепи, делитель АЦП и дифференциальный робот).\n'
                              '• Шаг 3: Все промахи уже добавлены в «Работу над ошибками» по интервалам SM-2.\n'
                              '• Ускоренный трек (24 часа / 2 дня): 60% времени уделите Arduino C++, механике и мобильной робототехнике, затем напишите 1 полный пробник формата СПб (120 мин).',
                            ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => ref
                                    .read(activeNavIndexProvider.notifier)
                                    .setIndex(6),
                                icon: const Icon(Icons.build_circle_outlined),
                                label: const Text('Разобрать ошибки сейчас'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(activeNavIndexProvider.notifier)
                                    .setIndex(2),
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('Перейти к теории'),
                              ),
                              TextButton.icon(
                                onPressed: () => _startDiagnostic(allTasks),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Пройти заново'),
                              ),
                            ],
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

  Widget _buildAnswerArea(TaskItem task) {
    if (task.type == TaskType.multiChoice && task.choices.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Выберите все верные варианты:',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ...task.choices.map(
            (c) => CheckboxListTile(
              value: _selectedMulti.contains(c),
              title: MathText(c),
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (v) => setState(() {
                if (v == true) {
                  _selectedMulti.add(c);
                } else {
                  _selectedMulti.remove(c);
                }
              }),
            ),
          ),
        ],
      );
    }

    if (task.choices.isNotEmpty) {
      return RadioGroup<String>(
        groupValue: _selectedSingle,
        onChanged: (v) => setState(() => _selectedSingle = v),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: task.choices
              .map(
                (c) => RadioListTile<String>(
                  value: c,
                  title: MathText(c),
                ),
              )
              .toList(),
        ),
      );
    }

    if (task.type == TaskType.ordering && _ordering.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Расставьте шаги в правильном порядке:',
              style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (var i = 0; i < _ordering.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(radius: 13, child: Text('${i + 1}')),
                title: Text(_ordering[i]),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_upward, size: 18),
                      onPressed: i == 0
                          ? null
                          : () => setState(() {
                                final item = _ordering.removeAt(i);
                                _ordering.insert(i - 1, item);
                              }),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_downward, size: 18),
                      onPressed: i == _ordering.length - 1
                          ? null
                          : () => setState(() {
                                final item = _ordering.removeAt(i);
                                _ordering.insert(i + 1, item);
                              }),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _textCtrl,
            decoration: const InputDecoration(
              labelText: 'Ваш ответ (число или выражение)',
              hintText: 'Например: 12.5',
            ),
          ),
        ),
        if (task.allowedUnits.isNotEmpty) ...[
          const SizedBox(width: 10),
          SizedBox(
            width: 125,
            child: DropdownButtonFormField<String>(
              initialValue: _selectedUnit,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Единица'),
              items: task.allowedUnits
                  .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedUnit = v),
            ),
          ),
        ],
      ],
    );
  }
}
