import 'topic.dart';

class AttemptRecord {
  final int? id;
  final String taskId;
  final TopicId topic;
  final DifficultyLevel difficulty;
  final String userAnswer;
  final bool isCorrect;
  final int timeSpentSec;
  final String errorCategory; // 'formula' | 'calculation' | 'programming' | 'none'
  final DateTime timestamp;

  const AttemptRecord({
    this.id,
    required this.taskId,
    required this.topic,
    required this.difficulty,
    required this.userAnswer,
    required this.isCorrect,
    required this.timeSpentSec,
    required this.errorCategory,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() => {
    'task_id': taskId,
    'topic': topic.jsonKey,
    'difficulty': difficulty.jsonKey,
    'user_answer': userAnswer,
    'is_correct': isCorrect ? 1 : 0,
    'time_spent_sec': timeSpentSec,
    'error_category': errorCategory,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };

  factory AttemptRecord.fromMap(Map<String, dynamic> m) => AttemptRecord(
    id: m['id'] as int?,
    taskId: m['task_id'] as String,
    topic: TopicId.fromJson(m['topic'] as String),
    difficulty: DifficultyLevel.fromJson(m['difficulty'] as String),
    userAnswer: m['user_answer'] as String,
    isCorrect: (m['is_correct'] as int) == 1,
    timeSpentSec: m['time_spent_sec'] as int,
    errorCategory: m['error_category'] as String,
    timestamp: DateTime.fromMillisecondsSinceEpoch(m['timestamp'] as int),
  );
}

class SpacedRepetitionItem {
  final String taskId;
  final TopicId topic;
  final int repetitionCount;
  final double easeFactor;
  final int intervalDays;
  final DateTime nextReviewAt;
  final int wrongCount;

  const SpacedRepetitionItem({
    required this.taskId,
    required this.topic,
    required this.repetitionCount,
    required this.easeFactor,
    required this.intervalDays,
    required this.nextReviewAt,
    required this.wrongCount,
  });

  Map<String, dynamic> toMap() => {
    'task_id': taskId,
    'topic': topic.jsonKey,
    'rep_count': repetitionCount,
    'ease_factor': easeFactor,
    'interval_days': intervalDays,
    'next_review_at': nextReviewAt.millisecondsSinceEpoch,
    'wrong_count': wrongCount,
  };

  factory SpacedRepetitionItem.fromMap(Map<String, dynamic> m) =>
      SpacedRepetitionItem(
        taskId: m['task_id'] as String,
        topic: TopicId.fromJson(m['topic'] as String),
        repetitionCount: m['rep_count'] as int,
        easeFactor: (m['ease_factor'] as num).toDouble(),
        intervalDays: m['interval_days'] as int,
        nextReviewAt: DateTime.fromMillisecondsSinceEpoch(
          m['next_review_at'] as int,
        ),
        wrongCount: m['wrong_count'] as int,
      );
}

class MockExamResult {
  final int? id;
  final String title;
  final String variantKind;
  final int earnedPoints;
  final int maxPoints;
  final int solvedCorrect;
  final int totalTasks;
  final int durationSec;
  final Map<TopicId, double> topicAccuracy;
  final DateTime completedAt;

  const MockExamResult({
    this.id,
    required this.title,
    required this.variantKind,
    required this.earnedPoints,
    required this.maxPoints,
    required this.solvedCorrect,
    required this.totalTasks,
    required this.durationSec,
    required this.topicAccuracy,
    required this.completedAt,
  });
}

class AppSettings {
  final String themeMode; // 'system' | 'light' | 'dark'
  final double textScale;
  final int defaultExamMinutes;
  final bool diagnosticCompleted;
  final bool diagnosticPromptDismissed;

  const AppSettings({
    this.themeMode = 'system',
    this.textScale = 1.0,
    this.defaultExamMinutes = 120,
    this.diagnosticCompleted = false,
    this.diagnosticPromptDismissed = false,
  });

  AppSettings copyWith({
    String? themeMode,
    double? textScale,
    int? defaultExamMinutes,
    bool? diagnosticCompleted,
    bool? diagnosticPromptDismissed,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    textScale: textScale ?? this.textScale,
    defaultExamMinutes: defaultExamMinutes ?? this.defaultExamMinutes,
    diagnosticCompleted: diagnosticCompleted ?? this.diagnosticCompleted,
    diagnosticPromptDismissed:
        diagnosticPromptDismissed ?? this.diagnosticPromptDismissed,
  );
}
