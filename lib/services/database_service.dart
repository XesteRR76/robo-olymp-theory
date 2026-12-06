import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/topic.dart';
import '../models/user_progress.dart';

class DatabaseService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    final dir = await getApplicationSupportDirectory();
    await dir.create(recursive: true);
    final dbPath = p.join(dir.path, 'robo_olymp_theory.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await createSchema(db);
      },
    );
    return _db!;
  }

  /// Exposed for unit testing with in-memory databases.
  static Future<void> createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE attempts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        task_id TEXT NOT NULL,
        topic TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        user_answer TEXT NOT NULL,
        is_correct INTEGER NOT NULL,
        time_spent_sec INTEGER NOT NULL,
        error_category TEXT NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE spaced_repetition (
        task_id TEXT PRIMARY KEY,
        topic TEXT NOT NULL,
        rep_count INTEGER NOT NULL,
        ease_factor REAL NOT NULL,
        interval_days INTEGER NOT NULL,
        next_review_at INTEGER NOT NULL,
        wrong_count INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE mock_exams (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        variant_kind TEXT NOT NULL,
        earned_points INTEGER NOT NULL,
        max_points INTEGER NOT NULL,
        solved_correct INTEGER NOT NULL,
        total_tasks INTEGER NOT NULL,
        duration_sec INTEGER NOT NULL,
        topic_accuracy_json TEXT NOT NULL,
        completed_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE bookmarks (
        task_id TEXT PRIMARY KEY,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE notes (
        key TEXT PRIMARY KEY,
        content TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> recordAttempt(AttemptRecord record, {Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    await db.insert('attempts', record.toMap());
    await _updateSpacedRepetition(db, record);
  }

  Future<void> _updateSpacedRepetition(Database db, AttemptRecord record) async {
    final existing = await db.query(
      'spaced_repetition',
      where: 'task_id = ?',
      whereArgs: [record.taskId],
    );
    final now = DateTime.now();
    if (existing.isEmpty) {
      final interval = record.isCorrect ? 3 : 0;
      await db.insert('spaced_repetition', {
        'task_id': record.taskId,
        'topic': record.topic.jsonKey,
        'rep_count': record.isCorrect ? 1 : 0,
        'ease_factor': 2.5,
        'interval_days': interval,
        'next_review_at': now.add(Duration(days: interval)).millisecondsSinceEpoch,
        'wrong_count': record.isCorrect ? 0 : 1,
      });
    } else {
      final item = SpacedRepetitionItem.fromMap(existing.first);
      if (record.isCorrect) {
        final nextRep = item.repetitionCount + 1;
        final nextInterval = switch (nextRep) {
          1 => 1,
          2 => 3,
          _ => (item.intervalDays * item.easeFactor).round().clamp(1, 60),
        };
        final nextEase = (item.easeFactor + 0.1).clamp(1.3, 3.0);
        await db.update(
          'spaced_repetition',
          {
            'rep_count': nextRep,
            'ease_factor': nextEase,
            'interval_days': nextInterval,
            'next_review_at':
                now.add(Duration(days: nextInterval)).millisecondsSinceEpoch,
          },
          where: 'task_id = ?',
          whereArgs: [record.taskId],
        );
      } else {
        final nextEase = (item.easeFactor - 0.25).clamp(1.3, 3.0);
        await db.update(
          'spaced_repetition',
          {
            'rep_count': 0,
            'ease_factor': nextEase,
            'interval_days': 0,
            'next_review_at': now.millisecondsSinceEpoch,
            'wrong_count': item.wrongCount + 1,
          },
          where: 'task_id = ?',
          whereArgs: [record.taskId],
        );
      }
    }
  }

  Future<List<AttemptRecord>> getAllAttempts({Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final rows = await db.query('attempts', orderBy: 'timestamp DESC');
    return rows.map(AttemptRecord.fromMap).toList();
  }

  Future<List<SpacedRepetitionItem>> getSpacedRepetitionQueue({
    Database? overrideDb,
  }) async {
    final db = overrideDb ?? await database;
    final rows = await db.query(
      'spaced_repetition',
      orderBy: 'next_review_at ASC, wrong_count DESC',
    );
    return rows.map(SpacedRepetitionItem.fromMap).toList();
  }

  Future<void> saveMockExam(MockExamResult exam, {Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final encodedTopics = exam.topicAccuracy.map(
      (k, v) => MapEntry(k.jsonKey, v),
    );
    await db.insert('mock_exams', {
      'title': exam.title,
      'variant_kind': exam.variantKind,
      'earned_points': exam.earnedPoints,
      'max_points': exam.maxPoints,
      'solved_correct': exam.solvedCorrect,
      'total_tasks': exam.totalTasks,
      'duration_sec': exam.durationSec,
      'topic_accuracy_json': jsonEncode(encodedTopics),
      'completed_at': exam.completedAt.millisecondsSinceEpoch,
    });
  }

  Future<List<MockExamResult>> getMockExams({Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final rows = await db.query('mock_exams', orderBy: 'completed_at DESC');
    return rows.map((m) {
      final rawTopics = jsonDecode(m['topic_accuracy_json'] as String)
          as Map<String, dynamic>;
      final topicMap = <TopicId, double>{};
      for (final e in rawTopics.entries) {
        topicMap[TopicId.fromJson(e.key)] = (e.value as num).toDouble();
      }
      return MockExamResult(
        id: m['id'] as int?,
        title: m['title'] as String,
        variantKind: m['variant_kind'] as String,
        earnedPoints: m['earned_points'] as int,
        maxPoints: m['max_points'] as int,
        solvedCorrect: m['solved_correct'] as int,
        totalTasks: m['total_tasks'] as int,
        durationSec: m['duration_sec'] as int,
        topicAccuracy: topicMap,
        completedAt:
            DateTime.fromMillisecondsSinceEpoch(m['completed_at'] as int),
      );
    }).toList();
  }

  Future<Set<String>> getBookmarks({Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final rows = await db.query('bookmarks');
    return rows.map((e) => e['task_id'] as String).toSet();
  }

  Future<void> toggleBookmark(String taskId, {Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final ex = await db.query(
      'bookmarks',
      where: 'task_id = ?',
      whereArgs: [taskId],
    );
    if (ex.isEmpty) {
      await db.insert('bookmarks', {
        'task_id': taskId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      await db.delete('bookmarks', where: 'task_id = ?', whereArgs: [taskId]);
    }
  }

  Future<String> loadNote(String key, {Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    final rows = await db.query('notes', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) return '';
    return rows.first['content'] as String;
  }

  Future<void> saveNote(String key, String content, {Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    await db.insert(
      'notes',
      {
        'key': key,
        'content': content,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> resetAllProgress({Database? overrideDb}) async {
    final db = overrideDb ?? await database;
    await db.delete('attempts');
    await db.delete('spaced_repetition');
    await db.delete('mock_exams');
    await db.delete('bookmarks');
    await db.delete('notes');
  }
}
