// T1.1-T1.10: plausibility check for every import source (security G1/A1).
import 'package:clock/clock.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/domain/import/plausibility.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime.utc(2026, 11, 20, 12);

ImportedDive _dive({
  double maxDepthM = 18.4,
  int durationS = 47 * 60,
  DateTime? start,
  DateTime? startInstant,
  int? utcOffsetS,
  List<DiveSample>? samples,
  double? avgDepthM,
  double? minTemperatureC = 21,
  double? maxTemperatureC,
  List<DiveTank> tanks = const [],
  double? siteLat,
  double? siteLon,
}) => ImportedDive(
  source: DiveSource.diveComputer,
  sourceId: 'EON Core:5576006a',
  start: start ?? DateTime.utc(2026, 11, 14, 10, 42),
  startInstant: startInstant,
  utcOffsetS: utcOffsetS,
  durationS: durationS,
  maxDepthM: maxDepthM,
  avgDepthM: avgDepthM,
  minTemperatureC: minTemperatureC,
  maxTemperatureC: maxTemperatureC,
  tanks: tanks,
  siteLat: siteLat,
  siteLon: siteLon,
  samples:
      samples ??
      [
        for (var t = 0; t <= 2820; t += 60)
          DiveSample(timeS: t, depthM: 10, temperatureC: 21),
      ],
);

PlausibilityResult _check(ImportedDive d) =>
    withClock(Clock.fixed(_now), () => checkPlausibility(d));

RejectReason? _reason(PlausibilityResult r) =>
    r is Implausible ? r.reason : null;

void main() {
  test('T1.1 18,4 m, 47 min, 21 °C is valid without warnings', () {
    final r = _check(_dive());
    expect(r, isA<Plausible>());
    r as Plausible;
    expect(r.warnings.isEmpty, isTrue);
    expect(r.dive.samples, hasLength(48));
  });

  test('T1.2 max depth 351 m is rejected', () {
    expect(
      _reason(_check(_dive(maxDepthM: 351))),
      RejectReason.depthOutOfRange,
    );
  });

  test('T1.3 max depth -1 m is rejected', () {
    expect(_reason(_check(_dive(maxDepthM: -1))), RejectReason.depthOutOfRange);
  });

  test('T1.4 duration 24 h + 1 s is rejected', () {
    expect(
      _reason(_check(_dive(durationS: 24 * 3600 + 1))),
      RejectReason.durationOutOfRange,
    );
  });

  test('T1.4 a negative duration is rejected', () {
    expect(
      _reason(_check(_dive(durationS: -1))),
      RejectReason.durationOutOfRange,
    );
  });

  test('T1.5 start 10 min in the future is rejected', () {
    final future = _now.add(const Duration(minutes: 10));
    expect(
      _reason(_check(_dive(start: future, startInstant: future))),
      RejectReason.startInFuture,
    );
  });

  test('T1.5 without UTC instant the wall clock is compared, with a day '
      'of slack for unknown time zones', () {
    // Device clock in UTC+14 shows a time 10 h ahead of UTC: still fine.
    expect(
      _check(_dive(start: _now.add(const Duration(hours: 10)))),
      isA<Plausible>(),
    );
    expect(
      _reason(_check(_dive(start: _now.add(const Duration(hours: 15))))),
      RejectReason.startInFuture,
    );
  });

  test('T1.6 three samples at 80 °C are dropped, the dive stays', () {
    final samples = [
      for (var t = 0; t <= 600; t += 60)
        DiveSample(
          timeS: t,
          depthM: 10,
          temperatureC: t >= 120 && t <= 240 ? 80 : 21,
        ),
    ];
    final r = _check(_dive(samples: samples));

    expect(r, isA<Plausible>());
    r as Plausible;
    expect(r.warnings.samplesDropped, 3);
    expect(r.dive.samples, hasLength(samples.length - 3));
    expect(r.dive.samples.map((s) => s.timeS), isNot(contains(180)));
  });

  test('T1.6 samples with depth out of range are dropped too', () {
    final r = _check(
      _dive(
        samples: const [
          DiveSample(timeS: 0, depthM: 0),
          DiveSample(timeS: 60, depthM: 400),
          DiveSample(timeS: 120, depthM: 12),
        ],
      ),
    );
    r as Plausible;
    expect(r.warnings.samplesDropped, 1);
    expect(r.dive.samples.map((s) => s.timeS), [0, 120]);
  });

  test('T1.7 a pressure of 450 bar is dropped, the sample stays', () {
    final r = _check(
      _dive(
        samples: const [
          DiveSample(
            timeS: 0,
            depthM: 0,
            pressures: [TankPressure(tankIndex: 0, pressureBar: 200)],
          ),
          DiveSample(
            timeS: 60,
            depthM: 10,
            pressures: [
              TankPressure(tankIndex: 0, pressureBar: 450),
              TankPressure(tankIndex: 1, pressureBar: 180),
            ],
          ),
        ],
      ),
    );
    r as Plausible;
    expect(r.warnings.pressuresDropped, 1);
    expect(r.warnings.samplesDropped, 0);
    expect(r.dive.samples, hasLength(2));
    expect(r.dive.samples[1].pressures.map((p) => p.tankIndex), [1]);
  });

  test('T1.8 100.001 samples are rejected', () {
    final r = _check(
      _dive(
        samples: [
          for (var i = 0; i < maxSamplesPerDive + 1; i++)
            DiveSample(timeS: i, depthM: 5),
        ],
      ),
    );
    expect(_reason(r), RejectReason.tooManySamples);
  });

  test('T1.9 samples out of order are sorted, duplicates removed', () {
    final r = _check(
      _dive(
        samples: const [
          DiveSample(timeS: 10, depthM: 3),
          DiveSample(timeS: 10, depthM: 3),
          DiveSample(timeS: 5, depthM: 1),
        ],
      ),
    );
    r as Plausible;
    expect(r.dive.samples.map((s) => s.timeS), [5, 10]);
    expect(r.warnings.samplesReordered, isTrue);
    expect(r.warnings.samplesDropped, 1);
  });

  test('T1.10 limits are inclusive', () {
    final r = _check(
      _dive(
        maxDepthM: 350,
        durationS: 24 * 3600,
        samples: const [
          DiveSample(
            timeS: 0,
            depthM: 0,
            temperatureC: -5,
            pressures: [TankPressure(tankIndex: 0, pressureBar: 400)],
          ),
          DiveSample(
            timeS: 60,
            depthM: 350,
            temperatureC: 45,
            pressures: [TankPressure(tankIndex: 0, pressureBar: 0)],
          ),
        ],
      ),
    );
    expect(r, isA<Plausible>());
    expect((r as Plausible).warnings.isEmpty, isTrue);
    expect(_check(_dive(maxDepthM: 0)), isA<Plausible>());
  });

  group('T47.6 values no limit caught so far (K11)', () {
    Plausible ok(ImportedDive d) => _check(d) as Plausible;

    test('NaN and infinite temperatures are dropped like 80 °C', () {
      final r = ok(
        _dive(
          samples: [
            const DiveSample(timeS: 0, depthM: 10, temperatureC: 21),
            const DiveSample(timeS: 60, depthM: 10, temperatureC: double.nan),
            const DiveSample(
              timeS: 120,
              depthM: 10,
              temperatureC: double.infinity,
            ),
          ],
        ),
      );
      expect(r.dive.samples.map((s) => s.timeS), [0]);
      expect(r.warnings.samplesDropped, 2);
    });

    test('negative times are dropped', () {
      final r = ok(
        _dive(
          samples: [
            const DiveSample(timeS: -30, depthM: 0),
            const DiveSample(timeS: 0, depthM: 0),
          ],
        ),
      );
      expect(r.dive.samples.map((s) => s.timeS), [0]);
    });

    test('two pressures of one tank at one time: the first stays', () {
      final r = ok(
        _dive(
          samples: [
            const DiveSample(
              timeS: 0,
              depthM: 5,
              pressures: [
                TankPressure(tankIndex: 0, pressureBar: 200),
                TankPressure(tankIndex: 0, pressureBar: 199),
                TankPressure(tankIndex: 1, pressureBar: 180),
              ],
            ),
          ],
        ),
      );
      expect(
        r.dive.samples.single.pressures.map(
          (p) => (p.tankIndex, p.pressureBar),
        ),
        [(0, 200.0), (1, 180.0)],
      );
      expect(r.warnings.pressuresDropped, 1);
    });

    test('header values out of range: from the kept samples, else none', () {
      final r = ok(
        _dive(
          samples: [
            const DiveSample(timeS: 0, depthM: 10, temperatureC: 21),
            const DiveSample(timeS: 60, depthM: 10, temperatureC: 80),
            const DiveSample(timeS: 120, depthM: 10, temperatureC: 22),
          ],
          minTemperatureC: 21,
          maxTemperatureC: 80,
          avgDepthM: -3,
        ),
      );
      expect(r.dive.minTemperatureC, 21);
      expect(r.dive.maxTemperatureC, 22);
      expect(r.dive.avgDepthM, isNull);

      final nan = ok(
        _dive(
          samples: const [],
          minTemperatureC: double.nan,
          avgDepthM: double.nan,
        ),
      );
      expect(nan.dive.minTemperatureC, isNull);
      expect(nan.dive.avgDepthM, isNull);
    });

    test('tank values out of range are removed, the tank stays', () {
      final r = ok(
        _dive(
          tanks: const [
            DiveTank(
              index: 0,
              volumeL: -12,
              startPressureBar: 450,
              endPressureBar: double.nan,
            ),
            DiveTank(
              index: 1,
              volumeL: 12,
              startPressureBar: 200,
              endPressureBar: 50,
            ),
          ],
        ),
      );
      final (bad, good) = (r.dive.tanks[0], r.dive.tanks[1]);
      expect(
        (bad.volumeL, bad.startPressureBar, bad.endPressureBar),
        (null, null, null),
      );
      expect(
        (good.volumeL, good.startPressureBar, good.endPressureBar),
        (12.0, 200.0, 50.0),
      );
    });

    test('duplicate tank indices, invalid gas, workingPressure and coords', () {
      final r = ok(
        _dive(
          maxDepthM: 20,
          avgDepthM: 25,
          tanks: const [
            DiveTank(
              index: 0,
              volumeL: 12,
              workingPressureBar: -10,
              gas: GasMix(o2: double.nan, he: 0),
            ),
            DiveTank(index: 0, volumeL: 15),
          ],
          siteLat: 95,
          siteLon: 10,
          utcOffsetS: 999999,
        ),
      );
      expect(r.dive.tanks, hasLength(1));
      expect(r.dive.tanks.single.workingPressureBar, isNull);
      expect(r.dive.tanks.single.gas, isNull);
      expect(r.dive.avgDepthM, isNull);
      expect(r.dive.siteLat, isNull);
      expect(r.dive.siteLon, isNull);
      expect(r.dive.utcOffsetS, isNull);
    });
  });
}
