import 'dart:math' as math;
import '../models/task_item.dart';
import '../models/topic.dart';

enum GeneratorTemplate {
  resistorOhmAndPower,
  voltageDivider,
  adcQuantization,
  wheelRpmAndSpeed,
  encoderOdometry,
  diffDriveTwoWheels,
  gearRatioAndTorque,
  ultrasonicFlightTime,
  pwmDutyAndVoltage,
  batteryRuntime;

  String get titleRu => switch (this) {
    GeneratorTemplate.resistorOhmAndPower => 'Цепь: сопротивление, ток и мощность',
    GeneratorTemplate.voltageDivider => 'Делитель напряжения',
    GeneratorTemplate.adcQuantization => 'Разрядность АЦП и analogRead()',
    GeneratorTemplate.wheelRpmAndSpeed => 'Диаметр колеса и RPM → скорость',
    GeneratorTemplate.encoderOdometry => 'Импульсы энкодера и редуктор',
    GeneratorTemplate.diffDriveTwoWheels => 'Скорость двух колёс (R и ω)',
    GeneratorTemplate.gearRatioAndTorque => 'Передаточное отношение и момент',
    GeneratorTemplate.ultrasonicFlightTime => 'Время распространения ультразвука',
    GeneratorTemplate.pwmDutyAndVoltage => 'PWM, скважность и analogWrite',
    GeneratorTemplate.batteryRuntime => 'Аккумуляторы и время работы',
  };
}

class ParametricTaskGenerator {
  static String _fmt(double v, [int dec = 2]) {
    if ((v - v.roundToDouble()).abs() < 1e-7) return v.round().toString();
    var s = v.toStringAsFixed(dec);
    while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  static TaskItem generate(GeneratorTemplate template, int seed) {
    final rng = math.Random(seed);
    switch (template) {
      case GeneratorTemplate.resistorOhmAndPower:
        final u = [5, 9, 12, 24][rng.nextInt(4)].toDouble();
        final r1 = [100, 150, 200, 300, 470][rng.nextInt(5)].toDouble();
        final r2 = [100, 150, 200, 300, 600][rng.nextInt(5)].toDouble();
        final isParallel = rng.nextBool();
        final req = isParallel ? (r1 * r2) / (r1 + r2) : (r1 + r2);
        final iMa = (u / req) * 1000.0;
        final modeStr = isParallel ? 'параллельно' : 'последовательно';
        return TaskItem(
          id: 'gen_ohm_$seed',
          topic: TopicId.electronics,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'Два резистора $r1 Ом и $r2 Ом соединены $modeStr и подключены к источнику $u В. Найдите общий потребляемый ток цепи в миллиамперах (до десятых).',
          answer: _fmt(iMa, 1),
          unit: 'мА',
          allowedUnits: const ['мА', 'А'],
          tolerance: 0.5,
          solution:
              'Эквивалентное сопротивление R_экв = ${_fmt(req, 2)} Ом. По закону Ома I = $u / ${_fmt(req, 2)} = ${_fmt(u / req, 4)} А = ${_fmt(iMa, 1)} мА.',
          hints: const ['Сначала найдите эквивалентное сопротивление, затем примените I = U / R.'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.voltageDivider:
        final vin = [5.0, 9.0, 12.0, 15.0][rng.nextInt(4)];
        final r1 = [1000, 1500, 2200, 3300, 4700][rng.nextInt(5)].toDouble();
        final r2 = [1000, 2000, 3300, 4700, 6800][rng.nextInt(5)].toDouble();
        final vout = vin * r2 / (r1 + r2);
        return TaskItem(
          id: 'gen_div_$seed',
          topic: TopicId.electronics,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          diagramSpec: {'kind': 'divider_circuit', 'vin': vin, 'r1': r1 / 1000, 'r2': r2 / 1000, 'r3': 0.0, 'mode': 'simple_2'},
          condition:
              'К делителю напряжения ($vin В) подключены верхний резистор R1 = ${_fmt(r1, 0)} Ом и нижний R2 = ${_fmt(r2, 0)} Ом. Найдите выходное напряжение на R2 в вольтах (до сотых).',
          answer: _fmt(vout, 2),
          unit: 'В',
          allowedUnits: const ['В', 'мВ'],
          tolerance: 0.03,
          solution:
              'U_out = $vin · ${_fmt(r2, 0)} / (${_fmt(r1, 0)} + ${_fmt(r2, 0)}) = ${_fmt(vout, 2)} В.',
          hints: const ['U_out = U_in · R2 / (R1 + R2).'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.adcQuantization:
        final bits = [8, 10, 12][rng.nextInt(3)];
        final vref = bits == 12 ? 3.3 : 5.0;
        final maxCode = (1 << bits) - 1;
        final uIn = (0.4 + rng.nextInt(25) * 0.1).clamp(0.3, vref - 0.2);
        final uRounded = double.parse(uIn.toStringAsFixed(2));
        final adc = ((uRounded / vref) * maxCode).round();
        return TaskItem(
          id: 'gen_adc_$seed',
          topic: TopicId.arduinoMcu,
          difficulty: DifficultyLevel.basic,
          type: TaskType.numberInput,
          condition:
              'АЦП микроконтроллера имеет разрядность $bits бит и опорное напряжение $vref В. На вход подано напряжение $uRounded В. Какое целое значение (с округлением до ближайшего целого) вернёт АЦП?',
          answer: adc.toString(),
          tolerance: 1.0,
          solution:
              'Максимум шкалы: 2^$bits - 1 = $maxCode. Код: ($uRounded / $vref) · $maxCode ≈ $adc.',
          hints: const ['Умножьте отношение U_вх / V_ref на (2^N - 1).'],
          points: 1,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.wheelRpmAndSpeed:
        final dCm = [5, 6, 8, 10, 12, 15][rng.nextInt(6)].toDouble();
        final rpm = [60, 90, 120, 150, 180, 240][rng.nextInt(6)].toDouble();
        final vMs = 3.14 * (dCm / 100.0) * (rpm / 60.0);
        return TaskItem(
          id: 'gen_wheel_$seed',
          topic: TopicId.mechanics,
          difficulty: DifficultyLevel.basic,
          type: TaskType.numberWithUnit,
          condition:
              'Колесо диаметром ${_fmt(dCm, 0)} см вращается с частотой ${_fmt(rpm, 0)} об/мин (π ≈ 3.14). Найдите линейную скорость центра колеса в м/с (до сотых).',
          answer: _fmt(vMs, 2),
          unit: 'м/с',
          allowedUnits: const ['м/с', 'см/с'],
          tolerance: 0.02,
          solution:
              'Длина окружности L = 3.14 · ${_fmt(dCm / 100, 2)} = ${_fmt(3.14 * dCm / 100, 4)} м. За секунду совершается ${_fmt(rpm / 60, 2)} об/с → v = ${_fmt(vMs, 2)} м/с.',
          hints: const ['Переведите диаметр в метры, а RPM в об/с (разделив на 60).'],
          points: 1,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.encoderOdometry:
        final nMotor = [12, 16, 20, 24][rng.nextInt(4)];
        final gear = [10, 20, 30, 50][rng.nextInt(4)];
        final dCm = [4, 5, 6, 8][rng.nextInt(4)];
        final ticks = (2 + rng.nextInt(6)) * nMotor * gear ~/ 2;
        final distCm = (ticks / (nMotor * gear)) * 3.14 * dCm;
        return TaskItem(
          id: 'gen_enc_$seed',
          topic: TopicId.mobileRobotics,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'Энкодер на валу мотора выдаёт $nMotor импульсов за оборот, редуктор имеет передаточное отношение $gear:1, диаметр колеса $dCm см (π ≈ 3.14). Энкодер насчитал $ticks импульсов. Какой путь проехало колесо (в см, до сотых)?',
          answer: _fmt(distCm, 2),
          unit: 'см',
          allowedUnits: const ['см', 'мм', 'м'],
          tolerance: 0.2,
          solution:
              'На 1 оборот колеса приходится $nMotor · $gear = ${nMotor * gear} тиков. Число оборотов колеса: $ticks / ${nMotor * gear} = ${_fmt(ticks / (nMotor * gear), 2)}. Путь: ${_fmt(distCm, 2)} см.',
          hints: const ['Разделите число импульсов на (N_мотора · i_редуктора) и умножьте на πD.'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.diffDriveTwoWheels:
        final bCm = [16, 20, 24, 30][rng.nextInt(4)].toDouble();
        final vL = [10, 15, 20, 25][rng.nextInt(4)].toDouble();
        final vR = vL + [10, 15, 20, 30][rng.nextInt(4)].toDouble();
        final rCm = (bCm / 2.0) * (vR + vL) / (vR - vL);
        return TaskItem(
          id: 'gen_diff_$seed',
          topic: TopicId.mobileRobotics,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'Робот с колеёй B = ${_fmt(bCm, 0)} см едет так, что левое колесо имеет скорость ${_fmt(vL, 0)} см/с, а правое — ${_fmt(vR, 0)} см/с. Найдите радиус окружности, по которой движется центр робота (в см, до десятых).',
          answer: _fmt(rCm, 1),
          unit: 'см',
          allowedUnits: const ['см', 'м'],
          tolerance: 0.2,
          solution:
              'R = (B/2) · (vR + vL) / (vR - vL) = ${_fmt(bCm / 2, 1)} · ${_fmt(vR + vL, 0)} / ${_fmt(vR - vL, 0)} = ${_fmt(rCm, 1)} см.',
          hints: const ['Используйте формулу R = (B / 2) · (vR + vL) / (vR - vL).'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.gearRatioAndTorque:
        final z1 = [8, 10, 12][rng.nextInt(3)];
        final z2 = [24, 32, 40][rng.nextInt(3)];
        final z3 = [10, 12, 15][rng.nextInt(3)];
        final z4 = [30, 40, 45][rng.nextInt(3)];
        final etaPct = [70, 75, 80, 85, 90][rng.nextInt(5)];
        final mIn = [0.1, 0.2, 0.3, 0.5][rng.nextInt(4)];
        final ratio = (z2 / z1) * (z4 / z3);
        final mOut = mIn * ratio * (etaPct / 100.0);
        return TaskItem(
          id: 'gen_gear_$seed',
          topic: TopicId.mechanics,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'На мотор с моментом $mIn Н·м установлен двухступенчатый редуктор: $z1→$z2 и $z3→$z4 зубьев с общим КПД $etaPct%. Найдите выходной крутящий момент в Н·м (до сотых).',
          answer: _fmt(mOut, 2),
          unit: 'Н·м',
          allowedUnits: const ['Н·м'],
          tolerance: 0.05,
          solution:
              'Передаточное отношение i = ($z2/$z1)·($z4/$z3) = ${_fmt(ratio, 2)}. Выходной момент: $mIn · ${_fmt(ratio, 2)} · ${etaPct / 100} = ${_fmt(mOut, 2)} Н·м.',
          hints: const ['M_вых = M_вх · i · η.'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.ultrasonicFlightTime:
        final c = [331, 340, 343][rng.nextInt(3)];
        final dCm = 20 + rng.nextInt(180);
        final tUs = (2 * (dCm / 100.0) / c) * 1e6;
        return TaskItem(
          id: 'gen_us_$seed',
          topic: TopicId.sensors,
          difficulty: DifficultyLevel.basic,
          type: TaskType.numberWithUnit,
          condition:
              'Ультразвуковой дальномер стоит на расстоянии $dCm см от плоской стены (скорость звука c = $c м/с). Сколько микросекунд (округлите до целых) займёт полёт звука туда и обратно?',
          answer: tUs.round().toString(),
          unit: 'мкс',
          allowedUnits: const ['мкс', 'мс'],
          tolerance: 3.0,
          solution:
              't = 2 · ${dCm / 100} / $c · 10⁶ = ${tUs.round()} мкс.',
          hints: const ['Не забудьте умножить расстояние на 2 и перевести с в мкс.'],
          points: 1,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.pwmDutyAndVoltage:
        final val = 30 + rng.nextInt(210);
        final freq = [490, 980, 1000, 2000][rng.nextInt(4)];
        final dutyPct = (val / 255.0) * 100.0;
        final tauUs = (1e6 / freq) * (val / 255.0);
        return TaskItem(
          id: 'gen_pwm_$seed',
          topic: TopicId.arduinoMcu,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'ШИМ-канал работает на частоте $freq Гц с командой analogWrite(pin, $val) (8 бит: 0..255). Найдите длительность высокого импульса τ за один период в микросекундах (до целых).',
          answer: tauUs.round().toString(),
          unit: 'мкс',
          allowedUnits: const ['мкс', 'мс'],
          tolerance: 2.0,
          solution:
              'Период T = 10⁶ / $freq = ${_fmt(1e6 / freq, 1)} мкс. Заполнение D = $val / 255 ≈ ${_fmt(dutyPct, 1)}%. Импульс τ = T · D ≈ ${tauUs.round()} мкс.',
          hints: const ['Найдите период T = 1/f в мкс и умножьте на (val / 255).'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );

      case GeneratorTemplate.batteryRuntime:
        final sCells = [2, 3, 4][rng.nextInt(3)];
        final pCells = [1, 2][rng.nextInt(2)];
        final cellMah = [2000, 2500, 3000][rng.nextInt(3)];
        final iLoad = [1.5, 2.0, 2.5, 3.0][rng.nextInt(4)];
        final totalMah = cellMah * pCells;
        final hours = (totalMah / 1000.0) / iLoad;
        final mins = hours * 60.0;
        return TaskItem(
          id: 'gen_bat_$seed',
          topic: TopicId.advancedSystems,
          difficulty: DifficultyLevel.district,
          type: TaskType.numberWithUnit,
          condition:
              'Аккумуляторная сборка ${sCells}S${pCells}P собрана из ячеек 3.7 В, $cellMah мА·ч. Робот потребляет постоянный ток $iLoad А. На сколько минут автономной работы хватит заряда (до целых)?',
          answer: mins.round().toString(),
          unit: 'мин',
          allowedUnits: const ['мин', 'ч'],
          tolerance: 1.0,
          solution:
              'При схеме ${sCells}S${pCells}P ёмкость умножается на число параллельных веток ($pCells): C = $totalMah мА·ч = ${totalMah / 1000} А·ч. Время: ${totalMah / 1000} / $iLoad · 60 = ${mins.round()} мин.',
          hints: const ['Последовательное соединение S повышает напряжение, а ёмкость (А·ч) повышает только P!'],
          points: 2,
          source: 'Генератор (seed=$seed)',
          year: '2026/27',
          region: 'Генератор',
          isGenerated: true,
          generatorSeed: seed,
        );
    }
  }
}
