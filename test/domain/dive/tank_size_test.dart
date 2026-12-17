// T77.1, T77.3-T77.10: tank size in cubic feet (ADR 0010).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/manual_dive_draft.dart';
import 'package:divedown/domain/metrics/sac_calculator.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

/// 3000 psi in bar.
const _bar3000 = 206.8427187;

/// 80 cubic feet at 3000 psi in litres.
const _al80 = 10.95206;

const _size = ManualDiveField.tankVolume;
const _working = ManualDiveField.workingPressure;

ManualDiveDraft _imperial({
  String size = '80',
  String working = '3000',
  String start = '3000',
  String end = '500',
}) => ManualDiveDraft(
  units: UnitSystem.imperial,
  tankInLitres: false,
  start: DateTime(2026, 11, 14, 10, 42),
  duration: '47',
  maxDepth: '60',
  avgDepth: '33',
  tankVolume: size,
  workingPressure: working,
  startPressure: start,
  endPressure: end,
);

Dive _dive({double? volumeL, double? workingBar}) => Dive(
  id: 'd1',
  diverId: 'anna',
  source: DiveSource.diveComputer,
  start: DateTime.utc(2026, 11, 14, 10, 42),
  durationS: 2820,
  maxDepthM: 18.4,
  avgDepthM: 10,
  tanks: [
    DiveTank(
      index: 0,
      volumeL: volumeL,
      workingPressureBar: workingBar,
      startPressureBar: 200,
      endPressureBar: 60,
    ),
  ],
);

DiveTank _tank(Dive dive) => dive.tanks.single;

/// The form for [dive] with other texts in the tank fields.
ManualDiveDraft _edit(
  Dive dive,
  UnitSystem units, {
  String? size,
  String? working,
  String? notes,
}) {
  final d = ManualDiveDraft.fromDive(dive, units: units);
  return ManualDiveDraft(
    units: units,
    tankInLitres: d.tankInLitres,
    start: d.start,
    duration: d.duration,
    maxDepth: d.maxDepth,
    avgDepth: d.avgDepth,
    tankVolume: size ?? d.tankVolume,
    workingPressure: working ?? d.workingPressure,
    startPressure: d.startPressure,
    endPressure: d.endPressure,
    notes: notes ?? d.notes,
  );
}

void main() {
  const metric = UnitFormatter.metric();
  const imperial = UnitFormatter.imperial(decimalSeparator: '.');

  test('T77.1 80 cuft at 3000 psi are 10.95 l, and back', () {
    final litres = UnitFormatter.litresFromCubicFeet(80, _bar3000);
    expect(litres, closeTo(_al80, 0.0001));
    expect(
      UnitFormatter.cubicFeetFromLitres(litres, _bar3000),
      closeTo(80, 1e-9),
    );
    // A steel tank: 100 cuft at 3442 psi.
    expect(
      UnitFormatter.litresFromCubicFeet(100, 3442 * 0.0689475729),
      closeTo(11.932, 0.001),
    );
  });

  test('T77.1, T77.4 shown in cuft only with a working pressure', () {
    expect(imperial.volume(_al80, workingPressureBar: _bar3000), '80 cuft');
    expect(imperial.volume(12, workingPressureBar: 232), '98.3 cuft');
    expect(imperial.volume(12), '12 l');
    expect(metric.volume(12, workingPressureBar: 232), '12 l');
  });

  test('T77.3 same air consumption as with the litres typed in', () {
    final draft = _imperial();
    expect(draft.validate(), isEmpty);
    final tank = _tank(draft.toDive(diverId: 'anna'));
    expect(tank.volumeL, closeTo(_al80, 0.0001));
    expect(tank.workingPressureBar, closeTo(_bar3000, 0.0001));

    const calculator = SacCalculator();
    final typed = calculator.average(draft.toDive(diverId: 'anna'));
    final litres = draft
        .toDive(diverId: 'anna')
        .copyWith(
          tanks: [
            DiveTank(
              index: 0,
              volumeL: _al80,
              startPressureBar: tank.startPressureBar,
              endPressureBar: tank.endPressureBar,
            ),
          ],
        );
    expect(
      typed.litresPerMinute,
      closeTo(calculator.average(litres).litresPerMinute!, 0.001),
    );
  });

  test('T77.4 imported 12 l without working pressure stay exactly', () {
    final original = _dive(volumeL: 12.04);
    final form = ManualDiveDraft.fromDive(
      original,
      units: UnitSystem.imperial,
      decimalSeparator: '.',
    );
    expect(form.tankInLitres, isTrue);
    expect(form.tankVolume, '12');
    expect(form.workingPressure, isEmpty, reason: 'nothing guessed');

    final draft = _edit(original, UnitSystem.imperial, notes: 'schön');
    expect(draft.validate(original: original), isEmpty);
    final tank = _tank(draft.toDive(diverId: 'anna', original: original));
    expect(tank.volumeL, 12.04);
    expect(tank.workingPressureBar, isNull);
  });

  group('T77.5 the working pressure', () {
    test('is required for cuft', () {
      expect(_imperial(working: '').validate(), {
        _working: ManualDiveError.required,
      });
    });

    for (final text in ['0', '-1', '5802']) {
      test('„$text“ is out of range', () {
        expect(_imperial(working: text).validate().keys, [_working]);
      });
    }

    test('that is no number', () {
      expect(_imperial(working: 'abc').validate(), {
        _working: ManualDiveError.notANumber,
      });
    });

    test('„3,000“ is three thousand', () {
      final draft = _imperial(working: '3,000');
      expect(draft.validate(), isEmpty);
      expect(
        _tank(draft.toDive(diverId: 'anna')).volumeL,
        closeTo(_al80, 0.0001),
      );
    });

    test('too low for the size: the tank would be too large', () {
      expect(_imperial(working: '300').validate(), {
        _size: ManualDiveError.volumeOutOfRange,
      });
    });
  });

  test('T77.6 a note typed in either system keeps the tank exactly', () {
    final original = _dive(volumeL: 10.9520612, workingBar: 206.8427);
    for (final units in UnitSystem.values) {
      final draft = _edit(original, units, notes: 'schön');
      expect(draft.validate(original: original), isEmpty);
      final tank = _tank(draft.toDive(diverId: 'anna', original: original));
      expect(tank.volumeL, 10.9520612, reason: units.name);
      expect(tank.workingPressureBar, 206.8427, reason: units.name);
    }
  });

  test('T77.7 another size in litres: the working pressure goes', () {
    final original = _dive(volumeL: _al80, workingBar: _bar3000);
    final tank = _tank(
      _edit(
        original,
        UnitSystem.metric,
        size: '15',
      ).toDive(diverId: 'anna', original: original),
    );
    expect(tank.volumeL, 15);
    expect(tank.workingPressureBar, isNull);
  });

  test('T77.8 only litres known: typing the working pressure adds it', () {
    final original = _dive(volumeL: 12);
    final draft = _edit(original, UnitSystem.imperial, working: '3365');
    expect(draft.validate(original: original), isEmpty);
    final dive = draft.toDive(diverId: 'anna', original: original);
    expect(_tank(dive).volumeL, 12);
    expect(_tank(dive).workingPressureBar, closeTo(232, 0.1));
    // From then on in cubic feet.
    final next = ManualDiveDraft.fromDive(
      dive,
      units: UnitSystem.imperial,
      decimalSeparator: '.',
    );
    expect(next.tankInLitres, isFalse);
    expect(next.tankVolume, '98.3');
    expect(next.workingPressure, '3365');
  });

  test('T77.9 no size: the working pressure does not count', () {
    for (final working in ['3000', '', '0']) {
      final draft = _imperial(size: '', working: working, start: '', end: '');
      expect(draft.validate(), isEmpty, reason: working);
      expect(draft.toDive(diverId: 'anna').tanks, isEmpty, reason: working);
    }
    final tank = _tank(_imperial(size: '').toDive(diverId: 'anna'));
    expect(tank.volumeL, isNull);
    expect(tank.workingPressureBar, isNull);
  });

  test('T77.9 a tank without size suggests 3000 psi in the form', () {
    final form = ManualDiveDraft.fromDive(_dive(), units: UnitSystem.imperial);
    expect(form.tankInLitres, isFalse);
    expect(form.tankVolume, isEmpty);
    expect(form.workingPressure, '3000');
  });

  test('review K1: a size typed next to the suggested 3000 on an existing '
      'dive, with pressures or without a tank', () {
    for (final original in [_dive(), _dive().copyWith(tanks: const [])]) {
      final draft = _edit(original, UnitSystem.imperial, size: '80');
      expect(draft.workingPressure, '3000');
      expect(draft.validate(original: original), isEmpty);
      final tank = _tank(draft.toDive(diverId: 'anna', original: original));
      expect(tank.volumeL, closeTo(_al80, 0.0001));
      expect(tank.workingPressureBar, closeTo(_bar3000, 0.0001));
    }
  });

  test('review W1, W2: a tank left alone never blocks saving', () {
    for (final (litres, workingBar) in [
      (30.0, 232.0 / 3365 * 3191), // shows as a bit more than 30 l
      (12.0, 0.0689475729), // shows as 0 cuft
      (36.0, null), // imported: up to 50 l
    ]) {
      final original = _dive(volumeL: litres, workingBar: workingBar);
      for (final units in UnitSystem.values) {
        final draft = _edit(original, units, notes: 'schön');
        final reason = '$litres l, ${units.name}';
        expect(draft.validate(original: original), isEmpty, reason: reason);
        final tank = _tank(draft.toDive(diverId: 'anna', original: original));
        expect(tank.volumeL, litres, reason: reason);
        expect(tank.workingPressureBar, workingBar, reason: reason);
      }
    }
    // Typed in, the limits hold.
    final big = _dive(volumeL: 36);
    expect(
      _edit(big, UnitSystem.metric, size: '37').validate(original: big).keys,
      [_size],
    );
  });

  test('T77.10 another working pressure alone changes the litres', () {
    final original = _dive(volumeL: _al80, workingBar: _bar3000);
    final draft = _edit(original, UnitSystem.imperial, working: '2640');
    final tank = _tank(draft.toDive(diverId: 'anna', original: original));
    expect(
      tank.volumeL,
      closeTo(80 * 28.316846592 / (2640 * 0.0689475729), 1e-3),
    );
    expect(tank.workingPressureBar, closeTo(182.02, 0.01));
  });
}
