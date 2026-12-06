import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:robo_olymp_theory/models/handbook_entry.dart';
import 'package:robo_olymp_theory/models/topic.dart';
import 'package:robo_olymp_theory/models/user_progress.dart';
import 'package:robo_olymp_theory/services/cpp_runner_service.dart';
import 'package:robo_olymp_theory/services/database_service.dart';
import 'package:robo_olymp_theory/services/pdf_export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SQLite persistence, PDF export & real C++ execution', () {
    test('DatabaseService persists attempts, SM-2, mock exams, bookmarks, notes', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      await DatabaseService.createSchema(db);
      final svc = DatabaseService();

      await svc.recordAttempt(
        AttemptRecord(
          taskId: 'spb_01',
          topic: TopicId.arduinoMcu,
          difficulty: DifficultyLevel.district,
          userAnswer: '42',
          isCorrect: false,
          timeSpentSec: 35,
          errorCategory: 'programming',
          timestamp: DateTime.now(),
        ),
        overrideDb: db,
      );

      final attempts = await svc.getAllAttempts(overrideDb: db);
      expect(attempts.length, 1);

      final queue = await svc.getSpacedRepetitionQueue(overrideDb: db);
      expect(queue.length, 1);
      expect(queue.first.wrongCount, 1);

      await svc.toggleBookmark('spb_01', overrideDb: db);
      final bms = await svc.getBookmarks(overrideDb: db);
      expect(bms.contains('spb_01'), true);

      await svc.saveNote('scratch_1', 'U=I*R', overrideDb: db);
      expect(await svc.loadNote('scratch_1', overrideDb: db), 'U=I*R');

      await svc.saveMockExam(
        MockExamResult(
          title: 'Пробник СПб',
          variantKind: 'СПб формат',
          earnedPoints: 32,
          maxPoints: 40,
          solvedCorrect: 8,
          totalTasks: 10,
          durationSec: 3600,
          topicAccuracy: {TopicId.arduinoMcu: 100.0},
          completedAt: DateTime.now(),
        ),
        overrideDb: db,
      );
      expect((await svc.getMockExams(overrideDb: db)).length, 1);

      await svc.resetAllProgress(overrideDb: db);
      expect((await svc.getAllAttempts(overrideDb: db)).isEmpty, true);
      await db.close();
    });

    test('PdfExportService exports Cyrillic PDF offline without errors', () async {
      final hbRaw = await File('assets/data/handbook.json').readAsString();
      final hb = HandbookData.fromJson(jsonDecode(hbRaw) as Map<String, dynamic>);
      final tmp = await Directory.systemTemp.createTemp('roboolymp_pdf_test_');
      try {
        final pdfPath = await PdfExportService.exportHandbookToPdf(
          hb,
          overrideOutputDir: tmp.path,
        );
        final f = File(pdfPath);
        expect(await f.exists(), true);
        final bytes = await f.readAsBytes();
        expect(bytes.length, greaterThan(5000));
        // PDF magic header %PDF-
        expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      } finally {
        await tmp.delete(recursive: true);
      }
    });

    test('CppRunnerService executes real g++ when available on Linux host', () async {
      final compiler = await CppRunnerService.detectCompiler();
      if (compiler == null) {
        // Skip execution assertion cleanly only if host has no compiler
        return;
      }
      final res = await CppRunnerService.compileAndRun('''
void setup() {
  pinMode(13, OUTPUT);
  digitalWrite(13, HIGH);
  Serial.println(21 * 2);
}
void loop() {}
''');
      expect(res.compilerAvailable, true);
      expect(res.compiled, true);
      expect(res.executed, true);
      expect(res.stdoutText.trim(), contains('42'));
    });
  });
}
