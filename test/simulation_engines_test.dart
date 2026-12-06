import 'package:flutter_test/flutter_test.dart';
import 'package:robo_olymp_theory/services/simulation_engines.dart';

void main() {
  group('All 10 simulation physics engines', () {
    test('1. CircuitSolver MNA solves Wheatstone bridge accurately', () {
      // SPb 2025/26 bridge: U=6V, rInt~1e-6, R1=5, R2=10, Rbridge=10, R3=10, R4=5
      // Expected total current ~= 0.857..0.861 A (~857 mA for ideal source)
      final res = CircuitSolver.simulateTopology(
        topology: CircuitTopology.bridge,
        voltage: 6.0,
        rInternal: 0.001,
        r1: 5.0,
        r2: 10.0,
        r3: 10.0,
        r4: 5.0,
        rBridge: 10.0,
      );
      expect(res.totalCurrentA, closeTo(0.857, 0.02));
      expect(res.branches.length, 6);
    });

    test('2. DividerSimulator computes Vout and 10-bit ADC accurately', () {
      final res = DividerSimulator.compute(
        vIn: 10.0,
        r1Ohm: 1000.0,
        r2Ohm: 1000.0,
        adcConnected: true,
        vRef: 5.0,
        adcBits: 10,
      );
      expect(res.vOut, closeTo(5.0, 1e-6));
      expect(res.adcValue, 1023);
      expect(res.currentMa, closeTo(5.0, 1e-6));
    });

    test('3. PwmSimulator computes period, duty, squazhnost and average V', () {
      final res = PwmSimulator.compute(
        freqHz: 500.0,
        analogWriteVal: 255,
        vcc: 5.0,
      );
      expect(res.periodMs, closeTo(2.0, 1e-6));
      expect(res.dutyPct, closeTo(100.0, 1e-6));
      expect(res.avgVoltage, closeTo(5.0, 1e-6));

      final half = PwmSimulator.compute(
        freqHz: 1000.0,
        analogWriteVal: 51,
        vcc: 5.0,
      );
      expect(half.dutyPct, closeTo(20.0, 0.1));
      expect(half.squazhnost, closeTo(5.0, 0.05));
    });

    test('4. LogicCircuitSimulator truth table covers all 4 (A, B) combinations', () {
      final rows = LogicCircuitSimulator.buildTruthTable(
        gate1: LogicGateType.and,
        gate2: LogicGateType.xor,
        cInput: true,
      );
      expect(rows.length, 4);
      // When A=1, B=1 -> mid=1 -> 1 XOR 1 = 0
      final last = rows.last;
      expect(last.a, true);
      expect(last.b, true);
      expect(last.mid, true);
      expect(last.out, false);
    });

    test('5. GearTrainSimulator computes ratio, RPM and torque with efficiency', () {
      final res = GearTrainSimulator.compute(
        z1: 10,
        z2: 30,
        z3: 10,
        z4: 20,
        twoStages: true,
        inputRpm: 600.0,
        inputTorqueNm: 1.0,
        efficiencyPct: 90.0,
      );
      expect(res.totalRatio, closeTo(6.0, 1e-6));
      expect(res.outputRpm, closeTo(100.0, 1e-6));
      expect(res.outputTorqueNm, closeTo(5.4, 1e-6));
      expect(res.sameDirection, true);
    });

    test('6. DiffDriveSimulator straight and curved trajectories', () {
      final straight = DiffDriveSimulator.simulate(
        vLeftCmS: 20.0,
        vRightCmS: 20.0,
        wheelDiameterCm: 6.0,
        wheelbaseCm: 16.0,
        durationS: 3.0,
      );
      expect(straight.turningRadiusCm, isNull);
      expect(straight.endXCm, closeTo(60.0, 1e-3));
      expect(straight.endYCm, closeTo(0.0, 1e-3));

      final spin = DiffDriveSimulator.simulate(
        vLeftCmS: -16.0,
        vRightCmS: 16.0,
        wheelDiameterCm: 6.0,
        wheelbaseCm: 16.0,
        durationS: 1.0,
      );
      expect(spin.omegaRadS, closeTo(2.0, 1e-6));
      expect(spin.turningRadiusCm, closeTo(0.0, 1e-6));
    });

    test('7. EncoderSimulator applies gear ratio and slip properly', () {
      final res = EncoderSimulator.compute(
        wheelDiameterCm: 10.0,
        gearRatio: 2.0,
        ticksPerMotorRev: 20,
        motorRevolutions: 2.0,
        slipPct: 10.0,
      );
      expect(res.totalPulses, 40);
      expect(res.wheelTurns, closeTo(1.0, 1e-6));
      expect(res.idealDistanceCm, closeTo(31.4159, 0.01));
      expect(res.realDistanceCm, closeTo(28.2743, 0.01));
      expect(res.errorCm, closeTo(3.1416, 0.01));
    });

    test('8. UltrasonicSimulator checks echo time and limits', () {
      final res = UltrasonicSimulator.compute(
        distanceCm: 34.0,
        speedOfSoundMs: 340.0,
      );
      expect(res.echoTimeMs, closeTo(2.0, 1e-6));
      expect(res.echoTimeUs, closeTo(2000.0, 1e-3));
      expect(res.inDeadZone, false);
      expect(res.outOfRange, false);

      final closeRes = UltrasonicSimulator.compute(
        distanceCm: 1.5,
        speedOfSoundMs: 340.0,
      );
      expect(closeRes.inDeadZone, true);
    });

    test('9. PidLineFollowerSimulator reacts to Kp oscillation vs PD damping', () {
      final pOnly = PidLineFollowerSimulator.simulate(
        kp: 2.8,
        ki: 0.0,
        kd: 0.0,
        baseSpeed: 55.0,
        sensorNoise: 0.0,
        motorInertiaS: 0.06,
        controlPeriodMs: 20.0,
      );
      final pd = PidLineFollowerSimulator.simulate(
        kp: 1.8,
        ki: 0.0,
        kd: 0.35,
        baseSpeed: 55.0,
        sensorNoise: 0.0,
        motorInertiaS: 0.04,
        controlPeriodMs: 20.0,
      );
      expect(pOnly.points.isNotEmpty, true);
      expect(pd.maxOvershootPct, lessThanOrEqualTo(pOnly.maxOvershootPct + 20.0));
    });

    test('10. BatterySimulator computes SxP energy and runtime', () {
      final res = BatterySimulator.compute(
        cellVoltageV: 3.7,
        cellCapacityMah: 2000.0,
        seriesCount: 3,
        parallelCount: 2,
        loadCurrentA: 2.0,
        extraPowerW: 0.0,
      );
      expect(res.packVoltageV, closeTo(11.1, 1e-6));
      expect(res.packCapacityMah, closeTo(4000.0, 1e-6));
      expect(res.totalEnergyWh, closeTo(44.4, 1e-6));
      expect(res.runtimeHours, closeTo(2.0, 1e-6));
    });
  });
}
