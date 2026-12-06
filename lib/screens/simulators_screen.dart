import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../services/simulation_engines.dart';

class SimulatorsScreen extends StatefulWidget {
  const SimulatorsScreen({super.key});

  @override
  State<SimulatorsScreen> createState() => _SimulatorsScreenState();
}

class _SimulatorsScreenState extends State<SimulatorsScreen> {
  int _selectedIdx = 0;

  static const _titles = [
    ('Цепи (МНА)', Icons.electrical_services_outlined),
    ('Делитель и АЦП', Icons.tune_outlined),
    ('ШИМ (PWM)', Icons.waves_outlined),
    ('Логика (вентили)', Icons.account_tree_outlined),
    ('Шестерни / редуктор', Icons.settings_outlined),
    ('Дифф. робот', Icons.route_outlined),
    ('Энкодеры', Icons.track_changes_outlined),
    ('Ультразвук HC-SR04', Icons.radar_outlined),
    ('ПД / ПИД на линии', Icons.timeline_outlined),
    ('Аккумуляторы S×P', Icons.battery_charging_full_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _titles.asMap().entries.map((entry) {
                final idx = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(item.$2, size: 18),
                    label: Text('${idx + 1}. ${item.$1}'),
                    selected: _selectedIdx == idx,
                    onSelected: (_) => setState(() => _selectedIdx = idx),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: _buildActiveSimulator(_selectedIdx),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveSimulator(int idx) => switch (idx) {
    0 => const _CircuitSimView(),
    1 => const _DividerSimView(),
    2 => const _PwmSimView(),
    3 => const _LogicSimView(),
    4 => const _GearSimView(),
    5 => const _DiffDriveSimView(),
    6 => const _EncoderSimView(),
    7 => const _UltrasonicSimView(),
    8 => const _PidSimView(),
    _ => const _BatterySimView(),
  };
}

class _SimLayout extends StatelessWidget {
  final Widget canvas;
  final Widget controls;

  const _SimLayout({required this.canvas, required this.controls});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, c) {
        if (c.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: canvas),
              const SizedBox(width: 14),
              Expanded(flex: 5, child: controls),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            canvas,
            const SizedBox(height: 12),
            controls,
          ],
        );
      },
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label)),
            Text(valueText, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Electric Circuits Simulator (MNA + Virtual Multimeter)
// ---------------------------------------------------------------------------
class _CircuitSimView extends StatefulWidget {
  const _CircuitSimView();

  @override
  State<_CircuitSimView> createState() => _CircuitSimViewState();
}

class _CircuitSimViewState extends State<_CircuitSimView> {
  CircuitTopology _topology = CircuitTopology.mixed;
  double _voltage = 12.0;
  double _rInt = 0.5;
  double _r1 = 100.0;
  double _r2 = 200.0;
  double _r3 = 200.0;
  double _r4 = 150.0;
  double _rBridge = 220.0;
  int _probeIdx = 1; // Selected branch index for virtual multimeter

  @override
  Widget build(BuildContext context) {
    final res = CircuitSolver.simulateTopology(
      topology: _topology,
      voltage: _voltage,
      rInternal: _rInt,
      r1: _r1,
      r2: _r2,
      r3: _r3,
      r4: _r4,
      rBridge: _rBridge,
    );
    final scheme = Theme.of(context).colorScheme;
    final probeIdx = _probeIdx.clamp(0, res.branches.length - 1);
    final probe = res.branches[probeIdx];

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Узловой анализ цепей (МНА) + виртуальный мультиметр',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 250,
                width: double.infinity,
                child: CustomPaint(
                  painter: _CircuitMnaPainter(
                    topology: _topology,
                    res: res,
                    highlightedBranch: probeIdx,
                    scheme: scheme,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.speed, color: scheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Мультиметр на участке ${probe.label}:',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        Text('U = ${probe.voltageDropV.toStringAsFixed(2)} В'),
                        Text(
                            'I = ${(probe.currentA * 1000).toStringAsFixed(1)} мА'),
                        Text('P = ${probe.powerW.toStringAsFixed(3)} Вт'),
                        Text(
                            'Rэкв = ${res.equivalentResistance.toStringAsFixed(1)} Ом'),
                        Text(
                            'Iобщ = ${(res.totalCurrentA * 1000).toStringAsFixed(1)} мА'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 18,
                  columns: const [
                    DataColumn(label: Text('Ветвь')),
                    DataColumn(label: Text('R (Ом)')),
                    DataColumn(label: Text('ΔU (В)')),
                    DataColumn(label: Text('I (мА)')),
                    DataColumn(label: Text('P (Вт)')),
                  ],
                  rows: res.branches.asMap().entries.map((e) {
                    return DataRow(
                      selected: e.key == probeIdx,
                      onSelectChanged: (_) =>
                          setState(() => _probeIdx = e.key),
                      cells: [
                        DataCell(Text(e.value.label)),
                        DataCell(Text(e.value.resistance.toStringAsFixed(1))),
                        DataCell(Text(e.value.voltageDropV.toStringAsFixed(2))),
                        DataCell(Text(
                            (e.value.currentA * 1000).toStringAsFixed(1))),
                        DataCell(Text(e.value.powerW.toStringAsFixed(3))),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Схема соединения',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Последоват.'),
                    selected: _topology == CircuitTopology.series,
                    onSelected: (_) =>
                        setState(() => _topology = CircuitTopology.series),
                  ),
                  ChoiceChip(
                    label: const Text('Параллельн.'),
                    selected: _topology == CircuitTopology.parallel,
                    onSelected: (_) =>
                        setState(() => _topology = CircuitTopology.parallel),
                  ),
                  ChoiceChip(
                    label: const Text('Смешанная'),
                    selected: _topology == CircuitTopology.mixed,
                    onSelected: (_) =>
                        setState(() => _topology = CircuitTopology.mixed),
                  ),
                  ChoiceChip(
                    label: const Text('Мост (МНА)'),
                    selected: _topology == CircuitTopology.bridge,
                    onSelected: (_) =>
                        setState(() => _topology = CircuitTopology.bridge),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _SliderRow(
                label: 'ЭДС источника (U)',
                valueText: '${_voltage.toStringAsFixed(1)} В',
                value: _voltage,
                min: 1.5,
                max: 24.0,
                divisions: 45,
                onChanged: (v) => setState(() => _voltage = v),
              ),
              _SliderRow(
                label: 'Внутр. сопротивление (r)',
                valueText: '${_rInt.toStringAsFixed(1)} Ом',
                value: _rInt,
                min: 0.1,
                max: 10.0,
                divisions: 99,
                onChanged: (v) => setState(() => _rInt = v),
              ),
              _SliderRow(
                label: 'R1',
                valueText: '${_r1.round()} Ом',
                value: _r1,
                min: 10,
                max: 1000,
                divisions: 99,
                onChanged: (v) => setState(() => _r1 = v),
              ),
              _SliderRow(
                label: 'R2',
                valueText: '${_r2.round()} Ом',
                value: _r2,
                min: 10,
                max: 1000,
                divisions: 99,
                onChanged: (v) => setState(() => _r2 = v),
              ),
              _SliderRow(
                label: 'R3',
                valueText: '${_r3.round()} Ом',
                value: _r3,
                min: 10,
                max: 1000,
                divisions: 99,
                onChanged: (v) => setState(() => _r3 = v),
              ),
              if (_topology == CircuitTopology.bridge) ...[
                _SliderRow(
                  label: 'R4 (плечо CD)',
                  valueText: '${_r4.round()} Ом',
                  value: _r4,
                  min: 10,
                  max: 1000,
                  divisions: 99,
                  onChanged: (v) => setState(() => _r4 = v),
                ),
                _SliderRow(
                  label: 'Rмост (BC)',
                  valueText: '${_rBridge.round()} Ом',
                  value: _rBridge,
                  min: 10,
                  max: 1000,
                  divisions: 99,
                  onChanged: (v) => setState(() => _rBridge = v),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CircuitMnaPainter extends CustomPainter {
  final CircuitTopology topology;
  final CircuitSimResult res;
  final int highlightedBranch;
  final ColorScheme scheme;

  _CircuitMnaPainter({
    required this.topology,
    required this.res,
    required this.highlightedBranch,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Paint()
      ..color = scheme.onSurface
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    final arrow = Paint()
      ..color = scheme.primary
      ..strokeWidth = 2.0;

    final w = size.width;
    final h = size.height;

    void drawRes(Offset a, Offset b, String label, double currentA, bool hi) {
      final boxPaint = Paint()
        ..color = hi ? scheme.primaryContainer : scheme.surfaceContainerHighest
        ..style = PaintingStyle.fill;
      final borderPaint = Paint()
        ..color = hi ? scheme.primary : scheme.onSurface
        ..strokeWidth = hi ? 2.6 : 1.8
        ..style = PaintingStyle.stroke;
      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      canvas.drawLine(a, b, wire);
      final rect = Rect.fromCenter(center: mid, width: 62, height: 22);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          boxPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(4)),
          borderPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '$label\n${(currentA * 1000).toStringAsFixed(0)} мА',
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy - tp.height / 2));

      // Current direction tick near b
      final dir = (b - a);
      final len = dir.distance;
      if (len > 40) {
        final u = dir / len * (currentA >= 0 ? 1.0 : -1.0);
        final tip = mid + u * 44;
        final back = tip - u * 8;
        final perp = Offset(-u.dy, u.dx) * 4;
        canvas.drawLine(back + perp, tip, arrow);
        canvas.drawLine(back - perp, tip, arrow);
      }
    }

    // Left battery rail
    final batTop = Offset(40, 45);
    final batBot = Offset(40, h - 35);
    canvas.drawLine(batTop, Offset(40, h / 2 - 12), wire);
    canvas.drawLine(Offset(40, h / 2 + 12), batBot, wire);
    canvas.drawLine(Offset(25, h / 2 - 12), Offset(55, h / 2 - 12), wire);
    canvas.drawLine(Offset(32, h / 2 + 12), Offset(48, h / 2 + 12), wire);

    final bList = res.branches;
    if (topology == CircuitTopology.series) {
      canvas.drawLine(batTop, Offset(w - 40, 45), wire);
      canvas.drawLine(batBot, Offset(w - 40, h - 35), wire);
      drawRes(batTop, Offset(w * 0.38, 45), 'R1', bList[1].currentA, highlightedBranch == 1);
      drawRes(Offset(w * 0.38, 45), Offset(w * 0.72, 45), 'R2', bList[2].currentA, highlightedBranch == 2);
      drawRes(Offset(w - 40, 45), Offset(w - 40, h - 35), 'R3', bList[3].currentA, highlightedBranch == 3);
    } else if (topology == CircuitTopology.parallel) {
      canvas.drawLine(batTop, Offset(w - 50, 45), wire);
      canvas.drawLine(batBot, Offset(w - 50, h - 35), wire);
      drawRes(Offset(w * 0.35, 45), Offset(w * 0.35, h - 35), 'R1', bList[1].currentA, highlightedBranch == 1);
      drawRes(Offset(w * 0.60, 45), Offset(w * 0.60, h - 35), 'R2', bList[2].currentA, highlightedBranch == 2);
      drawRes(Offset(w * 0.85, 45), Offset(w * 0.85, h - 35), 'R3', bList[3].currentA, highlightedBranch == 3);
    } else if (topology == CircuitTopology.mixed) {
      drawRes(batTop, Offset(w * 0.45, 45), 'R1', bList[1].currentA, highlightedBranch == 1);
      canvas.drawLine(Offset(w * 0.45, 45), Offset(w - 55, 45), wire);
      canvas.drawLine(batBot, Offset(w - 55, h - 35), wire);
      drawRes(Offset(w * 0.52, 45), Offset(w * 0.52, h - 35), 'R2', bList[2].currentA, highlightedBranch == 2);
      drawRes(Offset(w * 0.82, 45), Offset(w * 0.82, h - 35), 'R3', bList[3].currentA, highlightedBranch == 3);
    } else {
      // Bridge
      final aPt = Offset(w * 0.55, 32);
      final bPt = Offset(w * 0.30, h / 2);
      final cPt = Offset(w * 0.80, h / 2);
      final dPt = Offset(w * 0.55, h - 30);
      canvas.drawLine(batTop, Offset(aPt.dx, 45), wire);
      canvas.drawLine(Offset(aPt.dx, 45), aPt, wire);
      canvas.drawLine(batBot, Offset(dPt.dx, h - 35), wire);
      canvas.drawLine(Offset(dPt.dx, h - 35), dPt, wire);
      drawRes(aPt, bPt, 'R1', bList[1].currentA, highlightedBranch == 1);
      drawRes(aPt, cPt, 'R2', bList[2].currentA, highlightedBranch == 2);
      drawRes(bPt, cPt, 'Rмост', bList[3].currentA, highlightedBranch == 3);
      drawRes(bPt, dPt, 'R3', bList[4].currentA, highlightedBranch == 4);
      drawRes(cPt, dPt, 'R4', bList[5].currentA, highlightedBranch == 5);
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitMnaPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 2. Voltage Divider + Arduino ADC
// ---------------------------------------------------------------------------
class _DividerSimView extends StatefulWidget {
  const _DividerSimView();

  @override
  State<_DividerSimView> createState() => _DividerSimViewState();
}

class _DividerSimViewState extends State<_DividerSimView> {
  double _vIn = 9.0;
  double _r1 = 1000.0;
  double _r2 = 1000.0;
  bool _adcOn = true;
  int _bits = 10;

  @override
  Widget build(BuildContext context) {
    final res = DividerSimulator.compute(
      vIn: _vIn,
      r1Ohm: _r1,
      r2Ohm: _r2,
      adcConnected: _adcOn,
      vRef: 5.0,
      adcBits: _bits,
    );
    final scheme = Theme.of(context).colorScheme;
    final overVolt = res.vOut > 5.0;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Делитель напряжения + вход АЦП Arduino',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 240,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DividerPainter(
                    vIn: _vIn,
                    r1: _r1,
                    r2: _r2,
                    vOut: res.vOut,
                    adcVal: res.adcValue,
                    adcOn: _adcOn,
                    scheme: scheme,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (overVolt && _adcOn)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'ОПАСНО для пина Arduino Uno (5 В): Uout = ${res.vOut.toStringAsFixed(2)} В > Vref! Значение АЦП зашкалило (${res.maxAdcCode}).',
                    style: TextStyle(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  Chip(label: Text('Uout = ${res.vOut.toStringAsFixed(2)} В')),
                  Chip(label: Text('I = ${res.currentMa.toStringAsFixed(2)} мА')),
                  if (_adcOn)
                    Chip(
                      label: Text(
                          'analogRead() = ${res.adcValue} / ${res.maxAdcCode}'),
                    ),
                  Chip(
                    label: Text(
                        'Шаг АЦП = ${res.quantizationStepMv.toStringAsFixed(2)} мВ'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Входное напряжение (Vin)',
                valueText: '${_vIn.toStringAsFixed(1)} В',
                value: _vIn,
                min: 1.0,
                max: 20.0,
                divisions: 38,
                onChanged: (v) => setState(() => _vIn = v),
              ),
              _SliderRow(
                label: 'Верхний резистор (R1)',
                valueText: '${_r1.round()} Ом',
                value: _r1,
                min: 100,
                max: 10000,
                divisions: 99,
                onChanged: (v) => setState(() => _r1 = v),
              ),
              _SliderRow(
                label: 'Нижний резистор (R2)',
                valueText: '${_r2.round()} Ом',
                value: _r2,
                min: 100,
                max: 10000,
                divisions: 99,
                onChanged: (v) => setState(() => _r2 = v),
              ),
              SwitchListTile(
                title: const Text('Подключить виртуальный АЦП (Vref = 5 В)'),
                value: _adcOn,
                onChanged: (v) => setState(() => _adcOn = v),
              ),
              if (_adcOn)
                Row(
                  children: [
                    const Text('Разрядность АЦП: '),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('10 бит (Uno)'),
                      selected: _bits == 10,
                      onSelected: (_) => setState(() => _bits = 10),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('12 бит (RP2040/Due)'),
                      selected: _bits == 12,
                      onSelected: (_) => setState(() => _bits = 12),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DividerPainter extends CustomPainter {
  final double vIn, r1, r2, vOut;
  final int adcVal;
  final bool adcOn;
  final ColorScheme scheme;

  _DividerPainter({
    required this.vIn,
    required this.r1,
    required this.r2,
    required this.vOut,
    required this.adcVal,
    required this.adcOn,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Paint()
      ..color = scheme.onSurface
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;

    final cx = size.width * 0.36;
    canvas.drawLine(Offset(cx, 25), Offset(cx, size.height - 25), wire);
    canvas.drawLine(Offset(cx - 25, size.height - 25),
        Offset(cx + 25, size.height - 25), wire);

    void drawLabel(Offset pos, String txt, Color c) {
      final tp = TextPainter(
        text: TextSpan(
          text: txt,
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos);
    }

    void drawResBox(double cy, String txt) {
      final r = Rect.fromCenter(center: Offset(cx, cy), width: 32, height: 52);
      canvas.drawRect(
          r, Paint()..color = scheme.surfaceContainerHighest);
      canvas.drawRect(r, wire);
      drawLabel(Offset(cx + 24, cy - 8), txt, scheme.onSurface);
    }

    drawLabel(Offset(cx - 28, 8), 'Vin = ${vIn.toStringAsFixed(1)} В', scheme.primary);
    drawResBox(size.height * 0.30, 'R1 = ${r1.round()} Ом');
    drawResBox(size.height * 0.72, 'R2 = ${r2.round()} Ом');

    final midY = size.height * 0.51;
    canvas.drawLine(Offset(cx, midY), Offset(size.width * 0.72, midY), wire);
    canvas.drawCircle(Offset(cx, midY), 4, Paint()..color = scheme.primary);

    final outBox = Rect.fromLTWH(size.width * 0.72, midY - 28, 120, 56);
    canvas.drawRRect(
      RRect.fromRectAndRadius(outBox, const Radius.circular(8)),
      Paint()..color = scheme.primaryContainer,
    );
    drawLabel(
      Offset(outBox.left + 8, outBox.top + 8),
      'Uout: ${vOut.toStringAsFixed(2)} В\n${adcOn ? "ADC: $adcVal" : "Вольтметр"}',
      scheme.onPrimaryContainer,
    );
  }

  @override
  bool shouldRepaint(covariant _DividerPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 3. PWM Simulator
// ---------------------------------------------------------------------------
class _PwmSimView extends StatefulWidget {
  const _PwmSimView();

  @override
  State<_PwmSimView> createState() => _PwmSimViewState();
}

class _PwmSimViewState extends State<_PwmSimView> {
  double _freqHz = 490.0;
  int _analogVal = 128;
  double _vcc = 5.0;

  @override
  Widget build(BuildContext context) {
    final res = PwmSimulator.compute(
      freqHz: _freqHz,
      analogWriteVal: _analogVal,
      vcc: _vcc,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Осциллограф ШИМ (PWM) и отличие от истинного ЦАП',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                width: double.infinity,
                child: CustomPaint(
                  painter: _PwmWavePainter(
                    duty: res.dutyFraction,
                    vcc: _vcc,
                    avg: res.avgVoltage,
                    scheme: scheme,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(label: Text('T = ${res.periodMs.toStringAsFixed(2)} мс')),
                  Chip(label: Text('Коэфф. зап. D = ${res.dutyPct.toStringAsFixed(1)}%')),
                  Chip(
                    label: Text(
                      'Скважность S = ${res.squazhnost.isInfinite ? "∞" : res.squazhnost.toStringAsFixed(2)}',
                    ),
                  ),
                  Chip(label: Text('Uср = ${res.avgVoltage.toStringAsFixed(2)} В')),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'На осциллограмме видно: ШИМ не снижает амплитуду (она всегда 0 или ${_vcc.toStringAsFixed(1)} В), а меняет долю времени HIGH (t_imp = ${res.highUs.toStringAsFixed(0)} мкс). Без RC-фильтра это прямоугольный импульс, в отличие от гладкого ЦАП.',
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'analogWrite(pin, val)',
                valueText: '$_analogVal / 255',
                value: _analogVal.toDouble(),
                min: 0,
                max: 255,
                divisions: 255,
                onChanged: (v) => setState(() => _analogVal = v.round()),
              ),
              _SliderRow(
                label: 'Частота ШИМ (f)',
                valueText: '${_freqHz.round()} Гц',
                value: _freqHz,
                min: 50,
                max: 2000,
                divisions: 39,
                onChanged: (v) => setState(() => _freqHz = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Uno D9 (490 Гц)'),
                    onPressed: () => setState(() => _freqHz = 490),
                  ),
                  ActionChip(
                    label: const Text('Uno D5 (980 Гц)'),
                    onPressed: () => setState(() => _freqHz = 980),
                  ),
                  ActionChip(
                    label: const Text('3.3 В логика'),
                    onPressed: () => setState(() => _vcc = 3.3),
                  ),
                  ActionChip(
                    label: const Text('5.0 В логика'),
                    onPressed: () => setState(() => _vcc = 5.0),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PwmWavePainter extends CustomPainter {
  final double duty, vcc, avg;
  final ColorScheme scheme;

  _PwmWavePainter({
    required this.duty,
    required this.vcc,
    required this.avg,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..color = scheme.primary
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;

    final avgPaint = Paint()
      ..color = const Color(0xFF10B981)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final topY = 26.0;
    final botY = size.height - 26.0;
    final left = 20.0;
    final periodW = (size.width - 40.0) / 3.0;

    final path = Path()..moveTo(left, botY);
    for (var i = 0; i < 3; i++) {
      final sx = left + i * periodW;
      final highW = periodW * duty;
      if (duty > 0) {
        path.lineTo(sx, topY);
        path.lineTo(sx + highW, topY);
        if (duty < 1) {
          path.lineTo(sx + highW, botY);
        }
      }
      path.lineTo(sx + periodW, botY);
    }
    canvas.drawPath(path, wavePaint);

    final avgY = botY - (botY - topY) * duty;
    for (var x = left; x < size.width - 20; x += 12) {
      canvas.drawLine(Offset(x, avgY), Offset(math.min(x + 6, size.width - 20), avgY), avgPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PwmWavePainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 4. Logic Circuit Simulator + Missing Gate Challenge
// ---------------------------------------------------------------------------
class _LogicSimView extends StatefulWidget {
  const _LogicSimView();

  @override
  State<_LogicSimView> createState() => _LogicSimViewState();
}

class _LogicSimViewState extends State<_LogicSimView> {
  LogicGateType _gate1 = LogicGateType.and;
  LogicGateType _gate2 = LogicGateType.xor;
  bool _a = true;
  bool _b = false;
  bool _c = true;
  bool _challengeMode = false;
  LogicGateType _hiddenGate = LogicGateType.nand;
  String? _challengeMsg;

  void _newChallenge() {
    final idx = math.Random().nextInt(LogicGateType.values.length);
    setState(() {
      _challengeMode = true;
      _hiddenGate = LogicGateType.values[idx];
      _challengeMsg = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final effectiveG2 = _challengeMode ? _hiddenGate : _gate2;
    final rows = LogicCircuitSimulator.buildTruthTable(
      gate1: _gate1,
      gate2: effectiveG2,
      cInput: _c,
    );
    final curMid = _gate1.eval(_a, _b);
    final curOut = effectiveG2.eval(curMid, _c);
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _challengeMode
                    ? 'Испытание: восстановите скрытый вентиль №2 по таблице истинности'
                    : 'Комбинационная логическая схема: G2(G1(A, B), C)',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                      label: Text('A = ${_a ? 1 : 0}'),
                      selected: _a,
                      onSelected: (v) => setState(() => _a = v),
                    ),
                    FilterChip(
                      label: Text('B = ${_b ? 1 : 0}'),
                      selected: _b,
                      onSelected: (v) => setState(() => _b = v),
                    ),
                    FilterChip(
                      label: Text('C = ${_c ? 1 : 0}'),
                      selected: _c,
                      onSelected: (v) => setState(() => _c = v),
                    ),
                    const Icon(Icons.arrow_forward),
                    Chip(
                      label: Text('Mid = ${curMid ? 1 : 0}'),
                    ),
                    Chip(
                      backgroundColor: curOut
                          ? const Color(0xFF10B981).withValues(alpha: 0.2)
                          : null,
                      label: Text(
                        'Выход Q = ${curOut ? 1 : 0}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              DataTable(
                columns: const [
                  DataColumn(label: Text('A')),
                  DataColumn(label: Text('B')),
                  DataColumn(label: Text('G1(A,B)')),
                  DataColumn(label: Text('C')),
                  DataColumn(label: Text('Выход Q')),
                ],
                rows: rows
                    .map(
                      (r) => DataRow(
                        selected: r.a == _a && r.b == _b,
                        cells: [
                          DataCell(Text(r.a ? '1' : '0')),
                          DataCell(Text(r.b ? '1' : '0')),
                          DataCell(Text(r.mid ? '1' : '0')),
                          DataCell(Text(_c ? '1' : '0')),
                          DataCell(Text(
                            r.out ? '1' : '0',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          )),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<LogicGateType>(
                initialValue: _gate1,
                decoration: const InputDecoration(labelText: 'Вентиль №1 (входы A, B)'),
                items: LogicGateType.values
                    .map((g) => DropdownMenuItem(value: g, child: Text(g.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _gate1 = v);
                },
              ),
              const SizedBox(height: 12),
              if (!_challengeMode)
                DropdownButtonFormField<LogicGateType>(
                  initialValue: _gate2,
                  decoration: const InputDecoration(
                      labelText: 'Вентиль №2 (входы Mid, C)'),
                  items: LogicGateType.values
                      .map((g) =>
                          DropdownMenuItem(value: g, child: Text(g.label)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _gate2 = v);
                  },
                )
              else ...[
                const Text('Выберите, какой вентиль скрыт на позиции №2:',
                    style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: LogicGateType.values.map((g) {
                    return ActionChip(
                      label: Text(g.label),
                      onPressed: () {
                        setState(() {
                          if (g == _hiddenGate) {
                            _challengeMsg = 'Верно! Скрыт был вентиль ${g.label}.';
                            _challengeMode = false;
                            _gate2 = g;
                          } else {
                            _challengeMsg =
                                'Неверно — проверьте таблицу истинности слева и переключите C.';
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                if (_challengeMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(_challengeMsg!,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _newChallenge,
                    icon: const Icon(Icons.quiz_outlined),
                    label: const Text('Режим «Угадай вентиль»'),
                  ),
                  if (_challengeMode)
                    TextButton(
                      onPressed: () => setState(() => _challengeMode = false),
                      child: const Text('Выйти из режима'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Gears & Gearbox Simulator (Animated)
// ---------------------------------------------------------------------------
class _GearSimView extends StatefulWidget {
  const _GearSimView();

  @override
  State<_GearSimView> createState() => _GearSimViewState();
}

class _GearSimViewState extends State<_GearSimView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  int _z1 = 12;
  int _z2 = 36;
  int _z3 = 16;
  int _z4 = 48;
  bool _twoStages = true;
  double _inRpm = 120.0;
  double _inTorque = 0.5;
  double _eta = 85.0;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..repeat();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = GearTrainSimulator.compute(
      z1: _z1,
      z2: _z2,
      z3: _z3,
      z4: _z4,
      twoStages: _twoStages,
      inputRpm: _inRpm,
      inputTorqueNm: _inTorque,
      efficiencyPct: _eta,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Шестерёнчатый редуктор и передаточное отношение',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _anim,
                  builder: (_, _) => CustomPaint(
                    painter: _GearPainter(
                      t: _anim.value * 60.0,
                      z1: _z1,
                      z2: _z2,
                      z3: _z3,
                      z4: _z4,
                      twoStages: _twoStages,
                      inRpm: _inRpm,
                      scheme: scheme,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(label: Text('i = ${res.totalRatio.toStringAsFixed(2)}')),
                  Chip(
                      label:
                          Text('n_вых = ${res.outputRpm.toStringAsFixed(1)} RPM')),
                  Chip(
                      label: Text(
                          'ω_вых = ${res.outputOmegaRadS.toStringAsFixed(2)} рад/с')),
                  Chip(
                      label: Text(
                          'M_вых = ${res.outputTorqueNm.toStringAsFixed(2)} Н·м')),
                  Chip(
                    label: Text(
                      res.sameDirection
                          ? 'Вращение совпадает'
                          : 'Вращение обратное',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                title: const Text('Двухступенчатый редуктор'),
                value: _twoStages,
                onChanged: (v) => setState(() => _twoStages = v),
              ),
              _SliderRow(
                label: 'Z1 (ведущая 1)',
                valueText: '$_z1 зуб.',
                value: _z1.toDouble(),
                min: 8,
                max: 40,
                divisions: 32,
                onChanged: (v) => setState(() => _z1 = v.round()),
              ),
              _SliderRow(
                label: 'Z2 (ведомая 1)',
                valueText: '$_z2 зуб.',
                value: _z2.toDouble(),
                min: 12,
                max: 60,
                divisions: 48,
                onChanged: (v) => setState(() => _z2 = v.round()),
              ),
              if (_twoStages) ...[
                _SliderRow(
                  label: 'Z3 (ведущая 2)',
                  valueText: '$_z3 зуб.',
                  value: _z3.toDouble(),
                  min: 8,
                  max: 40,
                  divisions: 32,
                  onChanged: (v) => setState(() => _z3 = v.round()),
                ),
                _SliderRow(
                  label: 'Z4 (выходная)',
                  valueText: '$_z4 зуб.',
                  value: _z4.toDouble(),
                  min: 12,
                  max: 60,
                  divisions: 48,
                  onChanged: (v) => setState(() => _z4 = v.round()),
                ),
              ],
              _SliderRow(
                label: 'Входная частота (n_вх)',
                valueText: '${_inRpm.round()} RPM',
                value: _inRpm,
                min: 20,
                max: 300,
                divisions: 28,
                onChanged: (v) => setState(() => _inRpm = v),
              ),
              _SliderRow(
                label: 'Входной момент (M_вх)',
                valueText: '${_inTorque.toStringAsFixed(2)} Н·м',
                value: _inTorque,
                min: 0.1,
                max: 5.0,
                divisions: 49,
                onChanged: (v) => setState(() => _inTorque = v),
              ),
              _SliderRow(
                label: 'КПД редуктора (η)',
                valueText: '${_eta.round()}%',
                value: _eta,
                min: 50,
                max: 100,
                divisions: 50,
                onChanged: (v) => setState(() => _eta = v),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GearPainter extends CustomPainter {
  final double t;
  final int z1, z2, z3, z4;
  final bool twoStages;
  final double inRpm;
  final ColorScheme scheme;

  _GearPainter({
    required this.t,
    required this.z1,
    required this.z2,
    required this.z3,
    required this.z4,
    required this.twoStages,
    required this.inRpm,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height * 0.5;
    final r1 = 22.0 + z1 * 0.65;
    final r2 = 22.0 + z2 * 0.65;
    final omega1 = (inRpm / 60.0) * 2 * math.pi * 0.2;
    final angle1 = t * omega1;
    final angle2 = -angle1 * (z1 / z2);

    void drawGear(Offset center, double r, int teeth, double rot, Color fill, String tag) {
      final pFill = Paint()..color = fill.withValues(alpha: 0.25);
      final pStroke = Paint()
        ..color = fill
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;
      canvas.drawCircle(center, r, pFill);
      canvas.drawCircle(center, r, pStroke);
      for (var i = 0; i < teeth; i++) {
        final a = rot + (2 * math.pi * i) / teeth;
        canvas.drawLine(
          Offset(center.dx + (r - 4) * math.cos(a),
              center.dy + (r - 4) * math.sin(a)),
          Offset(center.dx + (r + 5) * math.cos(a),
              center.dy + (r + 5) * math.sin(a)),
          pStroke,
        );
      }
      final tp = TextPainter(
        text: TextSpan(
          text: tag,
          style: TextStyle(
              color: scheme.onSurface, fontWeight: FontWeight.w700, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
    }

    final c1 = Offset(size.width * 0.22, cy);
    final c2 = Offset(c1.dx + r1 + r2 + 6, cy);
    drawGear(c1, r1, z1, angle1, scheme.primary, 'Z1=$z1');
    drawGear(c2, r2, z2, angle2, scheme.secondary, 'Z2=$z2');

    if (twoStages) {
      final r3 = 18.0 + z3 * 0.55;
      final r4 = 22.0 + z4 * 0.65;
      final angle4 = -angle2 * (z3 / z4);
      drawGear(c2, r3, z3, angle2, scheme.tertiary, 'Z3');
      final c4 = Offset(math.min(size.width - r4 - 16, c2.dx + r3 + r4 + 6), cy);
      drawGear(c4, r4, z4, angle4, const Color(0xFF10B981), 'Z4=$z4');
    }
  }

  @override
  bool shouldRepaint(covariant _GearPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 6. Differential Drive Robot Simulator (+ Prediction Challenge)
// ---------------------------------------------------------------------------
class _DiffDriveSimView extends StatefulWidget {
  const _DiffDriveSimView();

  @override
  State<_DiffDriveSimView> createState() => _DiffDriveSimViewState();
}

class _DiffDriveSimViewState extends State<_DiffDriveSimView> {
  double _vLeft = 20.0;
  double _vRight = 30.0;
  final double _wheelD = 6.0;
  double _wheelBase = 16.0;
  double _duration = 4.0;
  final _guessRadiusCtrl = TextEditingController();
  String? _guessFeedback;

  @override
  void dispose() {
    _guessRadiusCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = DiffDriveSimulator.simulate(
      vLeftCmS: _vLeft,
      vRightCmS: _vRight,
      wheelDiameterCm: _wheelD,
      wheelbaseCm: _wheelBase,
      durationS: _duration,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Кинематика дифференциального привода (траектория)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 250,
                width: double.infinity,
                child: CustomPaint(
                  painter: _DiffDrivePainter(result: res, scheme: scheme),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(
                      label: Text(
                          'Vц = ${res.linearSpeedCmS.toStringAsFixed(1)} см/с')),
                  Chip(
                      label: Text(
                          'ω = ${res.omegaRadS.toStringAsFixed(2)} рад/с')),
                  Chip(
                    label: Text(
                      res.turningRadiusCm == null
                          ? 'R = ∞ (прямо)'
                          : 'R = ${res.turningRadiusCm!.toStringAsFixed(1)} см',
                    ),
                  ),
                  Chip(
                    label: Text(
                      'Конец: (${res.endXCm.toStringAsFixed(1)}, ${res.endYCm.toStringAsFixed(1)}) см, ${res.endAngleDeg.toStringAsFixed(0)}°',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Скорость левого колеса (vL)',
                valueText: '${_vLeft.toStringAsFixed(0)} см/с',
                value: _vLeft,
                min: -40,
                max: 50,
                divisions: 90,
                onChanged: (v) => setState(() => _vLeft = v),
              ),
              _SliderRow(
                label: 'Скорость правого колеса (vR)',
                valueText: '${_vRight.toStringAsFixed(0)} см/с',
                value: _vRight,
                min: -40,
                max: 50,
                divisions: 90,
                onChanged: (v) => setState(() => _vRight = v),
              ),
              _SliderRow(
                label: 'Колёсная база (B)',
                valueText: '${_wheelBase.toStringAsFixed(0)} см',
                value: _wheelBase,
                min: 8,
                max: 35,
                divisions: 27,
                onChanged: (v) => setState(() => _wheelBase = v),
              ),
              _SliderRow(
                label: 'Время движения (t)',
                valueText: '${_duration.toStringAsFixed(1)} с',
                value: _duration,
                min: 1.0,
                max: 12.0,
                divisions: 22,
                onChanged: (v) => setState(() => _duration = v),
              ),
              const Divider(),
              const Text(
                'Самопроверка: вычислите R = (B/2)·(vR+vL)/(vR-vL)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _guessRadiusCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(signed: true, decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Ваш прогноз R (см)',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final g = double.tryParse(
                          _guessRadiusCtrl.text.replaceAll(',', '.').trim());
                      final exact = res.turningRadiusCm;
                      setState(() {
                        if (exact == null) {
                          _guessFeedback =
                              'Сейчас vL ≈ vR → робот едет прямо (R = ∞).';
                        } else if (g == null) {
                          _guessFeedback = 'Введите число.';
                        } else if ((g - exact).abs() <=
                            math.max(0.5, exact.abs() * 0.05)) {
                          _guessFeedback =
                              'Точно! R = ${exact.toStringAsFixed(2)} см.';
                        } else {
                          _guessFeedback =
                              'Близко, точное значение: ${exact.toStringAsFixed(2)} см.';
                        }
                      });
                    },
                    child: const Text('Проверить'),
                  ),
                ],
              ),
              if (_guessFeedback != null) ...[
                const SizedBox(height: 6),
                Text(_guessFeedback!,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DiffDrivePainter extends CustomPainter {
  final DiffDriveResult result;
  final ColorScheme scheme;

  _DiffDrivePainter({required this.result, required this.scheme});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = result.path;
    if (pts.isEmpty) return;

    var minX = pts.first.xCm, maxX = pts.first.xCm;
    var minY = pts.first.yCm, maxY = pts.first.yCm;
    for (final p in pts) {
      if (p.xCm < minX) minX = p.xCm;
      if (p.xCm > maxX) maxX = p.xCm;
      if (p.yCm < minY) minY = p.yCm;
      if (p.yCm > maxY) maxY = p.yCm;
    }
    final spanX = math.max(30.0, maxX - minX);
    final spanY = math.max(30.0, maxY - minY);
    final scale = math.min((size.width - 50) / spanX, (size.height - 50) / spanY);
    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;

    Offset toScreen(RobotPose p) => Offset(
          size.width / 2 + (p.xCm - cx) * scale,
          size.height / 2 - (p.yCm - cy) * scale,
        );

    final pathPaint = Paint()
      ..color = scheme.primary
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;

    final track = Path();
    for (var i = 0; i < pts.length; i++) {
      final o = toScreen(pts[i]);
      if (i == 0) {
        track.moveTo(o.dx, o.dy);
      } else {
        track.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(track, pathPaint);

    // Draw start dot & final robot pose arrow
    final startO = toScreen(pts.first);
    canvas.drawCircle(startO, 5, Paint()..color = const Color(0xFF10B981));

    final endPose = pts.last;
    final endO = toScreen(endPose);
    canvas.drawCircle(endO, 10, Paint()..color = scheme.secondary);
    final nose = Offset(
      endO.dx + 18 * math.cos(-endPose.thetaRad),
      endO.dy + 18 * math.sin(-endPose.thetaRad),
    );
    canvas.drawLine(
      endO,
      nose,
      Paint()
        ..color = scheme.onSecondary
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _DiffDrivePainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 7. Encoder Simulator
// ---------------------------------------------------------------------------
class _EncoderSimView extends StatefulWidget {
  const _EncoderSimView();

  @override
  State<_EncoderSimView> createState() => _EncoderSimViewState();
}

class _EncoderSimViewState extends State<_EncoderSimView> {
  double _wheelD = 6.5;
  double _gearRatio = 4.0;
  int _ticksPerRev = 20;
  double _motorRevs = 10.0;
  double _slipPct = 5.0;

  @override
  Widget build(BuildContext context) {
    final res = EncoderSimulator.compute(
      wheelDiameterCm: _wheelD,
      gearRatio: _gearRatio,
      ticksPerMotorRev: _ticksPerRev,
      motorRevolutions: _motorRevs,
      slipPct: _slipPct,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Энкодеры, редукция и ошибка одометрии при проскальзывании',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                width: double.infinity,
                child: CustomPaint(
                  painter: _EncoderPainter(
                    pulses: res.totalPulses,
                    wheelAngleDeg: res.wheelAngleDeg,
                    slipPct: _slipPct,
                    scheme: scheme,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(label: Text('Импульсов: ${res.totalPulses}')),
                  Chip(
                      label: Text(
                          'Оборотов колеса: ${res.wheelTurns.toStringAsFixed(2)}')),
                  Chip(
                      label: Text(
                          'По одометрии: ${res.idealDistanceCm.toStringAsFixed(1)} см')),
                  Chip(
                      label: Text(
                          'Фактический путь: ${res.realDistanceCm.toStringAsFixed(1)} см')),
                  Chip(
                      label: Text(
                          'Накопленная ошибка: ${res.errorCm.toStringAsFixed(1)} см')),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Диаметр колеса (D)',
                valueText: '${_wheelD.toStringAsFixed(1)} см',
                value: _wheelD,
                min: 3.0,
                max: 15.0,
                divisions: 24,
                onChanged: (v) => setState(() => _wheelD = v),
              ),
              _SliderRow(
                label: 'Передаточное отношение (i)',
                valueText: '${_gearRatio.toStringAsFixed(1)}:1',
                value: _gearRatio,
                min: 1.0,
                max: 20.0,
                divisions: 38,
                onChanged: (v) => setState(() => _gearRatio = v),
              ),
              _SliderRow(
                label: 'Импульсов на оборот вала мотора',
                valueText: '$_ticksPerRev тик/об',
                value: _ticksPerRev.toDouble(),
                min: 4,
                max: 100,
                divisions: 24,
                onChanged: (v) => setState(() => _ticksPerRev = v.round()),
              ),
              _SliderRow(
                label: 'Обороты вала мотора',
                valueText: '${_motorRevs.toStringAsFixed(1)} об.',
                value: _motorRevs,
                min: 1,
                max: 50,
                divisions: 49,
                onChanged: (v) => setState(() => _motorRevs = v),
              ),
              _SliderRow(
                label: 'Проскальзывание колеса',
                valueText: '${_slipPct.round()}%',
                value: _slipPct,
                min: 0,
                max: 35,
                divisions: 35,
                onChanged: (v) => setState(() => _slipPct = v),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EncoderPainter extends CustomPainter {
  final int pulses;
  final double wheelAngleDeg;
  final double slipPct;
  final ColorScheme scheme;

  _EncoderPainter({
    required this.pulses,
    required this.wheelAngleDeg,
    required this.slipPct,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(80, size.height / 2);
    const r = 54.0;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = scheme.primaryContainer
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = scheme.primary
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
    final rad = wheelAngleDeg * math.pi / 180.0;
    canvas.drawLine(
      c,
      Offset(c.dx + r * math.cos(rad), c.dy + r * math.sin(rad)),
      Paint()
        ..color = scheme.onPrimaryContainer
        ..strokeWidth = 3,
    );

    // Pulse train on right
    final startX = 165.0;
    final yBase = size.height * 0.65;
    final yHigh = size.height * 0.28;
    final p = Path()..moveTo(startX, yBase);
    final count = math.min(18, math.max(4, pulses ~/ 15));
    final step = (size.width - startX - 20) / count;
    for (var i = 0; i < count; i++) {
      final sx = startX + i * step;
      p.lineTo(sx, yHigh);
      p.lineTo(sx + step * 0.5, yHigh);
      p.lineTo(sx + step * 0.5, yBase);
      p.lineTo(sx + step, yBase);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = scheme.secondary
        ..strokeWidth = 2.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _EncoderPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 8. Ultrasonic HC-SR04 Simulator
// ---------------------------------------------------------------------------
class _UltrasonicSimView extends StatefulWidget {
  const _UltrasonicSimView();

  @override
  State<_UltrasonicSimView> createState() => _UltrasonicSimViewState();
}

class _UltrasonicSimViewState extends State<_UltrasonicSimView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseAnim;
  double _distCm = 68.0;
  double _speedMs = 340.0;

  @override
  void initState() {
    super.initState();
    _pulseAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = UltrasonicSimulator.compute(
      distanceCm: _distCm,
      speedOfSoundMs: _speedMs,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ультразвуковой дальномер HC-SR04 (фронт волны и время ЭХО)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 210,
                width: double.infinity,
                child: AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, _) => CustomPaint(
                    painter: _UltrasonicPainter(
                      progress: _pulseAnim.value,
                      distCm: _distCm,
                      scheme: scheme,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (res.inDeadZone)
                Text(
                  'Внимание: дистанция < 2 см попадает в мёртвую зону датчика HC-SR04!',
                  style: TextStyle(
                      color: scheme.error, fontWeight: FontWeight.w700),
                ),
              if (res.outOfRange)
                Text(
                  'Внимание: дистанция > 400 см превышает паспортный предел HC-SR04!',
                  style: TextStyle(
                      color: scheme.error, fontWeight: FontWeight.w700),
                ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(
                      label: Text(
                          'pulseIn() = ${res.echoTimeUs.toStringAsFixed(0)} мкс')),
                  Chip(
                      label: Text(
                          't = ${res.echoTimeMs.toStringAsFixed(2)} мс')),
                  Chip(
                      label: Text(
                          'Макс. частота опроса = ${res.maxRateHz.toStringAsFixed(0)} Гц')),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Расстояние до препятствия (d)',
                valueText: '${_distCm.toStringAsFixed(0)} см',
                value: _distCm,
                min: 1,
                max: 420,
                divisions: 419,
                onChanged: (v) => setState(() => _distCm = v),
              ),
              _SliderRow(
                label: 'Скорость звука (зависит от t° воздуха)',
                valueText: '${_speedMs.toStringAsFixed(0)} м/с',
                value: _speedMs,
                min: 330,
                max: 350,
                divisions: 20,
                onChanged: (v) => setState(() => _speedMs = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('0 °C (331 м/с)'),
                    onPressed: () => setState(() => _speedMs = 331),
                  ),
                  ActionChip(
                    label: const Text('15 °C (340 м/с)'),
                    onPressed: () => setState(() => _speedMs = 340),
                  ),
                  ActionChip(
                    label: const Text('20 °C (343 м/с)'),
                    onPressed: () => setState(() => _speedMs = 343),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UltrasonicPainter extends CustomPainter {
  final double progress, distCm;
  final ColorScheme scheme;

  _UltrasonicPainter({
    required this.progress,
    required this.distCm,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sensorX = 36.0;
    final wallX = sensorX + (distCm.clamp(5, 400) / 400.0) * (size.width - 90);
    final cy = size.height / 2;

    // Sensor housing
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(sensorX, cy), width: 28, height: 64),
          const Radius.circular(6)),
      Paint()..color = scheme.primaryContainer,
    );
    // Wall
    canvas.drawLine(
      Offset(wallX, 24),
      Offset(wallX, size.height - 24),
      Paint()
        ..color = scheme.onSurface
        ..strokeWidth = 6,
    );

    // Outgoing & echo wavefront
    final forwardPhase = progress < 0.5 ? progress * 2.0 : (1.0 - progress) * 2.0;
    final waveX = sensorX + 16 + (wallX - sensorX - 20) * forwardPhase;
    final arcPaint = Paint()
      ..color = progress < 0.5 ? scheme.primary : const Color(0xFFF59E0B)
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke;

    canvas.drawArc(
      Rect.fromCenter(center: Offset(waveX, cy), width: 22, height: 48),
      progress < 0.5 ? -math.pi / 3 : math.pi * 2 / 3,
      math.pi * 2 / 3,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _UltrasonicPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 9. PID Line Follower Simulator
// ---------------------------------------------------------------------------
class _PidSimView extends StatefulWidget {
  const _PidSimView();

  @override
  State<_PidSimView> createState() => _PidSimViewState();
}

class _PidSimViewState extends State<_PidSimView> {
  double _kp = 1.6;
  double _ki = 0.0;
  double _kd = 0.25;
  double _baseSpeed = 55.0;
  double _noise = 0.5;
  double _inertia = 0.05;
  double _periodMs = 20.0;

  @override
  Widget build(BuildContext context) {
    final res = PidLineFollowerSimulator.simulate(
      kp: _kp,
      ki: _ki,
      kd: _kd,
      baseSpeed: _baseSpeed,
      sensorNoise: _noise,
      motorInertiaS: _inertia,
      controlPeriodMs: _periodMs,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Движение по линии: П / ПД / ПИД-регулятор (физика + моторы)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 230,
                width: double.infinity,
                child: CustomPaint(
                  painter: _PidPlotPainter(result: res, scheme: scheme),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(
                    label: Text(
                      'Перерегулирование: ${res.maxOvershootPct.toStringAsFixed(1)}%',
                    ),
                  ),
                  Chip(
                    label: Text(
                      'Колебаний (пересечений 0): ${res.zeroCrossings}',
                    ),
                  ),
                  Chip(
                    label: Text(
                      'Уст. ошибка: ${res.steadyErrorMm.toStringAsFixed(2)} мм',
                    ),
                  ),
                ],
              ),
              if (res.zeroCrossings >= 4 || res.maxOvershootPct > 35)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Робот раскачивается! Снизьте Kp или увеличьте дифференциальную составляющую Kd для демпфирования.',
                    style: TextStyle(
                      color: scheme.error,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Пропорциональный Kp',
                valueText: _kp.toStringAsFixed(2),
                value: _kp,
                min: 0.1,
                max: 5.0,
                divisions: 49,
                onChanged: (v) => setState(() => _kp = v),
              ),
              _SliderRow(
                label: 'Интегральный Ki',
                valueText: _ki.toStringAsFixed(2),
                value: _ki,
                min: 0.0,
                max: 2.0,
                divisions: 40,
                onChanged: (v) => setState(() => _ki = v),
              ),
              _SliderRow(
                label: 'Дифференциальный Kd',
                valueText: _kd.toStringAsFixed(2),
                value: _kd,
                min: 0.0,
                max: 1.5,
                divisions: 30,
                onChanged: (v) => setState(() => _kd = v),
              ),
              _SliderRow(
                label: 'Базовая скорость (V_баз)',
                valueText: '${_baseSpeed.round()}%',
                value: _baseSpeed,
                min: 20,
                max: 90,
                divisions: 14,
                onChanged: (v) => setState(() => _baseSpeed = v),
              ),
              _SliderRow(
                label: 'Шум датчика линии',
                valueText: '±${_noise.toStringAsFixed(1)} мм',
                value: _noise,
                min: 0.0,
                max: 3.0,
                divisions: 30,
                onChanged: (v) => setState(() => _noise = v),
              ),
              _SliderRow(
                label: 'Инерция моторов τ',
                valueText: '${(_inertia * 1000).round()} мс',
                value: _inertia,
                min: 0.01,
                max: 0.20,
                divisions: 19,
                onChanged: (v) => setState(() => _inertia = v),
              ),
              _SliderRow(
                label: 'Период цикла (Ts)',
                valueText: '${_periodMs.round()} мс',
                value: _periodMs,
                min: 5,
                max: 100,
                divisions: 19,
                onChanged: (v) => setState(() => _periodMs = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Только П (колебания)'),
                    onPressed: () => setState(() {
                      _kp = 2.8;
                      _ki = 0;
                      _kd = 0;
                    }),
                  ),
                  ActionChip(
                    label: const Text('Оптимальный ПД'),
                    onPressed: () => setState(() {
                      _kp = 1.8;
                      _ki = 0;
                      _kd = 0.35;
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PidPlotPainter extends CustomPainter {
  final PidSimResult result;
  final ColorScheme scheme;

  _PidPlotPainter({required this.result, required this.scheme});

  @override
  void paint(Canvas canvas, Size size) {
    final pts = result.points;
    if (pts.length < 2) return;

    final zeroY = size.height * 0.55;
    canvas.drawLine(
      Offset(20, zeroY),
      Offset(size.width - 14, zeroY),
      Paint()
        ..color = scheme.outlineVariant
        ..strokeWidth = 1.5,
    );

    final posPath = Path();
    final uPath = Path();
    final w = size.width - 34;

    for (var i = 0; i < pts.length; i++) {
      final x = 20 + (i / (pts.length - 1)) * w;
      final yPos = zeroY - (pts[i].positionMm.clamp(-45.0, 45.0) / 45.0) * (size.height * 0.42);
      final yU = zeroY - (pts[i].controlU.clamp(-60.0, 60.0) / 60.0) * (size.height * 0.35);
      if (i == 0) {
        posPath.moveTo(x, yPos);
        uPath.moveTo(x, yU);
      } else {
        posPath.lineTo(x, yPos);
        uPath.lineTo(x, yU);
      }
    }

    canvas.drawPath(
      uPath,
      Paint()
        ..color = scheme.secondary.withValues(alpha: 0.45)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );
    canvas.drawPath(
      posPath,
      Paint()
        ..color = scheme.primary
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _PidPlotPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 10. Battery Pack S×P Simulator
// ---------------------------------------------------------------------------
class _BatterySimView extends StatefulWidget {
  const _BatterySimView();

  @override
  State<_BatterySimView> createState() => _BatterySimViewState();
}

class _BatterySimViewState extends State<_BatterySimView> {
  double _cellV = 3.7;
  double _cellMah = 2600.0;
  int _series = 3;
  int _parallel = 2;
  double _loadA = 2.4;
  double _extraW = 4.0;

  @override
  Widget build(BuildContext context) {
    final res = BatterySimulator.compute(
      cellVoltageV: _cellV,
      cellCapacityMah: _cellMah,
      seriesCount: _series,
      parallelCount: _parallel,
      loadCurrentA: _loadA,
      extraPowerW: _extraW,
    );
    final scheme = Theme.of(context).colorScheme;

    return _SimLayout(
      canvas: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Сборка аккумулятора ${_series}S${_parallel}P и время автономной работы',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 200,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BatteryPainter(
                    s: _series,
                    p: _parallel,
                    cellV: _cellV,
                    scheme: scheme,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Chip(
                      label: Text(
                          'U_батар = ${res.packVoltageV.toStringAsFixed(1)} В')),
                  Chip(
                      label: Text(
                          'C_батар = ${res.packCapacityMah.round()} мА·ч')),
                  Chip(
                      label: Text(
                          'Энергия E = ${res.totalEnergyWh.toStringAsFixed(1)} Вт·ч')),
                  Chip(
                      label: Text(
                          'Нагрузка = ${res.totalPowerW.toStringAsFixed(1)} Вт (${res.totalCurrentA.toStringAsFixed(2)} А)')),
                  Chip(
                    backgroundColor: scheme.primaryContainer,
                    label: Text(
                      'Время работы ≈ ${res.runtimeHours.toStringAsFixed(2)} ч (${res.runtimeMinutes.round()} мин)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      controls: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SliderRow(
                label: 'Последовательно (S — умножает U)',
                valueText: '${_series}S',
                value: _series.toDouble(),
                min: 1,
                max: 6,
                divisions: 5,
                onChanged: (v) => setState(() => _series = v.round()),
              ),
              _SliderRow(
                label: 'Параллельно (P — умножает мА·ч)',
                valueText: '${_parallel}P',
                value: _parallel.toDouble(),
                min: 1,
                max: 4,
                divisions: 3,
                onChanged: (v) => setState(() => _parallel = v.round()),
              ),
              _SliderRow(
                label: 'Ёмкость одной банки',
                valueText: '${_cellMah.round()} мА·ч',
                value: _cellMah,
                min: 800,
                max: 5000,
                divisions: 21,
                onChanged: (v) => setState(() => _cellMah = v),
              ),
              _SliderRow(
                label: 'Потребляемый ток двигателей',
                valueText: '${_loadA.toStringAsFixed(1)} А',
                value: _loadA,
                min: 0.2,
                max: 10.0,
                divisions: 49,
                onChanged: (v) => setState(() => _loadA = v),
              ),
              _SliderRow(
                label: 'Доп. мощность электроники',
                valueText: '${_extraW.toStringAsFixed(1)} Вт',
                value: _extraW,
                min: 0.0,
                max: 30.0,
                divisions: 30,
                onChanged: (v) => setState(() => _extraW = v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Li-Ion 3.7 В'),
                    onPressed: () => setState(() => _cellV = 3.7),
                  ),
                  ActionChip(
                    label: const Text('LiFePO4 3.2 В'),
                    onPressed: () => setState(() => _cellV = 3.2),
                  ),
                  ActionChip(
                    label: const Text('NiMH 1.2 В'),
                    onPressed: () => setState(() => _cellV = 1.2),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatteryPainter extends CustomPainter {
  final int s, p;
  final double cellV;
  final ColorScheme scheme;

  _BatteryPainter({
    required this.s,
    required this.p,
    required this.cellV,
    required this.scheme,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = math.min(54.0, (size.width - 40) / s - 10);
    final cellH = math.min(34.0, (size.height - 30) / p - 8);
    final startX = (size.width - (s * (cellW + 8))) / 2;
    final startY = (size.height - (p * (cellH + 8))) / 2;

    for (var row = 0; row < p; row++) {
      for (var col = 0; col < s; col++) {
        final rect = Rect.fromLTWH(
          startX + col * (cellW + 8),
          startY + row * (cellH + 8),
          cellW,
          cellH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()..color = const Color(0xFF10B981).withValues(alpha: 0.2),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          Paint()
            ..color = const Color(0xFF10B981)
            ..strokeWidth = 1.8
            ..style = PaintingStyle.stroke,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${cellV.toStringAsFixed(1)}V',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            rect.center.dx - tp.width / 2,
            rect.center.dy - tp.height / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BatteryPainter oldDelegate) => true;
}
