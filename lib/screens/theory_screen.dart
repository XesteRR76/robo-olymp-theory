import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/theory_module.dart';
import '../models/topic.dart';
import '../providers/app_providers.dart';
import '../widgets/math_text.dart';
import '../widgets/task_diagram_painter.dart';
import '../widgets/task_player_widget.dart';

class TheoryScreen extends ConsumerStatefulWidget {
  const TheoryScreen({super.key});

  @override
  ConsumerState<TheoryScreen> createState() => _TheoryScreenState();
}

class _TheoryScreenState extends ConsumerState<TheoryScreen> {
  String? _selectedModuleKey;
  String? _selectedLessonId;

  @override
  Widget build(BuildContext context) {
    final theoryAsync = ref.watch(theoryProvider);
    final tasksAsync = ref.watch(tasksProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return theoryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Ошибка загрузки теории: $err')),
      data: (modules) {
        final sorted = [...modules]
          ..sort((a, b) => a.priorityRank.compareTo(b.priorityRank));
        final allTasks = tasksAsync.asData?.value ?? <TaskItem>[];

        TheoryModule? activeModule;
        if (_selectedModuleKey != null) {
          activeModule = sorted.firstWhere(
            (m) => m.topicId.jsonKey == _selectedModuleKey,
            orElse: () => sorted.first,
          );
        }

        if (activeModule != null && _selectedLessonId != null) {
          final lesson = activeModule.lessons.firstWhere(
            (l) => l.id == _selectedLessonId,
            orElse: () => activeModule!.lessons.first,
          );
          final topicTasks = allTasks
              .where((t) => t.topic == activeModule!.topicId)
              .toList();
          return _LessonDetailView(
            module: activeModule,
            lesson: lesson,
            topicTasks: topicTasks,
            onBack: () => setState(() => _selectedLessonId = null),
            onOpenTask: (task) => _openTaskDialog(context, task),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(Icons.menu_book_outlined,
                              size: 28, color: scheme.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Теория с нуля до уровня ВсОШ',
                                  style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Модули отсортированы по эмпирической частоте в заданиях Санкт-Петербурга и Москвы (2021–2026).',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...sorted.map((mod) {
                    final initiallyExpanded =
                        _selectedModuleKey == mod.topicId.jsonKey ||
                            mod.priorityRank <= 2;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ExpansionTile(
                        initiallyExpanded: initiallyExpanded,
                        leading: CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          child: Icon(mod.topicId.icon,
                              color: scheme.onPrimaryContainer),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${mod.priorityRank}. ${mod.title}',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${mod.olympiadSharePct}%',
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          mod.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        children: [
                          const Divider(height: 1),
                          ...mod.lessons.map(
                            (lesson) => ListTile(
                              leading: const Icon(Icons.article_outlined),
                              title: Text(
                                lesson.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Формул: ${lesson.formulas.length} • Примеров: ${lesson.workedExamples.length} • Тест: ${lesson.quiz.length} вопр.',
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => setState(() {
                                _selectedModuleKey = mod.topicId.jsonKey;
                                _selectedLessonId = lesson.id;
                              }),
                            ),
                          ),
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

  void _openTaskDialog(BuildContext context, TaskItem task) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820, maxHeight: 740),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Практическая задача • ${task.difficulty.titleRu}',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: TaskPlayerWidget(task: task),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LessonDetailView extends StatefulWidget {
  final TheoryModule module;
  final TheoryLesson lesson;
  final List<TaskItem> topicTasks;
  final VoidCallback onBack;
  final ValueChanged<TaskItem> onOpenTask;

  const _LessonDetailView({
    required this.module,
    required this.lesson,
    required this.topicTasks,
    required this.onBack,
    required this.onOpenTask,
  });

  @override
  State<_LessonDetailView> createState() => _LessonDetailViewState();
}

class _LessonDetailViewState extends State<_LessonDetailView> {
  final Map<int, int> _quizSelections = {};
  bool _quizChecked = false;

  @override
  void didUpdateWidget(covariant _LessonDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson.id != widget.lesson.id) {
      _quizSelections.clear();
      _quizChecked = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final lesson = widget.lesson;

    final basicSample = widget.topicTasks
        .where((t) => t.difficulty == DifficultyLevel.basic)
        .take(2)
        .toList();
    final olympSample = widget.topicTasks
        .where((t) =>
            t.difficulty == DifficultyLevel.district ||
            t.difficulty == DifficultyLevel.hard)
        .take(2)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Ко всем модулям'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.module.title,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Простое объяснение с нуля',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MathText(lesson.simpleExplanation),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (lesson.diagramType.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Иллюстрация и схема',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TaskDiagramBox(
                          spec: {'kind': lesson.diagramType},
                          height: 230,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (lesson.formulas.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Необходимые формулы',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...lesson.formulas.map(
                          (f) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: LatexFormulaBox(
                              latex: f.latex,
                              caption: f.note,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (lesson.symbols.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Расшифровка обозначений (СИ)',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('Обозначение')),
                              DataColumn(label: Text('Величина')),
                              DataColumn(label: Text('Единица СИ / практ.')),
                            ],
                            rows: lesson.symbols
                                .map(
                                  (s) => DataRow(
                                    cells: [
                                      DataCell(
                                        Text(
                                          s.symbol,
                                          style: const TextStyle(
                                            fontFamily: 'DejaVuSansMono',
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      DataCell(Text(s.name)),
                                      DataCell(Text(s.unit)),
                                    ],
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (lesson.workedExamples.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Решённые примеры с пошаговыми преобразованиями',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...lesson.workedExamples.map(
                          (ex) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ex.title,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                MathText(ex.problem),
                                const Divider(),
                                ...ex.steps.asMap().entries.map(
                                      (e) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 4),
                                        child: MathText(
                                            '${e.key + 1}. ${e.value}'),
                                      ),
                                    ),
                                const SizedBox(height: 6),
                                MathText('**Ответ:** ${ex.answer}'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (lesson.commonMistakes.isNotEmpty)
                Card(
                  color: scheme.errorContainer.withValues(alpha: 0.35),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.warning_amber_outlined,
                                color: scheme.error),
                            const SizedBox(width: 8),
                            Text(
                              'Типичные ошибки участников',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...lesson.commonMistakes.map(
                          (m) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: MathText('• $m'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (basicSample.isNotEmpty || olympSample.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Закрепление на задачах из банка',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (basicSample.isNotEmpty) ...[
                          const Text('Базовый уровень:',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          ...basicSample.map(
                            (t) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.play_circle_outline),
                              title: Text(t.condition,
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: const Text('Решить'),
                              onTap: () => widget.onOpenTask(t),
                            ),
                          ),
                        ],
                        if (olympSample.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text('Олимпиадный уровень (РЭ / МЭ):',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          ...olympSample.map(
                            (t) => ListTile(
                              dense: true,
                              leading: Icon(Icons.emoji_events_outlined,
                                  color: scheme.primary),
                              title: Text(t.condition,
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                              trailing: const Text('Решить'),
                              onTap: () => widget.onOpenTask(t),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (lesson.quiz.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Короткий проверочный тест',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...lesson.quiz.asMap().entries.map((entry) {
                          final qIdx = entry.key;
                          final q = entry.value;
                          final chosen = _quizSelections[qIdx];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: _quizChecked
                                    ? (chosen == q.correct
                                        ? const Color(0xFF10B981)
                                        : scheme.error)
                                    : scheme.outlineVariant,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MathText('**${qIdx + 1}.** ${q.q}'),
                                RadioGroup<int>(
                                  groupValue: chosen,
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setState(() => _quizSelections[qIdx] = v);
                                  },
                                  child: Column(
                                    children: q.options.asMap().entries.map((o) {
                                      return RadioListTile<int>(
                                        dense: true,
                                        value: o.key,
                                        title: MathText(o.value),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                if (_quizChecked)
                                  Text(
                                    chosen == q.correct
                                        ? 'Верно!'
                                        : 'Правильный ответ: ${q.options[q.correct]}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: chosen == q.correct
                                          ? const Color(0xFF10B981)
                                          : scheme.error,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                        FilledButton.icon(
                          onPressed: () => setState(() => _quizChecked = true),
                          icon: const Icon(Icons.check),
                          label: const Text('Проверить мини-тест'),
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
  }
}
