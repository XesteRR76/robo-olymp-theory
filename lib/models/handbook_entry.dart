class FormulaEntry {
  final String name;
  final String latex;
  final String example;

  const FormulaEntry({
    required this.name,
    required this.latex,
    required this.example,
  });

  factory FormulaEntry.fromJson(Map<String, dynamic> json) => FormulaEntry(
    name: json['name'] as String,
    latex: json['latex'] as String,
    example: json['example'] as String,
  );
}

class FormulaGroup {
  final String id;
  final String title;
  final List<FormulaEntry> items;

  const FormulaGroup({
    required this.id,
    required this.title,
    required this.items,
  });

  factory FormulaGroup.fromJson(Map<String, dynamic> json) => FormulaGroup(
    id: json['id'] as String,
    title: json['title'] as String,
    items: (json['items'] as List<dynamic>)
        .map((e) => FormulaEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class UnitConversionRow {
  final String quantity;
  final String from;
  final String to;

  const UnitConversionRow({
    required this.quantity,
    required this.from,
    required this.to,
  });

  factory UnitConversionRow.fromJson(Map<String, dynamic> json) =>
      UnitConversionRow(
        quantity: json['quantity'] as String,
        from: json['from'] as String,
        to: json['to'] as String,
      );
}

class ArduinoApiEntry {
  final String fn;
  final String desc;

  const ArduinoApiEntry({required this.fn, required this.desc});

  factory ArduinoApiEntry.fromJson(Map<String, dynamic> json) =>
      ArduinoApiEntry(fn: json['fn'] as String, desc: json['desc'] as String);
}

class SensorSpecEntry {
  final String sensor;
  final String principle;
  final String iface;
  final String range;

  const SensorSpecEntry({
    required this.sensor,
    required this.principle,
    required this.iface,
    required this.range,
  });

  factory SensorSpecEntry.fromJson(Map<String, dynamic> json) =>
      SensorSpecEntry(
        sensor: json['sensor'] as String,
        principle: json['principle'] as String,
        iface: json['interface'] as String,
        range: json['range'] as String,
      );
}

class LogicGateEntry {
  final String gate;
  final String expr;
  final String table;

  const LogicGateEntry({
    required this.gate,
    required this.expr,
    required this.table,
  });

  factory LogicGateEntry.fromJson(Map<String, dynamic> json) => LogicGateEntry(
    gate: json['gate'] as String,
    expr: json['expr'] as String,
    table: json['table'] as String,
  );
}

class HardwarePinoutSpec {
  final String id;
  final String title;
  final List<String> specs;

  const HardwarePinoutSpec({
    required this.id,
    required this.title,
    required this.specs,
  });

  factory HardwarePinoutSpec.fromJson(Map<String, dynamic> json) =>
      HardwarePinoutSpec(
        id: json['id'] as String,
        title: json['title'] as String,
        specs: (json['specs'] as List<dynamic>).map((e) => e.toString()).toList(),
      );
}

class HandbookData {
  final List<FormulaGroup> formulaGroups;
  final List<UnitConversionRow> unitConversions;
  final List<ArduinoApiEntry> arduinoApi;
  final List<SensorSpecEntry> sensorsTable;
  final List<LogicGateEntry> logicGates;
  final List<HardwarePinoutSpec> hardwarePinouts;

  const HandbookData({
    required this.formulaGroups,
    required this.unitConversions,
    required this.arduinoApi,
    required this.sensorsTable,
    required this.logicGates,
    required this.hardwarePinouts,
  });

  factory HandbookData.fromJson(Map<String, dynamic> json) => HandbookData(
    formulaGroups: (json['formulaGroups'] as List<dynamic>)
        .map((e) => FormulaGroup.fromJson(e as Map<String, dynamic>))
        .toList(),
    unitConversions: (json['unitConversions'] as List<dynamic>)
        .map((e) => UnitConversionRow.fromJson(e as Map<String, dynamic>))
        .toList(),
    arduinoApi: (json['arduinoApi'] as List<dynamic>)
        .map((e) => ArduinoApiEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    sensorsTable: (json['sensorsTable'] as List<dynamic>)
        .map((e) => SensorSpecEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    logicGates: (json['logicGates'] as List<dynamic>)
        .map((e) => LogicGateEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    hardwarePinouts: (json['hardwarePinouts'] as List<dynamic>)
        .map((e) => HardwarePinoutSpec.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
