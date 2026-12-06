import 'dart:math' as math;

/// 1. Electric Circuit MNA (Modified Nodal Analysis) Solver
enum CircuitTopology { series, parallel, mixed, bridge }

class CircuitBranchResult {
  final String label;
  final double resistance;
  final double currentA;
  final double voltageDropV;
  final double powerW;
  final int fromNode;
  final int toNode;

  const CircuitBranchResult({
    required this.label,
    required this.resistance,
    required this.currentA,
    required this.voltageDropV,
    required this.powerW,
    required this.fromNode,
    required this.toNode,
  });
}

class CircuitSimResult {
  final List<double> nodeVoltages; // node 0 = GND (0V), 1..N
  final double totalCurrentA;
  final double equivalentResistance;
  final double totalPowerW;
  final List<CircuitBranchResult> branches;

  const CircuitSimResult({
    required this.nodeVoltages,
    required this.totalCurrentA,
    required this.equivalentResistance,
    required this.totalPowerW,
    required this.branches,
  });
}

class CircuitSolver {
  /// General MNA solver for resistive networks with 1 ideal voltage source (pos->neg).
  static List<double> solveNodalVoltages({
    required int nodeCount,
    required List<(int n1, int n2, double r)> resistors,
    required int sourcePosNode,
    required int sourceNegNode,
    required double sourceVoltage,
  }) {
    final sz = nodeCount + 1;
    final a = List.generate(sz, (_) => List<double>.filled(sz, 0.0));
    final b = List<double>.filled(sz, 0.0);

    for (final (n1, n2, r) in resistors) {
      final safeR = math.max(1e-6, r);
      final g = 1.0 / safeR;
      if (n1 > 0) a[n1 - 1][n1 - 1] += g;
      if (n2 > 0) a[n2 - 1][n2 - 1] += g;
      if (n1 > 0 && n2 > 0) {
        a[n1 - 1][n2 - 1] -= g;
        a[n2 - 1][n1 - 1] -= g;
      }
    }

    final srcIdx = nodeCount;
    if (sourcePosNode > 0) {
      a[sourcePosNode - 1][srcIdx] += 1.0;
      a[srcIdx][sourcePosNode - 1] += 1.0;
    }
    if (sourceNegNode > 0) {
      a[sourceNegNode - 1][srcIdx] -= 1.0;
      a[srcIdx][sourceNegNode - 1] -= 1.0;
    }
    b[srcIdx] = sourceVoltage;

    // Gauss-Jordan with partial pivoting
    for (var col = 0; col < sz; col++) {
      var piv = col;
      for (var r = col + 1; r < sz; r++) {
        if (a[r][col].abs() > a[piv][col].abs()) piv = r;
      }
      final tmpRow = a[col];
      a[col] = a[piv];
      a[piv] = tmpRow;
      final tmpB = b[col];
      b[col] = b[piv];
      b[piv] = tmpB;

      final div = a[col][col];
      if (div.abs() < 1e-12) continue;
      for (var j = col; j < sz; j++) {
        a[col][j] /= div;
      }
      b[col] /= div;

      for (var r = 0; r < sz; r++) {
        if (r != col && a[r][col].abs() > 1e-15) {
          final factor = a[r][col];
          for (var j = col; j < sz; j++) {
            a[r][j] -= factor * a[col][j];
          }
          b[r] -= factor * b[col];
        }
      }
    }
    return [0.0, ...b.take(nodeCount)];
  }

  static CircuitSimResult simulateTopology({
    required CircuitTopology topology,
    required double voltage,
    required double rInternal,
    required double r1,
    required double r2,
    required double r3,
    double r4 = 100.0,
    double rBridge = 200.0,
  }) {
    final safeInt = math.max(0.001, rInternal);
    switch (topology) {
      case CircuitTopology.series:
        // Nodes: 1=source+, 2=after rInt, 3=between R1/R2, 4=between R2/R3, 0=GND
        final res = <(int, int, double)>[
          (1, 2, safeInt),
          (2, 3, r1),
          (3, 4, r2),
          (4, 0, r3),
        ];
        final v = solveNodalVoltages(
          nodeCount: 4,
          resistors: res,
          sourcePosNode: 1,
          sourceNegNode: 0,
          sourceVoltage: voltage,
        );
        return _buildResult(v, voltage, [
          ('r_вн', 1, 2, safeInt),
          ('R1', 2, 3, r1),
          ('R2', 3, 4, r2),
          ('R3', 4, 0, r3),
        ]);

      case CircuitTopology.parallel:
        // Nodes: 1=source+, 2=top bus, 0=GND
        final res = <(int, int, double)>[
          (1, 2, safeInt),
          (2, 0, r1),
          (2, 0, r2),
          (2, 0, r3),
        ];
        final v = solveNodalVoltages(
          nodeCount: 2,
          resistors: res,
          sourcePosNode: 1,
          sourceNegNode: 0,
          sourceVoltage: voltage,
        );
        return _buildResult(v, voltage, [
          ('r_вн', 1, 2, safeInt),
          ('R1', 2, 0, r1),
          ('R2', 2, 0, r2),
          ('R3', 2, 0, r3),
        ]);

      case CircuitTopology.mixed:
        // R1 series with (R2 || R3)
        final res = <(int, int, double)>[
          (1, 2, safeInt),
          (2, 3, r1),
          (3, 0, r2),
          (3, 0, r3),
        ];
        final v = solveNodalVoltages(
          nodeCount: 3,
          resistors: res,
          sourcePosNode: 1,
          sourceNegNode: 0,
          sourceVoltage: voltage,
        );
        return _buildResult(v, voltage, [
          ('r_вн', 1, 2, safeInt),
          ('R1', 2, 3, r1),
          ('R2', 3, 0, r2),
          ('R3', 3, 0, r3),
        ]);

      case CircuitTopology.bridge:
        // Wheatstone / CPMK Breadboard bridge:
        // 1=source+, 2=top(A), 3=left(B), 4=right(C), 0=GND
        final res = <(int, int, double)>[
          (1, 2, safeInt),
          (2, 3, r1),
          (2, 4, r2),
          (3, 4, rBridge),
          (3, 0, r3),
          (4, 0, r4),
        ];
        final v = solveNodalVoltages(
          nodeCount: 4,
          resistors: res,
          sourcePosNode: 1,
          sourceNegNode: 0,
          sourceVoltage: voltage,
        );
        return _buildResult(v, voltage, [
          ('r_вн', 1, 2, safeInt),
          ('R1(AB)', 2, 3, r1),
          ('R2(AC)', 2, 4, r2),
          ('Rмост(BC)', 3, 4, rBridge),
          ('R3(BD)', 3, 0, r3),
          ('R4(CD)', 4, 0, r4),
        ]);
    }
  }

  static CircuitSimResult _buildResult(
    List<double> v,
    double srcVoltage,
    List<(String, int, int, double)> specs,
  ) {
    final branches = <CircuitBranchResult>[];
    for (final (label, n1, n2, r) in specs) {
      final drop = v[n1] - v[n2];
      final i = drop / r;
      final p = i * i * r;
      branches.add(
        CircuitBranchResult(
          label: label,
          resistance: r,
          currentA: i,
          voltageDropV: drop,
          powerW: p,
          fromNode: n1,
          toNode: n2,
        ),
      );
    }
    final iTot = branches.first.currentA; // current out of source through r_int
    final rEq = iTot.abs() > 1e-9 ? (srcVoltage / iTot) : double.infinity;
    final pTot = srcVoltage * iTot;
    return CircuitSimResult(
      nodeVoltages: v,
      totalCurrentA: iTot,
      equivalentResistance: rEq,
      totalPowerW: pTot,
      branches: branches,
    );
  }
}

/// 2. Voltage Divider + Arduino ADC
class DividerSimResult {
  final double vOut;
  final double currentMa;
  final int adcValue;
  final int maxAdcCode;
  final double quantizationStepMv;

  const DividerSimResult({
    required this.vOut,
    required this.currentMa,
    required this.adcValue,
    required this.maxAdcCode,
    required this.quantizationStepMv,
  });
}

class DividerSimulator {
  static DividerSimResult compute({
    required double vIn,
    required double r1Ohm,
    required double r2Ohm,
    bool adcConnected = true,
    double vRef = 5.0,
    int adcBits = 10,
  }) {
    final rTot = math.max(1.0, r1Ohm + r2Ohm);
    final vOut = vIn * r2Ohm / rTot;
    final currentMa = (vIn / rTot) * 1000.0;
    final maxCode = (1 << adcBits) - 1;
    final clampedV = vOut.clamp(0.0, vRef);
    final adcVal = adcConnected ? ((clampedV / vRef) * maxCode).round() : 0;
    final stepMv = (vRef / maxCode) * 1000.0;
    return DividerSimResult(
      vOut: vOut,
      currentMa: currentMa,
      adcValue: adcVal,
      maxAdcCode: maxCode,
      quantizationStepMv: stepMv,
    );
  }
}

/// 3. PWM Simulator
class PwmSimResult {
  final double periodMs;
  final double highUs;
  final double lowUs;
  final double dutyFraction;
  final double dutyPct;
  final double squazhnost; // S = T / tau
  final double avgVoltage;

  const PwmSimResult({
    required this.periodMs,
    required this.highUs,
    required this.lowUs,
    required this.dutyFraction,
    required this.dutyPct,
    required this.squazhnost,
    required this.avgVoltage,
  });
}

class PwmSimulator {
  static PwmSimResult compute({
    required double freqHz,
    required int analogWriteVal,
    double vcc = 5.0,
  }) {
    final clamped = analogWriteVal.clamp(0, 255);
    final periodUs = 1e6 / math.max(1.0, freqHz);
    final d = clamped / 255.0;
    final highUs = periodUs * d;
    final lowUs = periodUs - highUs;
    final s = d > 1e-6 ? 1.0 / d : double.infinity;
    return PwmSimResult(
      periodMs: periodUs / 1000.0,
      highUs: highUs,
      lowUs: lowUs,
      dutyFraction: d,
      dutyPct: d * 100.0,
      squazhnost: s,
      avgVoltage: vcc * d,
    );
  }
}

/// 4. Logic Gate Engine
enum LogicGateType {
  and('AND (И)'),
  or('OR (ИЛИ)'),
  not('NOT (НЕ)'),
  xor('XOR (⊕)'),
  nand('NAND (И-НЕ)'),
  nor('NOR (ИЛИ-НЕ)');

  final String label;
  const LogicGateType(this.label);

  bool eval(bool a, bool b) => switch (this) {
    LogicGateType.and => a && b,
    LogicGateType.or => a || b,
    LogicGateType.not => !a,
    LogicGateType.xor => a != b,
    LogicGateType.nand => !(a && b),
    LogicGateType.nor => !(a || b),
  };
}

class LogicTruthRow {
  final bool a;
  final bool b;
  final bool mid;
  final bool out;
  const LogicTruthRow(this.a, this.b, this.mid, this.out);
}

class LogicCircuitSimulator {
  static List<LogicTruthRow> buildTruthTable({
    required LogicGateType gate1,
    required LogicGateType gate2,
    bool cInput = true,
  }) {
    final rows = <LogicTruthRow>[];
    for (final a in [false, true]) {
      for (final b in [false, true]) {
        final mid = gate1.eval(a, b);
        final out = gate2.eval(mid, cInput);
        rows.add(LogicTruthRow(a, b, mid, out));
      }
    }
    return rows;
  }
}

/// 5. Gears & Gearbox Simulator
class GearSimResult {
  final double totalRatio;
  final double outputRpm;
  final double outputOmegaRadS;
  final double outputTorqueNm;
  final bool sameDirection;

  const GearSimResult({
    required this.totalRatio,
    required this.outputRpm,
    required this.outputOmegaRadS,
    required this.outputTorqueNm,
    required this.sameDirection,
  });
}

class GearTrainSimulator {
  static GearSimResult compute({
    required int z1,
    required int z2,
    required int z3,
    required int z4,
    required bool twoStages,
    required double inputRpm,
    required double inputTorqueNm,
    required double efficiencyPct,
  }) {
    final ratio1 = z2 / math.max(1, z1);
    final ratio2 = twoStages ? (z4 / math.max(1, z3)) : 1.0;
    final totalRatio = ratio1 * ratio2;
    final outRpm = inputRpm / totalRatio;
    final omega = (2 * math.pi * outRpm) / 60.0;
    final outTorque = inputTorqueNm * totalRatio * (efficiencyPct / 100.0);
    // 1 stage flips direction once (false), 2 stages flips twice (true)
    return GearSimResult(
      totalRatio: totalRatio,
      outputRpm: outRpm,
      outputOmegaRadS: omega,
      outputTorqueNm: outTorque,
      sameDirection: twoStages,
    );
  }
}

/// 6. Differential Drive Robot Simulator
class RobotPose {
  final double xCm;
  final double yCm;
  final double thetaRad;
  const RobotPose(this.xCm, this.yCm, this.thetaRad);
}

class DiffDriveResult {
  final List<RobotPose> path;
  final double linearSpeedCmS;
  final double omegaRadS;
  final double? turningRadiusCm; // null if straight line
  final double endXCm;
  final double endYCm;
  final double endAngleDeg;

  const DiffDriveResult({
    required this.path,
    required this.linearSpeedCmS,
    required this.omegaRadS,
    required this.turningRadiusCm,
    required this.endXCm,
    required this.endYCm,
    required this.endAngleDeg,
  });
}

class DiffDriveSimulator {
  static DiffDriveResult simulate({
    required double vLeftCmS,
    required double vRightCmS,
    required double wheelDiameterCm,
    required double wheelbaseCm,
    required double durationS,
    int steps = 120,
  }) {
    final safeB = math.max(1.0, wheelbaseCm);
    final v = (vLeftCmS + vRightCmS) / 2.0;
    final omega = (vRightCmS - vLeftCmS) / safeB;
    final double? radius = omega.abs() < 1e-6 ? null : v / omega;

    final path = <RobotPose>[const RobotPose(0, 0, 0)];
    var x = 0.0;
    var y = 0.0;
    var theta = 0.0;
    final dt = durationS / steps;

    for (var i = 0; i < steps; i++) {
      if (omega.abs() < 1e-6) {
        x += v * math.cos(theta) * dt;
        y += v * math.sin(theta) * dt;
      } else {
        final dTheta = omega * dt;
        final iccR = v / omega;
        x += iccR * (math.sin(theta + dTheta) - math.sin(theta));
        y += iccR * (math.cos(theta) - math.cos(theta + dTheta));
        theta += dTheta;
      }
      path.add(RobotPose(x, y, theta));
    }

    return DiffDriveResult(
      path: path,
      linearSpeedCmS: v,
      omegaRadS: omega,
      turningRadiusCm: radius,
      endXCm: x,
      endYCm: y,
      endAngleDeg: theta * 180.0 / math.pi,
    );
  }
}

/// 7. Encoder Simulator
class EncoderSimResult {
  final int totalPulses;
  final double idealDistanceCm;
  final double realDistanceCm;
  final double errorCm;
  final double wheelTurns;
  final double wheelAngleDeg;

  const EncoderSimResult({
    required this.totalPulses,
    required this.idealDistanceCm,
    required this.realDistanceCm,
    required this.errorCm,
    required this.wheelTurns,
    required this.wheelAngleDeg,
  });
}

class EncoderSimulator {
  static EncoderSimResult compute({
    required double wheelDiameterCm,
    required double gearRatio,
    required int ticksPerMotorRev,
    required double motorRevolutions,
    required double slipPct,
  }) {
    final pulses = (motorRevolutions * ticksPerMotorRev).round();
    final wheelTurns = motorRevolutions / math.max(0.01, gearRatio);
    final idealDist = wheelTurns * math.pi * wheelDiameterCm;
    final realDist = idealDist * (1.0 - slipPct / 100.0);
    return EncoderSimResult(
      totalPulses: pulses,
      idealDistanceCm: idealDist,
      realDistanceCm: realDist,
      errorCm: (idealDist - realDist).abs(),
      wheelTurns: wheelTurns,
      wheelAngleDeg: wheelTurns * 360.0,
    );
  }
}

/// 8. Ultrasonic HC-SR04 Simulator
class UltrasonicSimResult {
  final double echoTimeUs;
  final double echoTimeMs;
  final double maxRateHz;
  final bool inDeadZone;
  final bool outOfRange;

  const UltrasonicSimResult({
    required this.echoTimeUs,
    required this.echoTimeMs,
    required this.maxRateHz,
    required this.inDeadZone,
    required this.outOfRange,
  });
}

class UltrasonicSimulator {
  static UltrasonicSimResult compute({
    required double distanceCm,
    required double speedOfSoundMs,
  }) {
    final dM = distanceCm / 100.0;
    final tSec = (2.0 * dM) / math.max(1.0, speedOfSoundMs);
    final tUs = tSec * 1e6;
    return UltrasonicSimResult(
      echoTimeUs: tUs,
      echoTimeMs: tSec * 1000.0,
      maxRateHz: tSec > 1e-6 ? 1.0 / tSec : 1000.0,
      inDeadZone: distanceCm < 2.0,
      outOfRange: distanceCm > 400.0,
    );
  }
}

/// 9. PID Line-Follower Physics Simulator
class PidStepPoint {
  final double timeS;
  final double error;
  final double controlU;
  final double leftMotor;
  final double rightMotor;
  final double positionMm;

  const PidStepPoint({
    required this.timeS,
    required this.error,
    required this.controlU,
    required this.leftMotor,
    required this.rightMotor,
    required this.positionMm,
  });
}

class PidSimResult {
  final List<PidStepPoint> points;
  final double maxOvershootPct;
  final double steadyErrorMm;
  final int zeroCrossings;

  const PidSimResult({
    required this.points,
    required this.maxOvershootPct,
    required this.steadyErrorMm,
    required this.zeroCrossings,
  });
}

class PidLineFollowerSimulator {
  static PidSimResult simulate({
    required double kp,
    required double ki,
    required double kd,
    required double baseSpeed,
    required double sensorNoise,
    required double motorInertiaS,
    required double controlPeriodMs,
    double initialOffsetMm = 30.0,
    double durationS = 3.0,
  }) {
    final dt = math.max(0.005, controlPeriodMs / 1000.0);
    final nSteps = (durationS / dt).round().clamp(10, 600);
    final rng = math.Random(42);

    var yPos = initialOffsetMm; // lateral offset from line (target = 0)
    var latVel = 0.0;
    var integral = 0.0;
    var prevErr = 0.0 - yPos;
    var filteredU = 0.0;

    final pts = <PidStepPoint>[];
    var minPos = initialOffsetMm;
    var crossings = 0;
    var prevSign = yPos >= 0;

    for (var i = 0; i <= nSteps; i++) {
      final t = i * dt;
      final noise = sensorNoise > 0 ? (rng.nextDouble() * 2 - 1) * sensorNoise : 0.0;
      final measuredY = yPos + noise;
      final err = 0.0 - measuredY;

      integral = (integral + err * dt).clamp(-200.0, 200.0);
      final deriv = i == 0 ? 0.0 : (err - prevErr) / dt;
      final rawU = kp * err + ki * integral + kd * deriv;
      prevErr = err;

      // Motor 1st-order inertia
      final tau = math.max(0.005, motorInertiaS);
      final alpha = dt / (tau + dt);
      filteredU += alpha * (rawU - filteredU);

      final left = (baseSpeed - filteredU).clamp(-100.0, 100.0);
      final right = (baseSpeed + filteredU).clamp(-100.0, 100.0);

      // Lateral acceleration proportional to differential steering drive
      final steerAcc = (left - right) * 0.35; // mm/s^2 scaling
      latVel = (latVel + steerAcc * dt) * 0.92; // slight lateral damping
      yPos += latVel * dt;

      if (yPos < minPos) minPos = yPos;
      final curSign = yPos >= 0;
      if (curSign != prevSign) {
        crossings++;
        prevSign = curSign;
      }

      pts.add(
        PidStepPoint(
          timeS: t,
          error: err,
          controlU: filteredU,
          leftMotor: left,
          rightMotor: right,
          positionMm: yPos,
        ),
      );
    }

    final overshootPct = minPos < 0
        ? ((-minPos) / math.max(1.0, initialOffsetMm)) * 100.0
        : 0.0;

    return PidSimResult(
      points: pts,
      maxOvershootPct: overshootPct,
      steadyErrorMm: yPos.abs(),
      zeroCrossings: crossings,
    );
  }
}

/// 10. Battery Pack Simulator
class BatterySimResult {
  final double packVoltageV;
  final double packCapacityMah;
  final double totalEnergyWh;
  final double totalPowerW;
  final double totalCurrentA;
  final double runtimeHours;
  final double runtimeMinutes;

  const BatterySimResult({
    required this.packVoltageV,
    required this.packCapacityMah,
    required this.totalEnergyWh,
    required this.totalPowerW,
    required this.totalCurrentA,
    required this.runtimeHours,
    required this.runtimeMinutes,
  });
}

class BatterySimulator {
  static BatterySimResult compute({
    required double cellVoltageV,
    required double cellCapacityMah,
    required int seriesCount,
    required int parallelCount,
    required double loadCurrentA,
    required double extraPowerW,
  }) {
    final packV = cellVoltageV * math.max(1, seriesCount);
    final packMah = cellCapacityMah * math.max(1, parallelCount);
    final energyWh = packV * (packMah / 1000.0);
    final powerW = packV * loadCurrentA + extraPowerW;
    final effCurrent = packV > 0 ? powerW / packV : 0.0;
    final hours = powerW > 1e-6 ? energyWh / powerW : 0.0;
    return BatterySimResult(
      packVoltageV: packV,
      packCapacityMah: packMah,
      totalEnergyWh: energyWh,
      totalPowerW: powerW,
      totalCurrentA: effCurrent,
      runtimeHours: hours,
      runtimeMinutes: hours * 60.0,
    );
  }
}
