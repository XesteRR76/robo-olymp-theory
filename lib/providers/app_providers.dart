import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/handbook_entry.dart';
import '../models/task_item.dart';
import '../models/theory_module.dart';
import '../models/topic.dart';
import '../models/user_progress.dart';
import '../services/asset_repository.dart';
import '../services/cpp_runner_service.dart';
import '../services/database_service.dart';

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return AssetRepository();
});

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

final tasksProvider = FutureProvider<List<TaskItem>>((ref) async {
  return ref.read(assetRepositoryProvider).loadTasks();
});

final theoryProvider = FutureProvider<List<TheoryModule>>((ref) async {
  return ref.read(assetRepositoryProvider).loadTheory();
});

final handbookProvider = FutureProvider<HandbookData>((ref) async {
  return ref.read(assetRepositoryProvider).loadHandbook();
});

final compilerProbeProvider = FutureProvider<String?>((ref) async {
  return CppRunnerService.detectCompiler();
});

final activeNavIndexProvider = NotifierProvider<ActiveNavNotifier, int>(
  ActiveNavNotifier.new,
);

class ActiveNavNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setIndex(int i) => state = i;
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  static const _kTheme = 'theme_mode';
  static const _kScale = 'text_scale';
  static const _kExamMin = 'default_exam_min';
  static const _kDiagDone = 'diag_done';
  static const _kDiagDismiss = 'diag_dismiss';

  @override
  AppSettings build() {
    _loadFromPrefs();
    return const AppSettings();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = AppSettings(
        themeMode: prefs.getString(_kTheme) ?? 'system',
        textScale: prefs.getDouble(_kScale) ?? 1.0,
        defaultExamMinutes: prefs.getInt(_kExamMin) ?? 120,
        diagnosticCompleted: prefs.getBool(_kDiagDone) ?? false,
        diagnosticPromptDismissed: prefs.getBool(_kDiagDismiss) ?? false,
      );
    } catch (_) {}
  }

  ThemeMode get materialThemeMode => switch (state.themeMode) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setThemeMode(String mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTheme, mode);
  }

  Future<void> setTextScale(double scale) async {
    state = state.copyWith(textScale: scale.clamp(0.85, 1.3));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kScale, state.textScale);
  }

  Future<void> setDefaultExamMinutes(int minutes) async {
    state = state.copyWith(defaultExamMinutes: minutes.clamp(30, 240));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kExamMin, state.defaultExamMinutes);
  }

  Future<void> markDiagnosticCompleted() async {
    state = state.copyWith(diagnosticCompleted: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDiagDone, true);
  }

  Future<void> dismissDiagnosticPrompt() async {
    state = state.copyWith(diagnosticPromptDismissed: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDiagDismiss, true);
  }
}

class TopicStat {
  final TopicId topic;
  final int totalAttempts;
  final int correctAttempts;
  final int uniqueSolved;

  const TopicStat({
    required this.topic,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.uniqueSolved,
  });

  double get accuracy =>
      totalAttempts == 0 ? 0.0 : (correctAttempts / totalAttempts) * 100.0;
}

class ProgressState {
  final List<AttemptRecord> attempts;
  final List<SpacedRepetitionItem> srQueue;
  final List<MockExamResult> mockExams;
  final Set<String> bookmarks;
  final Map<TopicId, TopicStat> topicStats;
  final Map<String, int> errorCategories; // formula, calculation, programming

  const ProgressState({
    required this.attempts,
    required this.srQueue,
    required this.mockExams,
    required this.bookmarks,
    required this.topicStats,
    required this.errorCategories,
  });

  int get uniqueSolvedCount => attempts
      .where((a) => a.isCorrect)
      .map((a) => a.taskId)
      .toSet()
      .length;

  int get totalAttempts => attempts.length;

  double get overallAccuracyPct {
    if (attempts.isEmpty) return 0.0;
    final ok = attempts.where((a) => a.isCorrect).length;
    return (ok / attempts.length) * 100.0;
  }

  /// Readiness level label computed deterministically from solved coverage + accuracy.
  String get readinessLevelLabel {
    if (uniqueSolvedCount < 10) return 'Стартовый уровень';
    if (overallAccuracyPct >= 82 && uniqueSolvedCount >= 120) {
      return 'Высокая готовность к призовому месту';
    }
    if (overallAccuracyPct >= 65 && uniqueSolvedCount >= 50) {
      return 'Уверенный уровень районного этапа';
    }
    if (overallAccuracyPct >= 50) {
      return 'Базовая подготовка сформирована';
    }
    return 'Требуется отработка ошибок';
  }

  List<TopicStat> get weakestTopics {
    final list = topicStats.values.toList();
    list.sort((a, b) {
      if (a.totalAttempts == 0 && b.totalAttempts == 0) {
        return b.topic.olympiadFrequencyPct.compareTo(a.topic.olympiadFrequencyPct);
      }
      if (a.totalAttempts == 0) return -1;
      if (b.totalAttempts == 0) return 1;
      return a.accuracy.compareTo(b.accuracy);
    });
    return list;
  }

  List<SpacedRepetitionItem> get dueReviews {
    final now = DateTime.now();
    return srQueue
        .where((i) => !i.nextReviewAt.isAfter(now) || i.wrongCount > 0 && i.repetitionCount == 0)
        .toList();
  }
}

final progressProvider =
    AsyncNotifierProvider<ProgressNotifier, ProgressState>(
      ProgressNotifier.new,
    );

class ProgressNotifier extends AsyncNotifier<ProgressState> {
  @override
  Future<ProgressState> build() => _reload();

  Future<ProgressState> _reload() async {
    final db = ref.read(databaseServiceProvider);
    final attempts = await db.getAllAttempts();
    final srQueue = await db.getSpacedRepetitionQueue();
    final mockExams = await db.getMockExams();
    final bookmarks = await db.getBookmarks();

    final topicMap = <TopicId, TopicStat>{};
    for (final t in TopicId.values) {
      final forTopic = attempts.where((a) => a.topic == t).toList();
      final correct = forTopic.where((a) => a.isCorrect).length;
      final uniqueOk = forTopic
          .where((a) => a.isCorrect)
          .map((a) => a.taskId)
          .toSet()
          .length;
      topicMap[t] = TopicStat(
        topic: t,
        totalAttempts: forTopic.length,
        correctAttempts: correct,
        uniqueSolved: uniqueOk,
      );
    }

    final errMap = <String, int>{
      'formula': 0,
      'calculation': 0,
      'programming': 0,
    };
    for (final a in attempts) {
      if (!a.isCorrect && errMap.containsKey(a.errorCategory)) {
        errMap[a.errorCategory] = errMap[a.errorCategory]! + 1;
      }
    }

    return ProgressState(
      attempts: attempts,
      srQueue: srQueue,
      mockExams: mockExams,
      bookmarks: bookmarks,
      topicStats: topicMap,
      errorCategories: errMap,
    );
  }

  Future<void> recordAttempt(AttemptRecord record) async {
    final db = ref.read(databaseServiceProvider);
    await db.recordAttempt(record);
    state = AsyncData(await _reload());
  }

  Future<void> saveMockExam(MockExamResult exam) async {
    final db = ref.read(databaseServiceProvider);
    await db.saveMockExam(exam);
    state = AsyncData(await _reload());
  }

  Future<void> toggleBookmark(String taskId) async {
    final db = ref.read(databaseServiceProvider);
    await db.toggleBookmark(taskId);
    state = AsyncData(await _reload());
  }

  Future<void> resetAll() async {
    final db = ref.read(databaseServiceProvider);
    await db.resetAllProgress();
    state = AsyncData(await _reload());
  }
}
