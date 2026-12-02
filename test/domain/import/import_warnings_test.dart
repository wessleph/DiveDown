// T53.1, T53.2: what the plausibility check removed, for the preview and
// the log (review W13.6, K11 rest; ui-spec §5.9, security.md G1).
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/diagnostics/diagnostic_log.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

/// 47 min, 18,4 m; [dirty] adds an 80 °C sample (dropped) and a 999 bar
/// pressure (dropped, its sample stays).
ImportedDive _dive(String id, {bool dirty = false}) => ImportedDive(
  source: DiveSource.fit,
  sourceId: id,
  start: DateTime.utc(2026, 11, 14, 10, 42),
  durationS: 2820,
  maxDepthM: 18.4,
  samples: [
    const DiveSample(timeS: 0, depthM: 0),
    const DiveSample(
      timeS: 60,
      depthM: 10,
      temperatureC: 21,
      pressures: [TankPressure(tankIndex: 0, pressureBar: 200)],
    ),
    if (dirty) const DiveSample(timeS: 120, depthM: 12, temperatureC: 80),
    DiveSample(
      timeS: 180,
      depthM: 18.4,
      pressures: [TankPressure(tankIndex: 0, pressureBar: dirty ? 999 : 150)],
    ),
    const DiveSample(timeS: 2820, depthM: 0),
  ],
);

void main() {
  late AppDatabase db;
  late MemoryDiagnosticLog log;
  late ImportService service;
  late String anna;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    log = MemoryDiagnosticLog();
    service = ImportService(DriftDiveRepository(db), log: log);
    anna = (await DriftDiverRepository(db).create(const Diver(name: 'Anna')))
        .id!;
  });

  tearDown(() => db.close());

  group('T53.1 the results say what was removed', () {
    test('preview: a sample and a pressure value', () async {
      final results = await service.preview(anna, [
        _dive('a', dirty: true),
        _dive('b'),
      ]);

      expect(results[0].warnings.samplesDropped, 1);
      expect(results[0].warnings.pressuresDropped, 1);
      expect(results[1].warnings.isEmpty, isTrue);
    });

    test('import: the saved dive too', () async {
      final results = await service.importDives(anna, [
        _dive('a', dirty: true),
      ]);

      expect(results.single, isA<Saved>());
      expect(results.single.warnings.samplesDropped, 1);
    });
  });

  group('T53.2 the log gets the counts, never the values', () {
    test('one line per saved dive with removed values', () async {
      await service.importDives(anna, [_dive('a', dirty: true), _dive('b')]);

      expect(log.stored, [
        'INFO import implausible values removed: samples 1, pressures 1',
      ]);
      expect(log.stored.single, isNot(contains('80')));
      expect(log.stored.single, isNot(contains('999')));
    });

    test('the preview logs nothing', () async {
      await service.preview(anna, [_dive('a', dirty: true)]);

      expect(log.stored, isEmpty);
    });
  });

  test('T54.4 a failing log leaves a saved dive saved, once', () async {
    final failing = ImportService(DriftDiveRepository(db), log: _FailingLog());

    final results = await failing.importDives(anna, [
      _dive('a', dirty: true),
      _dive('b'),
    ]);

    expect(results, hasLength(2));
    expect(results.first, isA<Saved>());
  });
}

class _FailingLog extends MemoryDiagnosticLog {
  @override
  Future<void> log(String category, LogLevel level, String message) =>
      throw StateError('log broken');
}
