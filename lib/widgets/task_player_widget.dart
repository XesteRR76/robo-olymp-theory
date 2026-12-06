import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_item.dart';
import '../models/user_progress.dart';
import '../providers/app_providers.dart';
import '../services/answer_evaluator.dart';
import '../services/cpp_runner_service.dart';
import 'cpp_code_editor.dart';
import 'math_text.dart';
import 'task_diagram_painter.dart';

class TaskPlayerWidget extends ConsumerStatefulWidget {
  final TaskItem task;
  final bool examMode;
  final String? initialAnswer;
  final ValueChanged<String>? onAnswerChanged;
  final VoidCallback? onNextTask;

  const TaskPlayerWidget({
    super.key,
    required this.task,
    this.examMode = false,
    this.initialAnswer,
    this.onAnswerChanged,
    this.onNextTask,
  });

  @override
  ConsumerState<TaskPlayerWidget> createState() => _TaskPlayerWidgetState();
}

class _TaskPlayerWidgetState extends ConsumerState<TaskPlayerWidget> {
  final _textCtrl = TextEditingController();
  late List<String> _orderedItems;
  String? _selectedSingle;
  Set<String> _selectedMulti = {};
  String? _selectedUnit;
  int _hintsShown = 0;
  EvaluationResult? _evalResult;
  bool _showSolution = false;
  DateTime _openedAt = DateTime.now();

  ArduinoCppHighlightController? _cppCtrl;
  CppRunResult? _cppResult;
  bool _cppRunning = false;

  @override
  void initState() {
    super.initState();
    _initForTask();
  }

  @override
  void didUpdateWidget(covariant TaskPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.id != widget.task.id) {
      _initForTask();
    }
  }

  void _initForTask() {
    final t = widget.task;
    _openedAt = DateTime.now();
    _hintsShown = 0;
    _evalResult = null;
    _showSolution = false;
    _cppResult = null;
    _cppRunning = false;

    _selectedUnit = t.unit ?? (t.allowedUnits.isNotEmpty ? t.allowedUnits.first : null);
    _orderedItems = List<String>.from(t.orderingItems);
    if (_orderedItems.length > 1 && widget.initialAnswer == null) {
      // Deterministic non-solved initial order for ordering tasks
      _orderedItems = [_orderedItems.last, ..._orderedItems.sublist(0, _orderedItems.length - 1)];
    }

    _textCtrl.clear();
    _selectedSingle = null;
    _selectedMulti = {};

    if (widget.initialAnswer != null && widget.initialAnswer!.isNotEmpty) {
      if (t.choices.isNotEmpty && t.type == TaskType.multiChoice) {
        _selectedMulti = widget.initialAnswer!.split(',').toSet();
      } else if (t.choices.isNotEmpty) {
        _selectedSingle = widget.initialAnswer;
      } else if (t.type == TaskType.ordering) {
        _orderedItems = widget.initialAnswer!.split('|');
      } else {
        _textCtrl.text = widget.initialAnswer!;
      }
    }

    _cppCtrl?.dispose();
    _cppCtrl = t.codeSnippet != null
        ? ArduinoCppHighlightController(text: t.codeSnippet!)
        : null;
  }

  String _currentUserAnswer() {
    final t = widget.task;
    if (t.type == TaskType.multiChoice) {
      final list = _selectedMulti.toList()..sort();
      return list.join(',');
    }
    if (t.choices.isNotEmpty) {
      return _selectedSingle ?? '';
    }
    if (t.type == TaskType.ordering) {
      return _orderedItems.join('|');
    }
    return _textCtrl.text.trim();
  }

  void _notifyExamChanged() {
    widget.onAnswerChanged?.call(_currentUserAnswer());
  }

  Future<void> _submitAnswer() async {
    final ans = _currentUserAnswer();
    final res = AnswerEvaluator.evaluate(
      widget.task,
      ans,
      selectedUnit: _selectedUnit,
    );
    final elapsed = DateTime.now().difference(_openedAt).inSeconds.clamp(1, 3600);
    setState(() {
      _evalResult = res;
      if (res.isCorrect) _showSolution = true;
    });
    await ref.read(progressProvider.notifier).recordAttempt(
      AttemptRecord(
        taskId: widget.task.id,
        topic: widget.task.topic,
        difficulty: widget.task.difficulty,
        userAnswer: ans,
        isCorrect: res.isCorrect,
        timeSpentSec: elapsed,
        errorCategory: res.errorCategory,
        timestamp: DateTime.now(),
      ),
    );
  }

  Future<void> _runCpp() async {
    if (_cppCtrl == null) return;
    setState(() => _cppRunning = true);
    final res = await CppRunnerService.compileAndRun(_cppCtrl!.text);
    if (mounted) {
      setState(() {
        _cppRunning = false;
        _cppResult = res;
      });
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _cppCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    final scheme = Theme.of(context).colorScheme;
    final bookmarks = ref.watch(progressProvider).value?.bookmarks ?? const {};
    final isBookmarked = bookmarks.contains(t.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Metadata header
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              avatar: Icon(t.topic.icon, size: 16),
              label: Text(t.topic.shortTitleRu, style: const TextStyle(fontSize: 12)),
              visualDensity: VisualDensity.compact,
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: t.difficulty.badgeColor(scheme).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                t.difficulty.titleRu,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: t.difficulty.badgeColor(scheme),
                ),
              ),
            ),
            Chip(
              label: Text('${t.points} б.', style: const TextStyle(fontSize: 12)),
              visualDensity: VisualDensity.compact,
            ),
            Chip(
              label: Text('${t.region} • ${t.year}', style: const TextStyle(fontSize: 11.5)),
              visualDensity: VisualDensity.compact,
            ),
            if (!widget.examMode)
              IconButton(
                tooltip: isBookmarked ? 'Убрать из закладок' : 'В закладки',
                onPressed: () => ref.read(progressProvider.notifier).toggleBookmark(t.id),
                icon: Icon(
                  isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: isBookmarked ? scheme.primary : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Condition
        MathText(t.condition, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 12),

        // Optional diagram
        if (t.diagramSpec != null) ...[
          TaskDiagramBox(spec: t.diagramSpec!),
          const SizedBox(height: 12),
        ],

        // Optional C++ Code Editor + Real Compiler Runner
        if (_cppCtrl != null) ...[
          CppCodeView(
            code: _cppCtrl!.text,
            editable: !widget.examMode,
            controller: !widget.examMode ? _cppCtrl : null,
          ),
          if (!widget.examMode) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _cppRunning ? null : _runCpp,
                  icon: _cppRunning
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.play_arrow_outlined),
                  label: const Text('Скомпилировать и выполнить C++'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() {
                    _cppCtrl!.text = t.codeSnippet!;
                    _cppResult = null;
                  }),
                  child: const Text('Сбросить код'),
                ),
              ],
            ),
            if (_cppResult != null) _buildCppOutputCard(scheme, _cppResult!),
          ],
          const SizedBox(height: 12),
        ],

        // Answer Input Area
        _buildAnswerWidget(scheme),

        const SizedBox(height: 14),

        // Controls (Exam vs Training mode)
        if (!widget.examMode) ...[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _submitAnswer,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Проверить ответ'),
              ),
              if (t.hints.isNotEmpty && _hintsShown < t.hints.length)
                OutlinedButton.icon(
                  onPressed: () => setState(() => _hintsShown++),
                  icon: const Icon(Icons.lightbulb_outline),
                  label: Text('Подсказка (${_hintsShown + 1}/${t.hints.length})'),
                ),
              TextButton.icon(
                onPressed: () => setState(() => _showSolution = !_showSolution),
                icon: Icon(_showSolution ? Icons.visibility_off : Icons.visibility),
                label: Text(_showSolution ? 'Скрыть решение' : 'Показать решение'),
              ),
              if (widget.onNextTask != null)
                FilledButton.tonalIcon(
                  onPressed: widget.onNextTask,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Следующая'),
                ),
            ],
          ),
        ],

        // Hints
        if (!widget.examMode && _hintsShown > 0) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < _hintsShown; i++)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb, size: 18, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(child: MathText(t.hints[i])),
                ],
              ),
            ),
        ],

        // Evaluation Banner
        if (!widget.examMode && _evalResult != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: (_evalResult!.isCorrect
                      ? const Color(0xFF10B981)
                      : scheme.error)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _evalResult!.isCorrect
                    ? const Color(0xFF10B981)
                    : scheme.error,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _evalResult!.isCorrect ? Icons.check_circle : Icons.error_outline,
                  color: _evalResult!.isCorrect ? const Color(0xFF10B981) : scheme.error,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _evalResult!.feedback,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Full Solution (locked during examMode!)
        if (!widget.examMode && _showSolution) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.menu_book_outlined, size: 18, color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Подробный разбор • Ответ: ${t.answer}${t.unit != null ? ' ${t.unit}' : ''}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MathText(t.solution),
                const SizedBox(height: 6),
                Text(
                  'Источник: ${t.source}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAnswerWidget(ColorScheme scheme) {
    final t = widget.task;

    if (t.type == TaskType.multiChoice) {
      return Column(
        children: [
          for (var i = 0; i < t.choices.length; i++)
            CheckboxListTile(
              value: _selectedMulti.contains(i.toString()),
              onChanged: (v) {
                setState(() {
                  if (v == true) {
                    _selectedMulti.add(i.toString());
                  } else {
                    _selectedMulti.remove(i.toString());
                  }
                });
                _notifyExamChanged();
              },
              title: MathText(t.choices[i]),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              controlAffinity: ListTileControlAffinity.leading,
            ),
        ],
      );
    }

    if (t.choices.isNotEmpty) {
      return RadioGroup<String>(
        groupValue: _selectedSingle,
        onChanged: (v) {
          setState(() => _selectedSingle = v);
          _notifyExamChanged();
        },
        child: Column(
          children: [
            for (var i = 0; i < t.choices.length; i++)
              RadioListTile<String>(
                value: i.toString(),
                title: MathText(t.choices[i]),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
          ],
        ),
      );
    }

    if (t.type == TaskType.ordering) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Расставьте элементы в правильном порядке (перемещайте стрелками):',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < _orderedItems.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(radius: 13, child: Text('${i + 1}')),
                title: Text(_orderedItems[i]),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_upward, size: 18),
                      onPressed: i == 0
                          ? null
                          : () {
                              setState(() {
                                final item = _orderedItems.removeAt(i);
                                _orderedItems.insert(i - 1, item);
                              });
                              _notifyExamChanged();
                            },
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_downward, size: 18),
                      onPressed: i == _orderedItems.length - 1
                          ? null
                          : () {
                              setState(() {
                                final item = _orderedItems.removeAt(i);
                                _orderedItems.insert(i + 1, item);
                              });
                              _notifyExamChanged();
                            },
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }

    if (t.type == TaskType.numberWithUnit) {
      final units = t.allowedUnits.isNotEmpty
          ? t.allowedUnits
          : (t.unit != null ? [t.unit!] : <String>[]);
      return Row(
        children: [
          Expanded(
            flex: 3,
            child: TextField(
              controller: _textCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
              onChanged: (_) => _notifyExamChanged(),
              decoration: const InputDecoration(
                labelText: 'Числовой ответ',
                hintText: 'Например: 12.5',
              ),
            ),
          ),
          if (units.isNotEmpty) ...[
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                initialValue: _selectedUnit,
                isExpanded: true,
                items: units
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) {
                  setState(() => _selectedUnit = v);
                  _notifyExamChanged();
                },
                decoration: const InputDecoration(labelText: 'Ед. изм.'),
              ),
            ),
          ],
        ],
      );
    }

    return TextField(
      controller: _textCtrl,
      onChanged: (_) => _notifyExamChanged(),
      decoration: InputDecoration(
        labelText: t.type == TaskType.formulaInput ? 'Формула (например: U*R2/(R1+R2))' : 'Ваш ответ',
        hintText: t.type == TaskType.formulaInput
            ? 'Используйте *, /, +, -, скобки'
            : 'Введите число или ответ',
      ),
      style: t.type == TaskType.formulaInput
          ? const TextStyle(fontFamily: 'DejaVuSansMono')
          : null,
    );
  }

  Widget _buildCppOutputCard(ColorScheme scheme, CppRunResult res) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: res.executed ? const Color(0xFF10B981) : scheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (res.platformNote != null)
            Text(
              res.platformNote!,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          if (res.compiled && res.executed) ...[
            const Text('Вывод Serial (g++):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5)),
            const SizedBox(height: 4),
            SelectableText(
              res.stdoutText.isEmpty ? '(пустой вывод)' : res.stdoutText,
              style: const TextStyle(fontFamily: 'DejaVuSansMono', fontSize: 13),
            ),
          ],
          if (res.stderrText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              res.stderrText,
              style: TextStyle(fontFamily: 'DejaVuSansMono', fontSize: 12, color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
