// T76.6-T76.8: the entry form in feet, psi, °F and lb (ui-spec §5.4).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/manual_dive_draft.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

final _start = DateTime.utc(2026, 11, 14, 10, 42);

final _dive = Dive(
  id: 'x',
  diverId: 'd',
  source: DiveSource.diveComputer,
  sourceId: 'eon-1',
  start: _start,
  durationS: 2827,
  maxDepthM: 18.43,
  avgDepthM: 10.07,
  minTemperatureC: 21.4,
  weightKg: 6,
  tanks: const [
    DiveTank(
      index: 0,
      volumeL: 11.1,
      startPressureBar: 201.3,
      endPressureBar: 59.6,
    ),
  ],
);

ManualDiveDraft _draft({
  String maxDepth = '60',
  String avgDepth = '',
  String temperature = '',
  String startPressure = '',
  String endPressure = '',
  String weight = '',
}) => ManualDiveDraft(
  units: UnitSystem.imperial,
  start: _start,
  duration: '47',
  maxDepth: maxDepth,
  avgDepth: avgDepth,
  temperature: temperature,
  startPressure: startPressure,
  endPressure: endPressure,
  weight: weight,
);

void main() {
  test('T76.6 a stored dive shows in imperial units', () {
    final d = ManualDiveDraft.fromDive(
      _dive,
      decimalSeparator: '.',
      units: UnitSystem.imperial,
    );
    expect(d.units, UnitSystem.imperial);
    expect(d.maxDepth, '60.5');
    expect(d.avgDepth, '33');
    expect(d.temperature, '70.5');
    expect(d.startPressure, '2920');
    expect(d.endPressure, '864');
    expect(d.weight, '13.2');
    expect(d.tankVolume, '11.1', reason: 'no working pressure: litres');
  });

  test('T76.6 fields left alone keep the exact value', () {
    for (final separator in ['.', ',']) {
      final shown = ManualDiveDraft.fromDive(
        _dive,
        decimalSeparator: separator,
        units: UnitSystem.imperial,
      );
      // So the test does not pass by showing bar.
      expect(shown.startPressure, '2920');
      final saved = shown.toDive(diverId: 'd', original: _dive);
      expect(saved.maxDepthM, 18.43);
      expect(saved.avgDepthM, 10.07);
      expect(saved.minTemperatureC, 21.4);
      expect(saved.weightKg, 6);
      expect(saved.durationS, 2827);
      expect(saved.tanks.single.volumeL, 11.1);
      expect(saved.tanks.single.startPressureBar, 201.3);
      expect(saved.tanks.single.endPressureBar, 59.6);
    }
  });

  test('T76.7 typed values are stored in SI and shown again as typed', () {
    final saved = _draft(
      maxDepth: '60',
      avgDepth: '33.5',
      temperature: '75',
      startPressure: '3000',
      endPressure: '500',
      weight: '13',
    ).toDive(diverId: 'd');
    expect(saved.maxDepthM, closeTo(18.288, 1e-6));
    expect(saved.avgDepthM, closeTo(10.2108, 1e-6));
    expect(saved.minTemperatureC, closeTo(23.888889, 1e-6));
    expect(saved.tanks.single.startPressureBar, closeTo(206.8427, 1e-3));
    expect(saved.tanks.single.endPressureBar, closeTo(34.4738, 1e-3));
    expect(saved.weightKg, closeTo(5.896701, 1e-6));

    final again = ManualDiveDraft.fromDive(
      saved,
      decimalSeparator: '.',
      units: UnitSystem.imperial,
    );
    expect(again.maxDepth, '60');
    expect(again.avgDepth, '33.5');
    expect(again.temperature, '75');
    expect(again.startPressure, '3000');
    expect(again.endPressure, '500');
    expect(again.weight, '13');
  });

  group('T76.8 limits', () {
    test('the limits themselves are fine', () {
      expect(
        _draft(
          maxDepth: '1148',
          temperature: '113',
          startPressure: '5801',
          endPressure: '0',
          weight: '88',
        ).validate(),
        isEmpty,
      );
      expect(_draft(temperature: '23').validate(), isEmpty);
    });

    // 400 bar shows as 5802 psi, 40 kg as 88.2 lb: a little too much when
    // typed, but fine when left alone.
    test('stored values at the limit can be saved unchanged', () {
      final atLimit = Dive(
        diverId: 'd',
        source: DiveSource.manual,
        start: _start,
        durationS: 2820,
        maxDepthM: 350,
        weightKg: 40,
        tanks: const [DiveTank(index: 0, startPressureBar: 400)],
      );
      final shown = ManualDiveDraft.fromDive(
        atLimit,
        units: UnitSystem.imperial,
      );
      expect(shown.startPressure, '5802');
      expect(shown.validate(), isNotEmpty);
      expect(shown.validate(original: atLimit), isEmpty);
      final saved = shown.toDive(diverId: 'd', original: atLimit);
      expect(saved.tanks.single.startPressureBar, 400);
      expect(saved.weightKg, 40);
      expect(saved.maxDepthM, 350);
    });

    for (final (name, draft, field, error) in [
      (
        '1149 ft',
        _draft(maxDepth: '1149'),
        ManualDiveField.maxDepth,
        ManualDiveError.depthOutOfRange,
      ),
      (
        '5802 psi',
        _draft(startPressure: '5802'),
        ManualDiveField.startPressure,
        ManualDiveError.pressureOutOfRange,
      ),
      (
        '114 °F',
        _draft(temperature: '114'),
        ManualDiveField.temperature,
        ManualDiveError.temperatureOutOfRange,
      ),
      (
        '22 °F',
        _draft(temperature: '22'),
        ManualDiveField.temperature,
        ManualDiveError.temperatureOutOfRange,
      ),
      (
        '89 lb',
        _draft(weight: '89'),
        ManualDiveField.weight,
        ManualDiveError.weightOutOfRange,
      ),
    ]) {
      test('$name is outside', () => expect(draft.validate(), {field: error}));
    }
  });

  // Review W1: the app itself writes „5.801 psi“.
  test('T76 review W1: 3,000 and 3.000 psi are three thousand', () {
    for (final (start, end) in [('3,000', '1,000'), ('3.000', '1.000')]) {
      final draft = _draft(startPressure: start, endPressure: end);
      expect(draft.validate(), isEmpty);
      final tank = draft.toDive(diverId: 'd').tanks.single;
      expect(tank.startPressureBar, closeTo(206.8427, 1e-3));
      expect(tank.endPressureBar, closeTo(68.9476, 1e-3));
    }
    expect(_draft(startPressure: '3,000', endPressure: '500').validate(), {});
    expect(
      _draft(maxDepth: '1,000').toDive(diverId: 'd').maxDepthM,
      closeTo(304.8, 1e-6),
    );
    // Too much, not 6 psi.
    expect(_draft(startPressure: '6,000').validate(), {
      ManualDiveField.startPressure: ManualDiveError.pressureOutOfRange,
    });
    // Decimals as before.
    expect(
      _draft(maxDepth: '60,5').toDive(diverId: 'd').maxDepthM,
      closeTo(18.4404, 1e-6),
    );
  });

  test('T76 review N2: stored values are not compared when left alone', () {
    final odd = Dive(
      diverId: 'd',
      source: DiveSource.fit,
      start: _start,
      durationS: 2820,
      maxDepthM: 5.01,
      avgDepthM: 5.03,
      tanks: const [
        DiveTank(index: 0, startPressureBar: 60.1, endPressureBar: 60.3),
      ],
    );
    for (final units in UnitSystem.values) {
      final shown = ManualDiveDraft.fromDive(odd, units: units);
      expect(shown.validate(original: odd), isEmpty, reason: '$units');
    }
  });
}
