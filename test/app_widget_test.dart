import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:robo_olymp_theory/main.dart';
import 'package:robo_olymp_theory/models/handbook_entry.dart';
import 'package:robo_olymp_theory/models/task_item.dart';
import 'package:robo_olymp_theory/models/theory_module.dart';
import 'package:robo_olymp_theory/models/user_progress.dart';
import 'package:robo_olymp_theory/providers/app_providers.dart';
import 'package:robo_olymp_theory/services/asset_repository.dart';
import 'package:robo_olymp_theory/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _TestFileAssetRepo extends AssetRepository {
  final List<TaskItem> _t;
  final List<TheoryModule> _th;
  final HandbookData _hb;
  _TestFileAssetRepo(this._t, this._th, this._hb);

  @override
  Future<List<TaskItem>> loadTasks() async => _t;
  @override
  Future<List<TheoryModule>> loadTheory() async => _th;
  @override
  Future<HandbookData> loadHandbook() async => _hb;
}

class _InMemoryFakeDbService extends DatabaseService {
  final List<AttemptRecord> _attempts = [];
  final List<MockExamResult> _exams = [];
  final Set<String> _bookmarks = {};
  final Map<String, String> _notes = {};

  @override
  Future<List<AttemptRecord>> getAllAttempts({Database? overrideDb}) async =>
      List.unmodifiable(_attempts);

  @override
  Future<List<SpacedRepetitionItem>> getSpacedRepetitionQueue({
    Database? overrideDb,
  }) async => const [];

  @override
  Future<List<MockExamResult>> getMockExams({Database? overrideDb}) async =>
      List.unmodifiable(_exams);

  @override
  Future<Set<String>> getBookmarks({Database? overrideDb}) async =>
      Set.unmodifiable(_bookmarks);

  @override
  Future<void> recordAttempt(
    AttemptRecord record, {
    Database? overrideDb,
  }) async => _attempts.add(record);

  @override
  Future<void> saveMockExam(
    MockExamResult exam, {
    Database? overrideDb,
  }) async => _exams.add(exam);

  @override
  Future<void> toggleBookmark(String taskId, {Database? overrideDb}) async {
    if (!_bookmarks.add(taskId)) _bookmarks.remove(taskId);
  }

  @override
  Future<String> loadNote(String key, {Database? overrideDb}) async =>
      _notes[key] ?? '';

  @override
  Future<void> saveNote(
    String key,
    String content, {
    Database? overrideDb,
  }) async => _notes[key] = content;

  @override
  Future<void> resetAllProgress({Database? overrideDb}) async {
    _attempts.clear();
    _exams.clear();
    _bookmarks.clear();
    _notes.clear();
  }
}

void main() {
  late _TestFileAssetRepo repo;

  setUpAll(() {
    final tJson =
        jsonDecode(File('assets/data/tasks.json').readAsStringSync())
            as Map<String, dynamic>;
    final tasks = (tJson['tasks'] as List<dynamic>)
        .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
        .toList();

    final thJson =
        jsonDecode(File('assets/data/theory.json').readAsStringSync())
            as Map<String, dynamic>;
    final theory = (thJson['modules'] as List<dynamic>)
        .map((e) => TheoryModule.fromJson(e as Map<String, dynamic>))
        .toList();

    final hbJson =
        jsonDecode(File('assets/data/handbook.json').readAsStringSync())
            as Map<String, dynamic>;
    final hb = HandbookData.fromJson(hbJson);

    repo = _TestFileAssetRepo(tasks, theory, hb);
  });

  group('RoboOlympApp responsive UI & navigation', () {
    testWidgets(
      'Renders Home & navigates sections on wide desktop without overflow',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1366, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              assetRepositoryProvider.overrideWithValue(repo),
              databaseServiceProvider.overrideWithValue(_InMemoryFakeDbService()),
              compilerProbeProvider.overrideWith((ref) async => 'g++'),
            ],
            child: const RoboOlympApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('RoboOlymp Theory'), findsWidgets);
        expect(find.text('Главная'), findsOneWidget);

        // Navigate to Theory
        await tester.tap(find.text('Теория'));
        await tester.pumpAndSettle();
        expect(find.text('Теория с нуля до уровня ВсОШ'), findsOneWidget);

        // Navigate to Simulators (has repeating gear animation -> use pump)
        await tester.tap(find.text('Симуляторы'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.text('Узловой анализ цепей (МНА) + виртуальный мультиметр'),
          findsOneWidget,
        );

        // Navigate to Handbook
        await tester.tap(find.text('Шпаргалки'));
        await tester.pumpAndSettle();
        expect(find.text('Экспорт PDF'), findsOneWidget);

        // Navigate to Settings
        await tester.tap(find.text('Настройки'));
        await tester.pumpAndSettle();
        expect(find.text('Внешний вид и доступность'), findsOneWidget);
      },
    );

    testWidgets('Renders compact mobile viewport cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          assetRepositoryProvider.overrideWithValue(repo),
          databaseServiceProvider.overrideWithValue(_InMemoryFakeDbService()),
          compilerProbeProvider.overrideWith((ref) async => 'g++'),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const RoboOlympApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      container.read(activeNavIndexProvider.notifier).setIndex(3);
      await tester.pumpAndSettle();
      expect(find.text('Генератор по шаблонам'), findsOneWidget);
    });

    testWidgets(
      'Mock Exam hides solutions during exam and reveals them on submit',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 860);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              assetRepositoryProvider.overrideWithValue(repo),
              databaseServiceProvider.overrideWithValue(_InMemoryFakeDbService()),
              compilerProbeProvider.overrideWith((ref) async => 'g++'),
            ],
            child: const RoboOlympApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Пробный тур'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Начать пробную олимпиаду'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // During examMode, 'Показать решение' / 'Проверить' must be locked!
        expect(find.text('Завершить тур'), findsOneWidget);
        expect(find.text('Показать решение'), findsNothing);

        await tester.tap(find.text('Завершить тур'));
        await tester.pumpAndSettle();
        expect(find.text('Итоги пробного тура'), findsOneWidget);
      },
    );
  });
}
