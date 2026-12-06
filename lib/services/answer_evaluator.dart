import 'dart:math' as math;
import '../models/task_item.dart';
import '../models/topic.dart';

class EvaluationResult {
  final bool isCorrect;
  final String feedback;
  final String errorCategory; // 'none' | 'formula' | 'calculation' | 'programming'

  const EvaluationResult({
    required this.isCorrect,
    required this.feedback,
    required this.errorCategory,
  });
}

class UnitConverter {
  /// Conversion factors to canonical base unit inside each physical family.
  static const Map<String, (String family, double factor)> _units = {
    'ом': ('resistance', 1.0),
    'ком': ('resistance', 1000.0),
    'мом': ('resistance', 1000000.0),
    'в': ('voltage', 1.0),
    'мв': ('voltage', 0.001),
    'кв': ('voltage', 1000.0),
    'а': ('current', 1.0),
    'ма': ('current', 0.001),
    'мка': ('current', 0.000001),
    'вт': ('power', 1.0),
    'мвт': ('power', 0.001),
    'квт': ('power', 1000.0),
    'дж': ('energy', 1.0),
    'кдж': ('energy', 1000.0),
    'вт·ч': ('energy_wh', 1.0),
    'мкф': ('cap', 1.0),
    'с': ('time', 1.0),
    'мс': ('time', 0.001),
    'мкс': ('time', 0.000001),
    'пс': ('time', 1e-12),
    'мин': ('time', 60.0),
    'ч': ('time', 3600.0),
    'м': ('length', 1.0),
    'дм': ('length', 0.1),
    'см': ('length', 0.01),
    'мм': ('length', 0.001),
    'км': ('length', 1000.0),
    'м/с': ('speed', 1.0),
    'см/с': ('speed', 0.01),
    'мм/с': ('speed', 0.001),
    'км/ч': ('speed', 1.0 / 3.6),
    'об/мин': ('rpm', 1.0),
    'н·м': ('torque', 1.0),
    'кг·см': ('torque_kgcm', 1.0),
    'н': ('force', 1.0),
    'кг': ('mass', 1.0),
    'г': ('mass', 0.001),
    'гц': ('freq', 1.0),
    'кгц': ('freq', 1000.0),
    'мбит/с': ('bw', 1.0),
    'г/вт': ('thrust_eff', 1.0),
    '°': ('angle', 1.0),
    'рад/с': ('omega', 1.0),
    'дм²': ('area', 1.0),
    'дм³': ('volume', 1.0),
    '%': ('pct', 1.0),
    'бит': ('bits', 1.0),
    'об': ('rev', 1.0),
    'раз': ('ratio', 1.0),
    'м/с²': ('accel', 1.0),
    'ма·ч': ('cap_mah', 1.0),
  };

  static String _norm(String u) => u
      .trim()
      .toLowerCase()
      .replaceAll('*', '·')
      .replaceAll(' ', '')
      .replaceAll('v', 'в')
      .replaceAll('a', 'а');

  static double? convert(double value, String fromUnit, String toUnit) {
    final f = _units[_norm(fromUnit)];
    final t = _units[_norm(toUnit)];
    if (f == null || t == null) {
      return _norm(fromUnit) == _norm(toUnit) ? value : null;
    }
    if (f.$1 != t.$1) return null;
    return value * f.$2 / t.$2;
  }
}

/// Recursive-descent math expression parser for formula evaluation (e.g. `U*R2/(R1+R2)`).
class FormulaEvaluator {
  final String expr;
  final Map<String, double> vars;
  int _pos = 0;

  FormulaEvaluator(String rawExpr, this.vars)
    : expr = rawExpr
          .replaceAll(' ', '')
          .replaceAll(',', '.')
          .replaceAll('·', '*')
          .replaceAll('×', '*')
          .replaceAll('−', '-');

  double evaluate() {
    _pos = 0;
    final val = _parseAddSub();
    if (_pos != expr.length) {
      throw FormatException('Unexpected char at $_pos: ${expr[_pos]}');
    }
    return val;
  }

  double _parseAddSub() {
    var left = _parseMulDiv();
    while (_pos < expr.length) {
      final ch = expr[_pos];
      if (ch == '+') {
        _pos++;
        left += _parseMulDiv();
      } else if (ch == '-') {
        _pos++;
        left -= _parseMulDiv();
      } else {
        break;
      }
    }
    return left;
  }

  double _parseMulDiv() {
    var left = _parsePower();
    while (_pos < expr.length) {
      final ch = expr[_pos];
      if (ch == '*') {
        _pos++;
        left *= _parsePower();
      } else if (ch == '/') {
        _pos++;
        final right = _parsePower();
        if (right.abs() < 1e-12) throw const FormatException('Division by zero');
        left /= right;
      } else {
        break;
      }
    }
    return left;
  }

  double _parsePower() {
    var base = _parseUnary();
    if (_pos < expr.length && expr[_pos] == '^') {
      _pos++;
      final exp = _parsePower();
      base = math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _parseUnary() {
    if (_pos < expr.length && expr[_pos] == '-') {
      _pos++;
      return -_parseUnary();
    }
    if (_pos < expr.length && expr[_pos] == '+') {
      _pos++;
      return _parseUnary();
    }
    return _parsePrimary();
  }

  double _parsePrimary() {
    if (_pos >= expr.length) throw const FormatException('Unexpected EOF');
    if (expr[_pos] == '(') {
      _pos++;
      final inner = _parseAddSub();
      if (_pos >= expr.length || expr[_pos] != ')') {
        throw const FormatException('Missing closing paren');
      }
      _pos++;
      return inner;
    }
    // Number
    if (RegExp(r'[0-9.]').hasMatch(expr[_pos])) {
      final start = _pos;
      while (_pos < expr.length && RegExp(r'[0-9.]').hasMatch(expr[_pos])) {
        _pos++;
      }
      return double.parse(expr.substring(start, _pos));
    }
    // Identifier (function or variable)
    if (RegExp(r'[a-zA-Z_]').hasMatch(expr[_pos])) {
      final start = _pos;
      while (_pos < expr.length && RegExp(r'[a-zA-Z0-9_]').hasMatch(expr[_pos])) {
        _pos++;
      }
      final name = expr.substring(start, _pos);
      if (_pos < expr.length && expr[_pos] == '(') {
        _pos++;
        final arg = _parseAddSub();
        if (_pos >= expr.length || expr[_pos] != ')') {
          throw const FormatException('Missing ) in function');
        }
        _pos++;
        return switch (name.toLowerCase()) {
          'sqrt' => math.sqrt(arg),
          'sin' => math.sin(arg),
          'cos' => math.cos(arg),
          'tan' => math.tan(arg),
          'abs' => arg.abs(),
          _ => throw FormatException('Unknown function $name'),
        };
      }
      if (name.toLowerCase() == 'pi') return math.pi;
      // Case-insensitive variable lookup fallback
      if (vars.containsKey(name)) return vars[name]!;
      for (final entry in vars.entries) {
        if (entry.key.toLowerCase() == name.toLowerCase()) return entry.value;
      }
      throw FormatException('Unknown variable $name');
    }
    throw FormatException('Invalid token ${expr[_pos]}');
  }
}

class AnswerEvaluator {
  static String _errorCatForTopic(TaskItem task) {
    if (task.type == TaskType.formulaInput) return 'formula';
    if (task.type == TaskType.codeAnalysis ||
        task.topic == TopicId.algorithmsCpp ||
        task.topic == TopicId.arduinoMcu) {
      return task.type == TaskType.codeAnalysis ? 'programming' : 'calculation';
    }
    return 'calculation';
  }

  static EvaluationResult evaluate(
    TaskItem task,
    String userInput, {
    String? selectedUnit,
  }) {
    final trimmed = userInput.trim();
    if (trimmed.isEmpty) {
      return EvaluationResult(
        isCorrect: false,
        feedback: 'Введите ответ перед проверкой.',
        errorCategory: _errorCatForTopic(task),
      );
    }

    switch (task.type) {
      case TaskType.singleChoice:
        final ok = trimmed == task.answer.trim();
        return EvaluationResult(
          isCorrect: ok,
          feedback: ok ? 'Верно!' : 'Неверно. Изучите разбор решения ниже.',
          errorCategory: ok ? 'none' : _errorCatForTopic(task),
        );

      case TaskType.multiChoice:
        final expectedSet = task.answer
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        final actualSet = trimmed
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toSet();
        final ok = expectedSet.length == actualSet.length &&
            expectedSet.containsAll(actualSet);
        return EvaluationResult(
          isCorrect: ok,
          feedback: ok
              ? 'Все верные варианты отмечены точно!'
              : 'Выбраны не все верные или отмечены лишние варианты.',
          errorCategory: ok ? 'none' : _errorCatForTopic(task),
        );

      case TaskType.ordering:
        final ok = trimmed == task.answer.trim();
        return EvaluationResult(
          isCorrect: ok,
          feedback: ok ? 'Последовательность верная!' : 'Порядок элементов неверный.',
          errorCategory: ok ? 'none' : _errorCatForTopic(task),
        );

      case TaskType.formulaInput:
        final varsMap = task.formulaVars;
        if (varsMap == null || varsMap.isEmpty) {
          final ok = trimmed.replaceAll(' ', '') == task.answer.replaceAll(' ', '');
          return EvaluationResult(
            isCorrect: ok,
            feedback: ok ? 'Формула верна!' : 'Формула не совпадает с эталонной.',
            errorCategory: ok ? 'none' : 'formula',
          );
        }
        try {
          final nPoints = varsMap.values.first.length;
          for (var i = 0; i < nPoints; i++) {
            final env = <String, double>{};
            for (final e in varsMap.entries) {
              env[e.key] = e.value[i];
            }
            final expectedVal = FormulaEvaluator(task.answer, env).evaluate();
            final userVal = FormulaEvaluator(trimmed, env).evaluate();
            if ((expectedVal - userVal).abs() > 1e-4 * math.max(1.0, expectedVal.abs())) {
              return const EvaluationResult(
                isCorrect: false,
                feedback: 'Формула даёт неверный числовой результат на контрольных значениях.',
                errorCategory: 'formula',
              );
            }
          }
          return const EvaluationResult(
            isCorrect: true,
            feedback: 'Формула проверена численно на тестовых наборах — верно!',
            errorCategory: 'none',
          );
        } catch (e) {
          return EvaluationResult(
            isCorrect: false,
            feedback: 'Синтаксическая ошибка в формуле ($e). Используйте *, /, +, -, скобки.',
            errorCategory: 'formula',
          );
        }

      case TaskType.numberWithUnit:
        final parsed = _parseDouble(trimmed);
        final expected = double.tryParse(task.answer.replaceAll(',', '.'));
        if (parsed == null || expected == null) {
          return const EvaluationResult(
            isCorrect: false,
            feedback: 'Введите корректное число (например, 12.5).',
            errorCategory: 'calculation',
          );
        }
        final targetUnit = task.unit ?? '';
        final actualUnit = (selectedUnit ?? targetUnit).trim();
        if (targetUnit.isNotEmpty) {
          final converted = UnitConverter.convert(parsed, actualUnit, targetUnit);
          if (converted == null) {
            return EvaluationResult(
              isCorrect: false,
              feedback: 'Несовместимая единица измерения ($actualUnit вместо $targetUnit).',
              errorCategory: 'calculation',
            );
          }
          final ok = (converted - expected).abs() <= task.tolerance;
          return EvaluationResult(
            isCorrect: ok,
            feedback: ok
                ? 'Верно! ($parsed $actualUnit)'
                : 'Неверно. Проверьте расчёт и единицы измерения ($targetUnit).',
            errorCategory: ok ? 'none' : 'calculation',
          );
        }
        final ok = (parsed - expected).abs() <= task.tolerance;
        return EvaluationResult(
          isCorrect: ok,
          feedback: ok ? 'Верно!' : 'Ответ отличается от ожидаемого (${task.answer}).',
          errorCategory: ok ? 'none' : 'calculation',
        );

      case TaskType.diagramQuestion:
      case TaskType.codeAnalysis:
        if (task.choices.isNotEmpty) {
          final ok = trimmed == task.answer.trim();
          return EvaluationResult(
            isCorrect: ok,
            feedback: ok ? 'Верно!' : 'Неверно. Проверьте разбор.',
            errorCategory: ok ? 'none' : _errorCatForTopic(task),
          );
        }
        return _checkNumericOrString(task, trimmed);

      case TaskType.numberInput:
      case TaskType.interactiveCircuit:
        return _checkNumericOrString(task, trimmed);
    }
  }

  static EvaluationResult _checkNumericOrString(TaskItem task, String trimmed) {
    final expectedNum = double.tryParse(task.answer.replaceAll(',', '.'));
    final userNum = _parseDouble(trimmed);
    if (expectedNum != null && userNum != null) {
      final ok = (userNum - expectedNum).abs() <= task.tolerance;
      return EvaluationResult(
        isCorrect: ok,
        feedback: ok ? 'Точный ответ!' : 'Ответ неверный (ожидалось: ${task.answer}).',
        errorCategory: ok ? 'none' : _errorCatForTopic(task),
      );
    }
    final normUser = trimmed.replaceAll(' ', '').toLowerCase();
    final normExp = task.answer.replaceAll(' ', '').toLowerCase();
    final ok = normUser == normExp;
    return EvaluationResult(
      isCorrect: ok,
      feedback: ok ? 'Верно!' : 'Ожидался ответ: ${task.answer}',
      errorCategory: ok ? 'none' : _errorCatForTopic(task),
    );
  }

  static double? _parseDouble(String s) {
    final cleaned = s.trim().replaceAll(',', '.').replaceAll(' ', '');
    return double.tryParse(cleaned);
  }
}
