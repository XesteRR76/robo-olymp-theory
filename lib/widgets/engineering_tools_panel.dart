import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../services/answer_evaluator.dart';

/// Built-in offline scientific calculator + freehand & text scratchpad.
class EngineeringToolsPanel extends ConsumerStatefulWidget {
  final String scratchpadKey;

  const EngineeringToolsPanel({
    super.key,
    this.scratchpadKey = 'global_draft',
  });

  @override
  ConsumerState<EngineeringToolsPanel> createState() =>
      _EngineeringToolsPanelState();
}

class _EngineeringToolsPanelState extends ConsumerState<EngineeringToolsPanel>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _calcCtrl = TextEditingController();
  String _calcOutput = '0';
  String _calcError = '';
  bool _degMode = true;

  final _noteCtrl = TextEditingController();
  final List<List<Offset>> _strokes = [];
  List<Offset>? _currentStroke;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _loadNote();
  }

  Future<void> _loadNote() async {
    final txt = await ref
        .read(databaseServiceProvider)
        .loadNote(widget.scratchpadKey);
    if (mounted) {
      setState(() => _noteCtrl.text = txt);
    }
  }

  Future<void> _saveNote() async {
    await ref
        .read(databaseServiceProvider)
        .saveNote(widget.scratchpadKey, _noteCtrl.text);
  }

  void _evaluateCalc() {
    final raw = _calcCtrl.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _calcOutput = '0';
        _calcError = '';
      });
      return;
    }
    try {
      final prepared = _degMode
          ? raw
              .replaceAll('sin(', 'sin((pi/180)*')
              .replaceAll('cos(', 'cos((pi/180)*')
              .replaceAll('tan(', 'tan((pi/180)*')
          : raw;
      // Fix closing parens count if degree wrap added '('
      var fixed = prepared;
      final opens = '('.allMatches(fixed).length;
      final closes = ')'.allMatches(fixed).length;
      if (opens > closes) fixed += ')' * (opens - closes);

      final res = FormulaEvaluator(fixed, {
        'pi': math.pi,
        'e': math.e,
        'g': 9.81,
        'c': 340.0,
      }).evaluate();

      setState(() {
        _calcOutput = (res - res.roundToDouble()).abs() < 1e-9
            ? res.round().toString()
            : res.toStringAsFixed(6).replaceAll(RegExp(r'\.?0+$'), '');
        _calcError = '';
      });
    } catch (e) {
      setState(() => _calcError = 'Ошибка выражения');
    }
  }

  void _appendToken(String tok) {
    _calcCtrl.text = _calcCtrl.text + tok;
    _evaluateCalc();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _calcCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          TabBar(
            controller: _tabs,
            tabs: const [
              Tab(icon: Icon(Icons.calculate_outlined, size: 18), text: 'Калькулятор'),
              Tab(icon: Icon(Icons.edit_note_outlined, size: 18), text: 'Черновик'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _buildCalculatorTab(scheme),
                _buildScratchpadTab(scheme),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorTab(ColorScheme scheme) {
    final buttons = [
      ['7', '8', '9', '/', 'sqrt('],
      ['4', '5', '6', '*', '^'],
      ['1', '2', '3', '-', '('],
      ['0', '.', 'pi', '+', ')'],
      ['sin(', 'cos(', 'tan(', 'C', '='],
    ];
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Углы:', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Градусы'),
                selected: _degMode,
                onSelected: (_) {
                  setState(() => _degMode = true);
                  _evaluateCalc();
                },
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: const Text('Радианы'),
                selected: !_degMode,
                onSelected: (_) {
                  setState(() => _degMode = false);
                  _evaluateCalc();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _calcCtrl,
            onChanged: (_) => _evaluateCalc(),
            onSubmitted: (_) => _evaluateCalc(),
            decoration: const InputDecoration(
              hintText: 'Например: 3.14 * 12^2 * 20',
              isDense: true,
            ),
            style: const TextStyle(fontFamily: 'DejaVuSansMono', fontSize: 15),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                SelectableText(
                  '= $_calcOutput',
                  style: TextStyle(
                    fontFamily: 'DejaVuSansMono',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                if (_calcError.isNotEmpty)
                  Text(_calcError, style: TextStyle(color: scheme.error, fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Константы: pi=3.14159, g=9.81, c=340',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Column(
              children: buttons.map((row) {
                return Expanded(
                  child: Row(
                    children: row.map((label) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: FilledButton.tonal(
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              if (label == 'C') {
                                _calcCtrl.clear();
                                _evaluateCalc();
                              } else if (label == '=') {
                                _evaluateCalc();
                              } else {
                                _appendToken(label);
                              }
                            },
                            child: Text(label, style: const TextStyle(fontSize: 13)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScratchpadTab(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _noteCtrl,
            maxLines: 4,
            onChanged: (_) => _saveNote(),
            decoration: const InputDecoration(
              hintText: 'Текстовые заметки, промежуточные формулы и значения...',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('Поле для схем и рисунков', style: Theme.of(context).textTheme.labelMedium),
              const Spacer(),
              IconButton(
                tooltip: 'Отменить штрих',
                onPressed: _strokes.isEmpty
                    ? null
                    : () => setState(() => _strokes.removeLast()),
                icon: const Icon(Icons.undo, size: 18),
              ),
              IconButton(
                tooltip: 'Очистить холст',
                onPressed: () => setState(() => _strokes.clear()),
                icon: const Icon(Icons.delete_outline, size: 18),
              ),
            ],
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: GestureDetector(
                onPanStart: (d) {
                  setState(() {
                    _currentStroke = [d.localPosition];
                    _strokes.add(_currentStroke!);
                  });
                },
                onPanUpdate: (d) {
                  setState(() => _currentStroke?.add(d.localPosition));
                },
                onPanEnd: (_) => _currentStroke = null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: CustomPaint(
                    painter: _ScratchPainter(_strokes, scheme.primary),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScratchPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color color;

  _ScratchPainter(this.strokes, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..strokeWidth = 1;
    for (var x = 20.0; x < size.width; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 20.0; y < size.height; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final pen = Paint()
      ..color = color
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(covariant _ScratchPainter oldDelegate) => true;
}
