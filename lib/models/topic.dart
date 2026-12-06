import 'package:material_ui/material_ui.dart';

/// Core robotics olympiad topic taxonomy prioritized by empirical frequency
/// in Saint Petersburg and All-Russian Olympiad (2021-2026) sets.
enum TopicId {
  mechanics,
  mobileRobotics,
  electronics,
  arduinoMcu,
  sensors,
  algorithmsCpp,
  controlTheory,
  advancedSystems;

  String get jsonKey => switch (this) {
    TopicId.mechanics => 'mechanics',
    TopicId.mobileRobotics => 'mobile_robotics',
    TopicId.electronics => 'electronics',
    TopicId.arduinoMcu => 'arduino_mcu',
    TopicId.sensors => 'sensors',
    TopicId.algorithmsCpp => 'algorithms_cpp',
    TopicId.controlTheory => 'control_theory',
    TopicId.advancedSystems => 'advanced_systems',
  };

  String get titleRu => switch (this) {
    TopicId.mechanics => 'Механика и передачи',
    TopicId.mobileRobotics => 'Мобильная робототехника',
    TopicId.electronics => 'Электротехника и цепи',
    TopicId.arduinoMcu => 'Arduino и микроконтроллеры',
    TopicId.sensors => 'Датчики и фильтрация',
    TopicId.algorithmsCpp => 'Алгоритмы и C++',
    TopicId.controlTheory => 'Теория управления (ПИД)',
    TopicId.advancedSystems => 'Манипуляторы, БПЛА и АКБ',
  };

  String get shortTitleRu => switch (this) {
    TopicId.mechanics => 'Механика',
    TopicId.mobileRobotics => 'Мобильные роботы',
    TopicId.electronics => 'Электротехника',
    TopicId.arduinoMcu => 'Arduino / МК',
    TopicId.sensors => 'Датчики',
    TopicId.algorithmsCpp => 'Алгоритмы и C++',
    TopicId.controlTheory => 'ПИД и ТАУ',
    TopicId.advancedSystems => 'БПЛА / Манипуляторы',
  };

  /// Frequency percentage observed across analyzed 2021-2026 sets.
  int get olympiadFrequencyPct => switch (this) {
    TopicId.mechanics => 89,
    TopicId.mobileRobotics => 89,
    TopicId.electronics => 78,
    TopicId.arduinoMcu => 100, // 100% in SPb sets!
    TopicId.sensors => 67,
    TopicId.algorithmsCpp => 67,
    TopicId.controlTheory => 22,
    TopicId.advancedSystems => 40,
  };

  IconData get icon => switch (this) {
    TopicId.mechanics => Icons.settings_suggest_outlined,
    TopicId.mobileRobotics => Icons.precision_manufacturing_outlined,
    TopicId.electronics => Icons.electrical_services_outlined,
    TopicId.arduinoMcu => Icons.memory_outlined,
    TopicId.sensors => Icons.sensors_outlined,
    TopicId.algorithmsCpp => Icons.code_outlined,
    TopicId.controlTheory => Icons.tune_outlined,
    TopicId.advancedSystems => Icons.flight_takeoff_outlined,
  };

  static TopicId fromJson(String key) => TopicId.values.firstWhere(
    (e) => e.jsonKey == key,
    orElse: () => TopicId.mechanics,
  );
}

enum DifficultyLevel {
  basic,
  district,
  hard,
  olympiadPlus;

  String get jsonKey => switch (this) {
    DifficultyLevel.basic => 'basic',
    DifficultyLevel.district => 'district',
    DifficultyLevel.hard => 'hard',
    DifficultyLevel.olympiadPlus => 'olympiad_plus',
  };

  String get titleRu => switch (this) {
    DifficultyLevel.basic => 'Базовый',
    DifficultyLevel.district => 'Районный этап',
    DifficultyLevel.hard => 'Сложный',
    DifficultyLevel.olympiadPlus => 'РЭ / ЗЭ (повышенный)',
  };

  Color badgeColor(ColorScheme scheme) => switch (this) {
    DifficultyLevel.basic => const Color(0xFF10B981),
    DifficultyLevel.district => scheme.primary,
    DifficultyLevel.hard => const Color(0xFFF59E0B),
    DifficultyLevel.olympiadPlus => const Color(0xFFEF4444),
  };

  static DifficultyLevel fromJson(String key) => DifficultyLevel.values.firstWhere(
    (e) => e.jsonKey == key,
    orElse: () => DifficultyLevel.district,
  );
}
