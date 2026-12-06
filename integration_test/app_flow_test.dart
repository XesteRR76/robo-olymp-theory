import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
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

class _TestFileRepo extends AssetRepository {
  final List<TaskItem> _t;
  final List<TheoryModule> _th;
  final HandbookData _hb;
  _TestFileRepo(this._t, this._th, this._hb);

  @override
  Future<List<TaskItem>> loadTasks() async => _t;
  @override
  Future<List<TheoryModule>> loadTheory() async => _th;
  @override
  Future<HandbookData> loadHandbook() async => _hb;
}

class _TestDbService extends DatabaseService {
  final List<AttemptRecord> _attempts = [];
  final List<MockExamResult> _exams = [];
  final Set<String> _bookmarks = {};

  @override
  Future<List<AttemptRecord>> getAllAttempts({Database? overrideDb}) async =>
      _attempts;
  @override
  Future<List<SpacedRepetitionItem>> getSpacedRepetitionQueue({
    Database? overrideDb,
  }) async => const [];
  @override
  Future<List<MockExamResult>> getMockExams({Database? overrideDb}) async =>
      _exams;
  @override
  Future<Set<String>> getBookmarks({Database? overrideDb}) async => _bookmarks;
  @override
  Future<void> recordAttempt(AttemptRecord r, {Database? overrideDb}) async =>
      _attempts.add(r);
  @override
  Future<void> saveMockExam(MockExamResult e, {Database? overrideDb}) async =>
      _exams.add(e);
  @override
  Future<void> toggleBookmark(String id, {Database? overrideDb}) async {
    if (!_bookmarks.add(id)) _bookmarks.remove(id);
  }

  @override
  Future<String> loadNote(String key, {Database? overrideDb}) async => '';
  @override
  Future<void> saveNote(String k, String c, {Database? overrideDb}) async {}
  @override
  Future<void> resetAllProgress({Database? overrideDb}) async {}
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'Full app flow: Home -> Diagnostic -> Theory -> Bank -> Exam -> Errors',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assetRepositoryProvider.overrideWithValue(
            _TestFileRepo(tasks, theory, hb),
          ),
          databaseServiceProvider.overrideWithValue(_TestDbService()),
          compilerProbeProvider.overrideWith((ref) async => 'g++'),
        ],
        child: const RoboOlympApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('RoboOlymp Theory'), findsWidgets);

    // Go to Diagnostic
    await tester.tap(find.text('Диагностика'));
    await tester.pumpAndSettle();
    expect(find.text('Начать диагностику (24 задачи)'), findsOneWidget);

    // Go to Theory
    await tester.tap(find.text('Теория'));
    await tester.pumpAndSettle();
    expect(find.text('Теория с нуля до уровня ВсОШ'), findsOneWidget);

    // Go to Bank
    await tester.tap(find.text('Задачи'));
    await tester.pumpAndSettle();
    expect(find.text('Генератор по шаблонам'), findsOneWidget);

    // Go to Mock Exam
    await tester.tap(find.text('Пробный тур'));
    await tester.pumpAndSettle();
    expect(find.text('Начать пробную олимпиаду'), findsOneWidget);

    // Go to Mistakes review
    await tester.tap(find.text('Ошибки'));
    await tester.pumpAndSettle();
    expect(find.text('Работа над ошибками и адаптивные тренировки'),
        findsOneWidget);
  });
}
