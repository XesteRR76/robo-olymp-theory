import 'topic.dart';

class TheoryFormula {
  final String latex;
  final String note;

  const TheoryFormula({required this.latex, required this.note});

  factory TheoryFormula.fromJson(Map<String, dynamic> json) => TheoryFormula(
    latex: json['latex'] as String,
    note: json['note'] as String,
  );
}

class SymbolGlossaryItem {
  final String symbol;
  final String name;
  final String unit;

  const SymbolGlossaryItem({
    required this.symbol,
    required this.name,
    required this.unit,
  });

  factory SymbolGlossaryItem.fromJson(Map<String, dynamic> json) =>
      SymbolGlossaryItem(
        symbol: json['symbol'] as String,
        name: json['name'] as String,
        unit: json['unit'] as String,
      );
}

class WorkedExample {
  final String title;
  final String problem;
  final List<String> steps;
  final String answer;

  const WorkedExample({
    required this.title,
    required this.problem,
    required this.steps,
    required this.answer,
  });

  factory WorkedExample.fromJson(Map<String, dynamic> json) => WorkedExample(
    title: json['title'] as String,
    problem: json['problem'] as String,
    steps: (json['steps'] as List<dynamic>).map((e) => e.toString()).toList(),
    answer: json['answer'] as String,
  );
}

class MiniQuizItem {
  final String q;
  final List<String> options;
  final int correct;

  const MiniQuizItem({
    required this.q,
    required this.options,
    required this.correct,
  });

  factory MiniQuizItem.fromJson(Map<String, dynamic> json) => MiniQuizItem(
    q: json['q'] as String,
    options: (json['options'] as List<dynamic>).map((e) => e.toString()).toList(),
    correct: (json['correct'] as num).toInt(),
  );
}

class TheoryLesson {
  final String id;
  final String title;
  final String simpleExplanation;
  final List<TheoryFormula> formulas;
  final List<SymbolGlossaryItem> symbols;
  final String diagramType;
  final List<WorkedExample> workedExamples;
  final List<String> commonMistakes;
  final List<MiniQuizItem> quiz;

  const TheoryLesson({
    required this.id,
    required this.title,
    required this.simpleExplanation,
    required this.formulas,
    required this.symbols,
    required this.diagramType,
    required this.workedExamples,
    required this.commonMistakes,
    required this.quiz,
  });

  factory TheoryLesson.fromJson(Map<String, dynamic> json) => TheoryLesson(
    id: json['id'] as String,
    title: json['title'] as String,
    simpleExplanation: json['simpleExplanation'] as String,
    formulas: (json['formulas'] as List<dynamic>)
        .map((e) => TheoryFormula.fromJson(e as Map<String, dynamic>))
        .toList(),
    symbols: (json['symbols'] as List<dynamic>)
        .map((e) => SymbolGlossaryItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    diagramType: json['diagramType'] as String? ?? '',
    workedExamples: (json['workedExamples'] as List<dynamic>)
        .map((e) => WorkedExample.fromJson(e as Map<String, dynamic>))
        .toList(),
    commonMistakes: (json['commonMistakes'] as List<dynamic>)
        .map((e) => e.toString())
        .toList(),
    quiz: (json['quiz'] as List<dynamic>)
        .map((e) => MiniQuizItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class TheoryModule {
  final TopicId topicId;
  final String title;
  final int priorityRank;
  final int olympiadSharePct;
  final String summary;
  final List<TheoryLesson> lessons;

  const TheoryModule({
    required this.topicId,
    required this.title,
    required this.priorityRank,
    required this.olympiadSharePct,
    required this.summary,
    required this.lessons,
  });

  factory TheoryModule.fromJson(Map<String, dynamic> json) => TheoryModule(
    topicId: TopicId.fromJson(json['id'] as String),
    title: json['title'] as String,
    priorityRank: (json['priorityRank'] as num).toInt(),
    olympiadSharePct: (json['olympiadSharePct'] as num).toInt(),
    summary: json['summary'] as String,
    lessons: (json['lessons'] as List<dynamic>)
        .map((e) => TheoryLesson.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
