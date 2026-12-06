import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/handbook_entry.dart';
import '../models/task_item.dart';
import '../models/theory_module.dart';

class AssetRepository {
  List<TaskItem>? _tasks;
  List<TheoryModule>? _theory;
  HandbookData? _handbook;

  Future<List<TaskItem>> loadTasks() async {
    if (_tasks != null) return _tasks!;
    final raw = await rootBundle.loadString('assets/data/tasks.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded['tasks'] as List<dynamic>;
    _tasks = list
        .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _tasks!;
  }

  Future<List<TheoryModule>> loadTheory() async {
    if (_theory != null) return _theory!;
    final raw = await rootBundle.loadString('assets/data/theory.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded['modules'] as List<dynamic>;
    _theory = list
        .map((e) => TheoryModule.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    return _theory!;
  }

  Future<HandbookData> loadHandbook() async {
    if (_handbook != null) return _handbook!;
    final raw = await rootBundle.loadString('assets/data/handbook.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _handbook = HandbookData.fromJson(decoded);
    return _handbook!;
  }
}
