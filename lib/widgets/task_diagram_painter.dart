import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

class TaskDiagramBox extends StatelessWidget {
  final Map<String, dynamic> spec;
  final double height;

  const TaskDiagramBox({
    super.key,
    required this.spec,
    this.height = 220,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          painter: _DiagramPainter(spec: spec, scheme: scheme),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _DiagramPainter extends CustomPainter {
  final Map<String, dynamic> spec;
  final ColorScheme scheme;

  _DiagramPainter({required this.spec, required this.scheme});

  @override
  void paint(Canvas canvas, Size size) {
    final kind = spec['kind'] as String? ?? '';
    switch (kind) {
      case 'voltmeter_ammeter_bridge':
        _paintVoltmeterBridge(canvas, size);
      case 'resistor_network':
      case 'circuit_series_parallel':
        _paintResistorNetwork(canvas, size);
      case 'divider_circuit':
      case 'voltage_divider':
        _paintDivider(canvas, size);
      case 'wheatstone_mna':
        _paintWheatstone(canvas, size);
      case 'transistor_flyback':
        _paintTransistorFlyback(canvas, size);
      case 'arduino_adc':
        _paintArduinoAdc(canvas, size);
      case 'pwm_wave':
        _paintPwmWave(canvas, size);
      case 'pinout_l298n':
        _paintL298n(canvas, size);
      case 'gear_rack':
      case 'gear_train':
        _paintGears(canvas, size, hasRack: kind == 'gear_rack');
      case 'inclined_plane':
        _paintInclinedPlane(canvas, size);
      case 'diff_drive':
      case 'trapezoid_robot':
        _paintDiffDrive(canvas, size, isTrap: kind == 'trapezoid_robot');
      case 'arc_trajectory':
        _paintArcTrajectory(canvas, size);
      case 'encoder_pulses':
        _paintEncoderPulses(canvas, size);
      case 'encoder_time_graph':
      case 'velocity_time_graph':
        _paintPolylineGraph(canvas, size, kind == 'velocity_time_graph');
      case 'ultrasonic_echo':
        _paintUltrasonic(canvas, size);
      case 'sensor_filter':
        _paintSensorFilter(canvas, size);
      case 'pid_step':
      case 'motor_step_graphs':
        _paintStepGraphs(canvas, size);
      case 'logic_gates':
      case 'logic_puzzle':
        _paintLogicPuzzle(canvas, size);
      case 'maze_grid':
      case 'maze_bfs':
        _paintMaze(canvas, size);
      case 'manipulator_workspace':
      case 'manipulator_cyl':
        _paintManipulatorCyl(canvas, size);
      case 'artag_5x5':
        _paintArtag(canvas, size);
      default:
        _text(canvas, Offset(size.width / 2, size.height / 2), 'Схема: $kind',
            scheme.onSurfaceVariant, center: true);
    }
  }

  Paint get _wire => Paint()
    ..color = scheme.onSurface
    ..strokeWidth = 2.0
    ..style = PaintingStyle.stroke;

  Paint get _accent => Paint()
    ..color = scheme.primary
    ..strokeWidth = 2.2
    ..style = PaintingStyle.stroke;

  void _text(
    Canvas canvas,
    Offset pos,
    String text,
    Color color, {
    double fontSize = 11.5,
    bool center = false,
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.w500,
          fontFamily: 'DejaVuSans',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final drawPos = center
        ? Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2)
        : pos;
    tp.paint(canvas, drawPos);
  }

  void _drawResistorH(Canvas canvas, Offset center, String label) {
    final r = Rect.fromCenter(center: center, width: 42, height: 16);
    canvas.drawRect(r, Paint()..color = scheme.surfaceContainerLowest);
    canvas.drawRect(r, _accent);
    _text(canvas, Offset(center.dx, center.dy - 17), label, scheme.onSurface,
        fontSize: 10.5, center: true, bold: true);
  }

  void _drawResistorV(Canvas canvas, Offset center, String label, {bool left = false}) {
    final r = Rect.fromCenter(center: center, width: 16, height: 40);
    canvas.drawRect(r, Paint()..color = scheme.surfaceContainerLowest);
    canvas.drawRect(r, _accent);
    _text(
      canvas,
      Offset(left ? center.dx - 38 : center.dx + 14, center.dy - 6),
      label,
      scheme.onSurface,
      fontSize: 10.5,
      bold: true,
    );
  }

  void _drawMeter(Canvas canvas, Offset center, String symbol, String sub) {
    canvas.drawCircle(center, 17, Paint()..color = scheme.primaryContainer);
    canvas.drawCircle(center, 17, _accent);
    _text(canvas, center, symbol, scheme.onPrimaryContainer,
        fontSize: 13, center: true, bold: true);
    if (sub.isNotEmpty) {
      _text(canvas, Offset(center.dx, center.dy + 25), sub, scheme.primary,
          fontSize: 10, center: true, bold: true);
    }
  }

  void _paintVoltmeterBridge(Canvas canvas, Size s) {
    final u1 = spec['u1'] ?? 9;
    final i1 = spec['i1'] ?? 1.5;
    final iOther = spec['i_other'] ?? 0.9;
    final yTop = 55.0;
    final yBot = s.height - 48.0;
    final x1 = s.width * 0.2;
    final x2 = s.width * 0.5;
    final x3 = s.width * 0.8;

    // Main loop wires
    canvas.drawLine(Offset(x1, yTop), Offset(x3, yTop), _wire);
    canvas.drawLine(Offset(x1, yBot), Offset(x3, yBot), _wire);
    canvas.drawLine(Offset(x1, yTop), Offset(x1, yBot), _wire);
    canvas.drawLine(Offset(x2, yTop), Offset(x2, yBot), _wire);
    canvas.drawLine(Offset(x3, yTop), Offset(x3, yBot), _wire);

    _drawMeter(canvas, Offset((x1 + x2) / 2, yTop), 'A1', '$i1 мА');
    _drawMeter(canvas, Offset(x2, (yTop + yBot) / 2), 'V1', '$u1 В');
    _drawMeter(canvas, Offset((x2 + x3) / 2, yTop), 'A2', '$iOther мА');
    _drawMeter(canvas, Offset(x3, (yTop + yBot) / 2), 'V2', '? В');
    _text(canvas, Offset(x1, (yTop + yBot) / 2), '+ U −', scheme.secondary,
        center: true, bold: true);
  }

  void _paintResistorNetwork(Canvas canvas, Size s) {
    final topo = spec['topology'] as String? ?? 'series_plus_parallel2';
    final rUnit = spec['rUnit']?.toString() ?? 'R';
    final cy = s.height / 2;
    final x0 = s.width * 0.12;
    final xEnd = s.width * 0.88;
    _text(canvas, Offset(x0 - 12, cy), 'A', scheme.primary, center: true, bold: true);
    _text(canvas, Offset(xEnd + 12, cy), 'B', scheme.primary, center: true, bold: true);

    if (topo == 'series_plus_parallel2') {
      final xm = s.width * 0.52;
      canvas.drawLine(Offset(x0, cy), Offset(x0 + 30, cy), _wire);
      canvas.drawLine(Offset(x0 + 30, cy - 34), Offset(xm - 20, cy - 34), _wire);
      canvas.drawLine(Offset(x0 + 30, cy + 34), Offset(xm - 20, cy + 34), _wire);
      canvas.drawLine(Offset(x0 + 30, cy - 34), Offset(x0 + 30, cy + 34), _wire);
      canvas.drawLine(Offset(xm - 20, cy - 34), Offset(xm - 20, cy + 34), _wire);
      canvas.drawLine(Offset(xm - 20, cy), Offset(xEnd, cy), _wire);
      _drawResistorH(canvas, Offset((x0 + 30 + xm - 20) / 2, cy - 34), '$rUnit Ом');
      _drawResistorH(canvas, Offset((x0 + 30 + xm - 20) / 2, cy + 34), '$rUnit Ом');
      _drawResistorH(canvas, Offset((xm - 20 + xEnd) / 2, cy), '$rUnit Ом');
    } else {
      // General parallel branches visual
      final ys = [cy - 52, cy, cy + 52];
      canvas.drawLine(Offset(x0 + 25, ys.first), Offset(x0 + 25, ys.last), _wire);
      canvas.drawLine(Offset(xEnd - 25, ys.first), Offset(xEnd - 25, ys.last), _wire);
      canvas.drawLine(Offset(x0, cy), Offset(x0 + 25, cy), _wire);
      canvas.drawLine(Offset(xEnd - 25, cy), Offset(xEnd, cy), _wire);
      for (var i = 0; i < 3; i++) {
        canvas.drawLine(Offset(x0 + 25, ys[i]), Offset(xEnd - 25, ys[i]), _wire);
        if (i == 0) {
          _drawResistorH(canvas, Offset(s.width / 2, ys[i]), '$rUnit Ом');
        } else {
          _drawResistorH(canvas, Offset(s.width * 0.38, ys[i]), rUnit);
          _drawResistorH(canvas, Offset(s.width * 0.62, ys[i]), rUnit);
        }
      }
    }
  }

  void _paintDivider(Canvas canvas, Size s) {
    final vin = spec['vin'] ?? 5;
    final r1 = spec['r1'] ?? 'R1';
    final r2 = spec['r2'] ?? 'R2';
    final r3 = (spec['r3'] as num?)?.toDouble() ?? 0.0;
    final x = s.width * 0.42;
    canvas.drawLine(Offset(x, 28), Offset(x, s.height - 28), _wire);
    _text(canvas, Offset(x, 16), '+$vin В (Vin)', scheme.error, center: true, bold: true);
    _text(canvas, Offset(x, s.height - 14), 'GND (0 В)', scheme.onSurfaceVariant,
        center: true, bold: true);

    if (r3 > 0) {
      _drawResistorV(canvas, Offset(x, 62), 'R1=$r1', left: true);
      _drawResistorV(canvas, Offset(x, 112), 'R2=$r2', left: true);
      _drawResistorV(canvas, Offset(x, 162), 'R3=$r3', left: true);
      final tapY = spec['mode'] == 'R2+R3' ? 87.0 : 137.0;
      canvas.drawLine(Offset(x, tapY), Offset(x + 90, tapY), _accent);
      canvas.drawCircle(Offset(x, tapY), 4, Paint()..color = scheme.primary);
      _text(canvas, Offset(x + 96, tapY - 7), 'Пин (U_out)', scheme.primary, bold: true);
    } else {
      _drawResistorV(canvas, Offset(x, 72), 'R1 = $r1', left: true);
      _drawResistorV(canvas, Offset(x, 148), 'R2 = $r2', left: true);
      canvas.drawLine(Offset(x, 110), Offset(x + 90, 110), _accent);
      canvas.drawCircle(Offset(x, 110), 4, Paint()..color = scheme.primary);
      _text(canvas, Offset(x + 96, 103), 'U_out → АЦП', scheme.primary, bold: true);
    }
  }

  void _paintWheatstone(Canvas canvas, Size s) {
    final vin = spec['vin'] ?? 9;
    final rint = spec['rint'] ?? 2;
    final rab = spec['rab'] ?? 2;
    final rac = spec['rac'] ?? 4;
    final rbc = spec['rbc'] ?? 4;
    final rbd = spec['rbd'] ?? 6;
    final rcd = spec['rcd'] ?? 6;

    final pBat = Offset(s.width * 0.14, s.height * 0.5);
    final pA = Offset(s.width * 0.56, 30);
    final pB = Offset(s.width * 0.36, s.height * 0.5);
    final pC = Offset(s.width * 0.76, s.height * 0.5);
    final pD = Offset(s.width * 0.56, s.height - 30);

    canvas.drawLine(pBat, Offset(pBat.dx, 30), _wire);
    canvas.drawLine(Offset(pBat.dx, 30), pA, _wire);
    canvas.drawLine(pBat, Offset(pBat.dx, s.height - 30), _wire);
    canvas.drawLine(Offset(pBat.dx, s.height - 30), pD, _wire);

    canvas.drawLine(pA, pB, _wire);
    canvas.drawLine(pA, pC, _wire);
    canvas.drawLine(pB, pC, _wire);
    canvas.drawLine(pB, pD, _wire);
    canvas.drawLine(pC, pD, _wire);

    _drawMeter(canvas, pBat, '$vinВ', 'r=$rint');
    _drawResistorH(canvas, Offset((pA.dx + pB.dx) / 2, (pA.dy + pB.dy) / 2), 'AB:$rab');
    _drawResistorH(canvas, Offset((pA.dx + pC.dx) / 2, (pA.dy + pC.dy) / 2), 'AC:$rac');
    _drawResistorH(canvas, Offset((pB.dx + pC.dx) / 2, pB.dy), 'BC:$rbc');
    _drawResistorH(canvas, Offset((pB.dx + pD.dx) / 2, (pB.dy + pD.dy) / 2), 'BD:$rbd');
    _drawResistorH(canvas, Offset((pC.dx + pD.dx) / 2, (pC.dy + pD.dy) / 2), 'CD:$rcd');

    _text(canvas, pA + const Offset(-6, -18), 'A', scheme.primary, bold: true);
    _text(canvas, pB + const Offset(-18, -6), 'B', scheme.primary, bold: true);
    _text(canvas, pC + const Offset(10, -6), 'C', scheme.primary, bold: true);
    _text(canvas, pD + const Offset(-6, 6), 'D(0)', scheme.primary, bold: true);
  }

  void _paintTransistorFlyback(Canvas canvas, Size s) {
    final cx = s.width * 0.55;
    // Relay coil
    canvas.drawRect(Rect.fromLTWH(cx - 25, 36, 50, 38), _accent);
    _text(canvas, Offset(cx, 55), 'Реле (L)', scheme.onSurface, center: true, fontSize: 10.5);
    // Flyback diode parallel
    canvas.drawLine(Offset(cx + 55, 42), Offset(cx + 55, 70), _wire);
    canvas.drawLine(Offset(cx + 25, 42), Offset(cx + 55, 42), _wire);
    canvas.drawLine(Offset(cx + 25, 70), Offset(cx + 55, 70), _wire);
    _text(canvas, Offset(cx + 76, 50), 'Диод\n(защит.)', scheme.primary, fontSize: 10);

    // Transistor NPN
    final qCenter = Offset(cx, 130);
    canvas.drawCircle(qCenter, 22, _wire);
    canvas.drawLine(Offset(cx, 74), Offset(cx, 108), _wire);
    canvas.drawLine(Offset(cx, 152), Offset(cx, 185), _wire);
    canvas.drawLine(Offset(cx - 80, 130), Offset(cx - 22, 130), _wire);
    _drawResistorH(canvas, Offset(cx - 55, 130), 'Rб');
    _text(canvas, Offset(cx - 125, 123), 'Пин Arduino', scheme.secondary, fontSize: 10.5, bold: true);
    _text(canvas, Offset(cx, 22), '+9 В / Vcc', scheme.error, center: true, bold: true);
    _text(canvas, Offset(cx, 195), 'GND', scheme.onSurfaceVariant, center: true, bold: true);
  }

  void _paintArduinoAdc(Canvas canvas, Size s) {
    canvas.drawRect(Rect.fromLTWH(28, 36, 120, s.height - 72), _accent);
    _text(canvas, const Offset(88, 60), 'Arduino Uno', scheme.primary, center: true, bold: true);
    _text(canvas, const Offset(88, 86), 'A0..A5 (10 бит)', scheme.onSurface, center: true, fontSize: 11);
    _text(canvas, const Offset(88, 110), '0..5 В → 0..1023', scheme.onSurfaceVariant, center: true, fontSize: 10);
    canvas.drawLine(const Offset(148, 95), Offset(s.width - 60, 95), _wire);
    _text(canvas, Offset(s.width - 105, 74), 'U_вх ∈ [0; 5 В]', scheme.secondary, bold: true);
  }

  void _paintPwmWave(Canvas canvas, Size s) {
    final yHigh = 52.0;
    final yLow = s.height - 52.0;
    final p = Path()..moveTo(24, yLow);
    const periods = 3;
    final periodW = (s.width - 48) / periods;
    const duty = 0.35;
    for (var i = 0; i < periods; i++) {
      final x0 = 24 + i * periodW;
      final xFall = x0 + periodW * duty;
      final xEnd = x0 + periodW;
      p.lineTo(x0, yHigh);
      p.lineTo(xFall, yHigh);
      p.lineTo(xFall, yLow);
      p.lineTo(xEnd, yLow);
    }
    canvas.drawPath(p, _accent..strokeWidth = 2.6);
    _text(canvas, const Offset(28, 28), '5 В (HIGH)', scheme.primary, fontSize: 11, bold: true);
    _text(canvas, Offset(28, yLow + 8), '0 В (LOW) • Период T = 1/f • Скважность S = T/τ',
        scheme.onSurfaceVariant, fontSize: 11);
    final avgY = yLow - (yLow - yHigh) * duty;
    canvas.drawLine(Offset(24, avgY), Offset(s.width - 24, avgY),
        Paint()..color = scheme.error..strokeWidth = 1.5);
    _text(canvas, Offset(s.width - 100, avgY - 16), 'U_ср = Vcc·D', scheme.error, fontSize: 11);
  }

  void _paintL298n(Canvas canvas, Size s) {
    final r = Rect.fromCenter(center: Offset(s.width / 2, s.height / 2), width: 200, height: 120);
    canvas.drawRect(r, Paint()..color = scheme.primaryContainer.withValues(alpha: 0.35));
    canvas.drawRect(r, _accent);
    _text(canvas, Offset(s.width / 2, s.height / 2 - 36), 'Драйвер L298N (2 H-моста)',
        scheme.primary, center: true, bold: true);
    _text(canvas, Offset(s.width / 2, s.height / 2 - 12), 'VMS (+7..35V) | GND | +5V (XS1)',
        scheme.onSurface, center: true, fontSize: 10.5);
    _text(canvas, Offset(s.width / 2, s.height / 2 + 12), 'Канал A: ENA(ШИМ), IN1, IN2',
        scheme.onSurfaceVariant, center: true, fontSize: 10.5);
    _text(canvas, Offset(s.width / 2, s.height / 2 + 32), 'Канал B: ENB(ШИМ), IN3, IN4',
        scheme.onSurfaceVariant, center: true, fontSize: 10.5);
  }

  void _paintGears(Canvas canvas, Size s, {required bool hasRack}) {
    void drawGear(Offset c, double r, int teeth, String lbl) {
      canvas.drawCircle(c, r, _accent);
      canvas.drawCircle(c, r * 0.25, _wire);
      for (var i = 0; i < teeth; i++) {
        final a = (2 * math.pi * i) / teeth;
        canvas.drawLine(
          c + Offset(math.cos(a) * r, math.sin(a) * r),
          c + Offset(math.cos(a) * (r + 6), math.sin(a) * (r + 6)),
          _wire,
        );
      }
      _text(canvas, c + Offset(0, r + 16), lbl, scheme.onSurface, center: true, fontSize: 10.5);
    }

    drawGear(Offset(s.width * 0.25, s.height * 0.45), 24, 10, 'z1=${spec['z1'] ?? 24}');
    drawGear(Offset(s.width * 0.50, s.height * 0.45), 36, 16, 'z2=${spec['z2'] ?? 40}');
    if (hasRack) {
      canvas.drawRect(Rect.fromLTWH(s.width * 0.62, s.height * 0.68, s.width * 0.30, 16), _wire);
      _text(canvas, Offset(s.width * 0.77, s.height * 0.85), 'Зубчатая рейка (m=${spec['m'] ?? 0.4} мм)',
          scheme.primary, center: true, fontSize: 10.5, bold: true);
    } else {
      drawGear(Offset(s.width * 0.76, s.height * 0.45), 28, 12, 'Выход');
    }
  }

  void _paintInclinedPlane(Canvas canvas, Size s) {
    final p1 = Offset(40, s.height - 32);
    final p2 = Offset(s.width - 40, s.height - 32);
    final p3 = Offset(s.width - 40, 48);
    final tri = Path()..moveTo(p1.dx, p1.dy)..lineTo(p2.dx, p2.dy)..lineTo(p3.dx, p3.dy)..close();
    canvas.drawPath(tri, _wire);
    _text(canvas, p1 + const Offset(38, -14), 'α = 30°', scheme.primary, bold: true);
    canvas.save();
    canvas.translate(s.width * 0.48, s.height * 0.52);
    canvas.rotate(-math.atan2(p2.dy - p3.dy, p2.dx - p1.dx));
    canvas.drawRect(const Rect.fromLTWH(-24, -26, 48, 26), Paint()..color = scheme.primaryContainer);
    canvas.drawRect(const Rect.fromLTWH(-24, -26, 48, 26), _accent);
    _text(canvas, const Offset(0, -13), 'Робот', scheme.onPrimaryContainer, center: true, fontSize: 10.5);
    canvas.restore();
  }

  void _paintDiffDrive(Canvas canvas, Size s, {required bool isTrap}) {
    if (isTrap) {
      final path = Path()
        ..moveTo(s.width * 0.2, s.height - 45)
        ..lineTo(s.width * 0.8, s.height - 45)
        ..lineTo(s.width * 0.68, 45)
        ..lineTo(s.width * 0.32, 45)
        ..close();
      canvas.drawPath(path, _accent..strokeWidth = 2.5);
      _text(canvas, Offset(s.width * 0.5, s.height - 25), '50 об.', scheme.primary, center: true, bold: true);
      _text(canvas, Offset(s.width * 0.5, 28), '36 об.', scheme.primary, center: true, bold: true);
      _text(canvas, Offset(s.width * 0.21, s.height / 2), '25 об.', scheme.secondary, center: true, bold: true);
      _text(canvas, Offset(s.width * 0.79, s.height / 2), '25 об.', scheme.secondary, center: true, bold: true);
    } else {
      final c = Offset(s.width * 0.5, s.height * 0.5);
      canvas.drawRect(Rect.fromCenter(center: c, width: 70, height: 90), _wire);
      canvas.drawRect(Rect.fromCenter(center: c + const Offset(-42, 0), width: 14, height: 42), _accent);
      canvas.drawRect(Rect.fromCenter(center: c + const Offset(42, 0), width: 14, height: 42), _accent);
      _text(canvas, c + const Offset(-65, 0), 'vL', scheme.primary, center: true, bold: true);
      _text(canvas, c + const Offset(65, 0), 'vR', scheme.primary, center: true, bold: true);
      _text(canvas, c + const Offset(0, 60), 'Колея B', scheme.onSurfaceVariant, center: true);
    }
  }

  void _paintArcTrajectory(Canvas canvas, Size s) {
    final start = Offset(60, s.height - 50);
    final mid = Offset(s.width * 0.45, s.height - 50);
    canvas.drawLine(start, mid, _accent..strokeWidth = 2.5);
    final arcRect = Rect.fromCenter(center: Offset(mid.dx, mid.dy - 50), width: 100, height: 100);
    canvas.drawArc(arcRect, math.pi / 2, -math.pi, false, _accent..strokeWidth = 2.5);
    _text(canvas, Offset((start.dx + mid.dx) / 2, start.dy + 16), 'Прямо 80 мм', scheme.onSurface, center: true, fontSize: 10.5);
    _text(canvas, Offset(mid.dx + 68, mid.dy - 50), 'Дуга 180°\nR = 40 мм\n(B = 120 мм)', scheme.primary, fontSize: 10.5, bold: true);
  }

  void _paintEncoderPulses(Canvas canvas, Size s) {
    final p = Path()..moveTo(24, s.height * 0.65);
    for (var i = 0; i < 6; i++) {
      final x = 24 + i * ((s.width - 48) / 6);
      final w = (s.width - 48) / 12;
      p.lineTo(x, s.height * 0.3);
      p.lineTo(x + w, s.height * 0.3);
      p.lineTo(x + w, s.height * 0.65);
      p.lineTo(x + 2 * w, s.height * 0.65);
    }
    canvas.drawPath(p, _accent);
    _text(canvas, Offset(s.width / 2, s.height * 0.82), 'Импульсы энкодера (N тик/об × редуктор i)',
        scheme.onSurface, center: true, fontSize: 11);
  }

  void _paintPolylineGraph(Canvas canvas, Size s, bool isVel) {
    final pts = (spec['pts'] as List<dynamic>?) ?? [[0, 0], [10, 100], [20, 100], [30, 0]];
    const padL = 48.0, padR = 24.0, padT = 26.0, padB = 34.0;
    final w = s.width - padL - padR;
    final h = s.height - padT - padB;
    canvas.drawLine(Offset(padL, padT), Offset(padL, padT + h), _wire);
    canvas.drawLine(Offset(padL, padT + h), Offset(padL + w, padT + h), _wire);

    double maxX = 1, maxY = 1;
    for (final p in pts) {
      maxX = math.max(maxX, (p[0] as num).toDouble());
      maxY = math.max(maxY, (p[1] as num).toDouble());
    }
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final px = padL + ((pts[i][0] as num).toDouble() / maxX) * w;
      final py = padT + h - ((pts[i][1] as num).toDouble() / maxY) * h;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
      canvas.drawCircle(Offset(px, py), 3.5, Paint()..color = scheme.primary);
    }
    canvas.drawPath(path, _accent..strokeWidth = 2.4);
    _text(canvas, Offset(padL + w / 2, s.height - 14), 'Время t, с (max=${maxX.round()})',
        scheme.onSurfaceVariant, center: true, fontSize: 10.5);
    _text(canvas, const Offset(16, 12), isVel ? 'v, мм/с' : 'Тики', scheme.primary, fontSize: 10.5, bold: true);
  }

  void _paintUltrasonic(Canvas canvas, Size s) {
    final sx = 54.0, cy = s.height / 2, wx = s.width - 54.0;
    canvas.drawRect(Rect.fromCenter(center: Offset(sx, cy), width: 32, height: 50), _accent);
    canvas.drawRect(Rect.fromLTWH(wx, 34, 14, s.height - 68), Paint()..color = scheme.outline);
    for (var r = 20.0; r < wx - sx - 20; r += 26) {
      canvas.drawArc(Rect.fromCenter(center: Offset(sx + 16, cy), width: r * 2, height: r * 1.4),
          -0.45, 0.9, false, Paint()..color = scheme.primary.withValues(alpha: 0.7)..style = PaintingStyle.stroke..strokeWidth = 1.8);
    }
    _text(canvas, Offset((sx + wx) / 2, s.height - 22), 'd = c · t / 2', scheme.primary, center: true, bold: true);
  }

  void _paintSensorFilter(Canvas canvas, Size s) {
    final raw = [42.0, 44.0, 140.0, 41.0, 43.0, 45.0];
    final med = [42.0, 44.0, 44.0, 43.0, 43.0, 43.0];
    for (var i = 0; i < raw.length - 1; i++) {
      final x1 = 40.0 + i * ((s.width - 80) / 5);
      final x2 = 40.0 + (i + 1) * ((s.width - 80) / 5);
      canvas.drawLine(Offset(x1, s.height - 30 - raw[i]), Offset(x2, s.height - 30 - raw[i + 1]),
          Paint()..color = scheme.error..strokeWidth = 1.8);
      canvas.drawLine(Offset(x1, s.height - 30 - med[i]), Offset(x2, s.height - 30 - med[i + 1]),
          Paint()..color = scheme.primary..strokeWidth = 2.6);
    }
    _text(canvas, const Offset(44, 18), 'Красный: выброс датчика  |  Зелёный: медианный фильтр',
        scheme.onSurface, fontSize: 10.5);
  }

  void _paintStepGraphs(Canvas canvas, Size s) {
    // 3 small side-by-side schematic curves: A (step), B (linear ramp), C (1st-order exp)
    final w3 = s.width / 3;
    for (var k = 0; k < 3; k++) {
      final ox = k * w3 + 22;
      final ow = w3 - 36;
      final oy = s.height - 36;
      final oh = s.height - 72;
      canvas.drawLine(Offset(ox, 28), Offset(ox, oy), _wire);
      canvas.drawLine(Offset(ox, oy), Offset(ox + ow, oy), _wire);
      final p = Path()..moveTo(ox, oy);
      if (k == 0) {
        p.lineTo(ox + ow * 0.2, oy);
        p.lineTo(ox + ow * 0.2, oy - oh * 0.8);
        p.lineTo(ox + ow, oy - oh * 0.8);
        _text(canvas, Offset(ox + ow / 2, oy + 14), 'График A', scheme.primary, center: true, bold: true);
      } else if (k == 1) {
        p.lineTo(ox + ow * 0.2, oy);
        p.quadraticBezierTo(ox + ow * 0.4, oy - oh * 0.1, ox + ow, oy - oh * 0.9);
        _text(canvas, Offset(ox + ow / 2, oy + 14), 'График B', scheme.primary, center: true, bold: true);
      } else {
        for (var i = 0; i <= 20; i++) {
          final t = i / 20.0;
          final val = t < 0.2 ? 0.0 : (1.0 - math.exp(-(t - 0.2) * 5.0));
          p.lineTo(ox + ow * t, oy - oh * 0.8 * val);
        }
        _text(canvas, Offset(ox + ow / 2, oy + 14), 'График C', scheme.primary, center: true, bold: true);
      }
      canvas.drawPath(p, _accent);
    }
  }

  void _paintLogicPuzzle(Canvas canvas, Size s) {
    final g1 = spec['gate1'] as String? ?? 'AND';
    final g2 = spec['gate2'] as String? ?? '?';
    final y = s.height / 2;
    canvas.drawLine(Offset(40, y - 20), Offset(110, y - 20), _wire);
    canvas.drawLine(Offset(40, y + 20), Offset(110, y + 20), _wire);
    _text(canvas, Offset(24, y - 20), 'A', scheme.onSurface, center: true, bold: true);
    _text(canvas, Offset(24, y + 20), 'B', scheme.onSurface, center: true, bold: true);

    canvas.drawRect(Rect.fromCenter(center: Offset(145, y), width: 70, height: 54), _accent);
    _text(canvas, Offset(145, y), g1, scheme.primary, center: true, bold: true);

    canvas.drawLine(Offset(180, y), Offset(230, y), _wire);
    canvas.drawRect(Rect.fromCenter(center: Offset(265, y), width: 70, height: 54), _accent);
    _text(canvas, Offset(265, y), g2, scheme.error, center: true, bold: true);

    canvas.drawLine(Offset(300, y), Offset(s.width - 36, y), _wire);
    _text(canvas, Offset(s.width - 20, y), 'Y', scheme.primary, center: true, bold: true);
  }

  void _paintMaze(Canvas canvas, Size s) {
    final grid = (spec['grid'] as List<dynamic>?) ??
        [
          [0, 0, 0, 1, 0],
          [1, 1, 0, 1, 0],
          [0, 0, 0, 0, 0],
          [0, 1, 1, 1, 0],
          [0, 0, 0, 0, 0],
        ];
    final finish = (spec['finish'] as List<dynamic>?) ?? [4, 0];
    final rows = grid.length;
    final cols = (grid.first as List).length;
    final cell = math.min((s.width - 40) / cols, (s.height - 28) / rows);
    final ox = (s.width - cell * cols) / 2;
    final oy = (s.height - cell * rows) / 2;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rect = Rect.fromLTWH(ox + c * cell, oy + r * cell, cell, cell);
        final isWall = grid[r][c] == 1;
        canvas.drawRect(
          rect,
          Paint()..color = isWall ? scheme.onSurface.withValues(alpha: 0.78) : scheme.surface,
        );
        canvas.drawRect(rect, Paint()..color = scheme.outlineVariant..style = PaintingStyle.stroke);
        if (r == 0 && c == 0) {
          _text(canvas, rect.center, '→', scheme.primary, fontSize: 16, center: true, bold: true);
        } else if (r == finish[0] && c == finish[1]) {
          _text(canvas, rect.center, 'Ф', scheme.error, fontSize: 15, center: true, bold: true);
        }
      }
    }
  }

  void _paintManipulatorCyl(Canvas canvas, Size s) {
    final axis = spec['axis'] as String? ?? 'OX';
    final ang = spec['angle'] ?? 120;
    final c = Offset(s.width * 0.45, s.height * 0.55);
    canvas.drawArc(Rect.fromCenter(center: c, width: 150, height: 80), 0, -math.pi * (ang / 180.0),
        true, Paint()..color = scheme.primary.withValues(alpha: 0.18));
    canvas.drawArc(Rect.fromCenter(center: c, width: 150, height: 80), 0, -math.pi * (ang / 180.0),
        true, _accent);
    canvas.drawCircle(c, 22, Paint()..color = scheme.surfaceContainerLowest);
    canvas.drawCircle(c, 22, _wire);
    _text(canvas, Offset(s.width * 0.78, s.height * 0.45), 'Ось $axis\nУгол $ang°',
        scheme.primary, center: true, bold: true);
  }

  void _paintArtag(Canvas canvas, Size s) {
    final bits = (spec['bits'] as List<dynamic>? ?? [0, 1, 0, 1]).cast<int>();
    final rotDeg = (spec['rotDeg'] as num? ?? 0).toInt();
    // 5x5 grid: border all 1. Inner 3x3:
    // (1,1)=1, (1,2)=bits[0], (1,3)=1
    // (2,1)=bits[1], (2,2)=parity, (2,3)=bits[2]
    // (3,1)=1, (3,2)=bits[3], (3,3)=0 (white orientation corner!)
    final ones = bits.where((b) => b == 1).length;
    final parity = ones.isOdd ? 1 : 0;
    final g = List.generate(5, (_) => List<int>.filled(5, 1));
    g[1][2] = bits[0];
    g[2][1] = bits[1];
    g[2][2] = parity;
    g[2][3] = bits[2];
    g[3][2] = bits[3];
    g[3][3] = 0;

    final cell = math.min(s.width, s.height) * 0.15;
    final ox = (s.width - cell * 5) / 2;
    final oy = (s.height - cell * 5) / 2;

    canvas.save();
    if (rotDeg != 0) {
      canvas.translate(s.width / 2, s.height / 2);
      canvas.rotate(rotDeg * math.pi / 180.0);
      canvas.translate(-s.width / 2, -s.height / 2);
    }
    for (var r = 0; r < 5; r++) {
      for (var c = 0; c < 5; c++) {
        final rect = Rect.fromLTWH(ox + c * cell, oy + r * cell, cell, cell);
        canvas.drawRect(rect, Paint()..color = g[r][c] == 1 ? Colors.black87 : Colors.white);
        canvas.drawRect(rect, Paint()..color = Colors.grey..style = PaintingStyle.stroke..strokeWidth = 0.8);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter oldDelegate) =>
      oldDelegate.spec != spec || oldDelegate.scheme != scheme;
}
