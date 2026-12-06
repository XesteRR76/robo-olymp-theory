import 'topic.dart';

enum TaskType {
  singleChoice,
  multiChoice,
  numberInput,
  numberWithUnit,
  formulaInput,
  codeAnalysis,
  diagramQuestion,
  ordering,
  interactiveCircuit;

  String get titleRu => switch (this) {
    TaskType.singleChoice => 'Один ответ',
    TaskType.multiChoice => 'Несколько ответов',
    TaskType.numberInput => 'Ввод числа',
    TaskType.numberWithUnit => 'Число и единица',
    TaskType.formulaInput => 'Ввод формулы',
    TaskType.codeAnalysis => 'Анализ кода C++',
    TaskType.diagramQuestion => 'Схема / график',
    TaskType.ordering => 'Расстановка',
    TaskType.interactiveCircuit => 'Электрическая схема',
  };

  static TaskType fromJson(String key) => TaskType.values.firstWhere(
    (e) => e.name == key,
    orElse: () => TaskType.numberInput,
  );
}

class TaskItem {
  final String id;
  final TopicId topic;
  final DifficultyLevel difficulty;
  final TaskType type;
  final String condition;
  final String answer;
  final String solution;
  final List<String> hints;
  final int points;
  final String source;
  final String year;
  final String region;
  final List<String> choices;
  final List<String> orderingItems;
  final String? unit;
  final List<String> allowedUnits;
  final double tolerance;
  final String? codeSnippet;
  final Map<String, dynamic>? diagramSpec;
  final Map<String, List<double>>? formulaVars;
  final bool isGenerated;
  final int? generatorSeed;

  const TaskItem({
    required this.id,
    required this.topic,
    required this.difficulty,
    required this.type,
    required this.condition,
    required this.answer,
    required this.solution,
    required this.hints,
    required this.points,
    required this.source,
    required this.year,
    required this.region,
    this.choices = const [],
    this.orderingItems = const [],
    this.unit,
    this.allowedUnits = const [],
    this.tolerance = 0.01,
    this.codeSnippet,
    this.diagramSpec,
    this.formulaVars,
    this.isGenerated = false,
    this.generatorSeed,
  });

  factory TaskItem.fromJson(Map<String, dynamic> json) {
    final rawVars = json['formulaVars'] as Map<String, dynamic>?;
    Map<String, List<double>>? parsedVars;
    if (rawVars != null) {
      parsedVars = rawVars.map(
        (k, v) => MapEntry(
          k,
          (v as List<dynamic>).map((e) => (e as num).toDouble()).toList(),
        ),
      );
    }

    return TaskItem(
      id: json['id'] as String,
      topic: TopicId.fromJson(json['topic'] as String),
      difficulty: DifficultyLevel.fromJson(json['difficulty'] as String),
      type: TaskType.fromJson(json['type'] as String),
      condition: json['condition'] as String,
      answer: json['answer'].toString(),
      solution: json['solution'] as String,
      hints: (json['hints'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      points: (json['points'] as num? ?? 1).toInt(),
      source: json['source'] as String? ?? 'Авторское задание',
      year: json['year'] as String? ?? '2026/27',
      region: json['region'] as String? ?? 'Авторское',
      choices: (json['choices'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      orderingItems: (json['orderingItems'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      unit: json['unit'] as String?,
      allowedUnits: (json['allowedUnits'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      tolerance: (json['tolerance'] as num? ?? 0.01).toDouble(),
      codeSnippet: json['codeSnippet'] as String?,
      diagramSpec: json['diagramSpec'] as Map<String, dynamic>?,
      formulaVars: parsedVars,
    );
  }
}
