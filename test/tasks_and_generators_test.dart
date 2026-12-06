import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_olymp_theory/models/handbook_entry.dart';
import 'package:robo_olymp_theory/models/task_item.dart';
import 'package:robo_olymp_theory/models/theory_module.dart';
import 'package:robo_olymp_theory/models/topic.dart';
import 'package:robo_olymp_theory/services/answer_evaluator.dart';
import 'package:robo_olymp_theory/services/task_generator.dart';

void main() {
  group('Offline asset bank, evaluators & generators', () {
    test('tasks.json has >=300 valid tasks across all 4 difficulties', () async {
      final raw = await File('assets/data/tasks.json').readAsString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final list = decoded['tasks'] as List<dynamic>;
      final tasks = list
          .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(tasks.length, greaterThanOrEqualTo(300));
      final counts = <DifficultyLevel, int>{};
      for (final t in tasks) {
        counts[t.difficulty] = (counts[t.difficulty] ?? 0) + 1;
        expect(t.id.isNotEmpty, true);
        expect(t.condition.isNotEmpty, true);
        expect(t.answer.isNotEmpty, true);
        expect(t.solution.isNotEmpty, true);
      }
      expect(counts[DifficultyLevel.basic], 80);
      expect(counts[DifficultyLevel.district], 144);
      expect(counts[DifficultyLevel.hard], 80);
      expect(counts[DifficultyLevel.olympiadPlus], 16);
    });

    test('theory.json & handbook.json parse cleanly', () async {
      final thRaw = await File('assets/data/theory.json').readAsString();
      final thDecoded = jsonDecode(thRaw) as Map<String, dynamic>;
      final thList = (thDecoded['modules'] as List<dynamic>)
          .map((e) => TheoryModule.fromJson(e as Map<String, dynamic>))
          .toList();
      expect(thList.length, 8);
      for (final m in thList) {
        expect(m.lessons.isNotEmpty, true);
      }

      final hbRaw = await File('assets/data/handbook.json').readAsString();
      final hb = HandbookData.fromJson(jsonDecode(hbRaw) as Map<String, dynamic>);
      expect(hb.formulaGroups.isNotEmpty, true);
      expect(hb.hardwarePinouts.length, 3);
    });

    test('ParametricTaskGenerator is reproducible & passes AnswerEvaluator', () {
      for (final tpl in GeneratorTemplate.values) {
        final t1 = ParametricTaskGenerator.generate(tpl, 202611);
        final t2 = ParametricTaskGenerator.generate(tpl, 202611);
        expect(t1.condition, t2.condition);
        expect(t1.answer, t2.answer);

        final eval = AnswerEvaluator.evaluate(t1, t1.answer, selectedUnit: t1.unit);
        expect(eval.isCorrect, true, reason: 'Failed self-check for $tpl');
      }
    });

    test('UnitConverter & FormulaEvaluator work accurately', () {
      expect(UnitConverter.convert(1.5, 'кОм', 'Ом'), closeTo(1500.0, 1e-6));
      expect(UnitConverter.convert(250, 'см', 'м'), closeTo(2.5, 1e-6));

      final ev = FormulaEvaluator('U*R2/(R1+R2)', {'U': 12.0, 'R1': 100.0, 'R2': 200.0});
      expect(ev.evaluate(), closeTo(8.0, 1e-6));
    });
  });
}
