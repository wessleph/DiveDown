// T79: an import that replaces a dive keeps what the user typed about the
// tank; measured values come from the import. The app does not know where a
// stored value came from, so the first import stands for the typed values.
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const _air = GasMix(o2: 0.21);
const _ean32 = GasMix(o2: 0.32);
const _bar3000 = 206.8427187;
const _al80 = 10.9520645;

ImportedDive _imported(
  List<DiveTank> tanks, {
  double maxDepthM = 18,
  double? avgDepthM,
  double? minTemperatureC,
  double? maxTemperatureC,
  int durationS = 2820,
  DateTime? start,
  List<DiveSample> samples = const [],
  List<DiveEvent> events = const [],
}) => ImportedDive(
  source: DiveSource.diveComputer,
  sourceId: 'eon-1',
  start: start ?? DateTime.utc(2026, 3, 1, 10),
  durationS: durationS,
  maxDepthM: maxDepthM,
  avgDepthM: avgDepthM,
  minTemperatureC: minTemperatureC,
  maxTemperatureC: maxTemperatureC,
  tanks: tanks,
  samples: samples,
  events: events,
);

void main() {
  late AppDatabase db;
  late DriftDiveRepository repo;
  late String anna;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftDiveRepository(db);
    anna = (await seedActiveDiver(db)).id!;
  });
  tearDown(() => db.close());

  /// The stored dive after [fresh] has replaced [stored].
  Future<Dive> replace(ImportedDive stored, ImportedDive fresh) async {
    final service = ImportService(repo);
    final first = await service.importDives(anna, [stored]);
    final id = (first.single as Saved).saved.id!;
    final second = await service.importDives(anna, [fresh], confirmed: {0});
    expect((second.single as Saved).saved.id, id);
    final dive = (await repo.findById(id))!;
    expect(dive.maxDepthM, fresh.maxDepthM, reason: 'really replaced');
    await repo.delete(id);
    return dive;
  }

  Future<DiveTank> replaceTank(DiveTank stored, DiveTank fresh) async {
    final dive = await replace(
      _imported([stored]),
      _imported([fresh], maxDepthM: 19),
    );
    return dive.tanks.single;
  }

  test('T79.1 size and working pressure stay, the import has none', () async {
    final tank = await replaceTank(
      const DiveTank(index: 0, volumeL: _al80, workingPressureBar: _bar3000),
      const DiveTank(index: 0, startPressureBar: 200, gas: _air),
    );
    expect(tank.volumeL, _al80);
    expect(tank.workingPressureBar, _bar3000);
    expect(tank.startPressureBar, 200);
  });

  test('T79.2 another size in the import does not win', () async {
    final tank = await replaceTank(
      const DiveTank(index: 0, volumeL: 15),
      const DiveTank(index: 0, volumeL: 12, workingPressureBar: 232),
    );
    expect(tank.volumeL, 15);
    // It belongs to the 12 l.
    expect(tank.workingPressureBar, isNull);
  });

  test('T79.3 the import fills an empty size', () async {
    final tank = await replaceTank(
      const DiveTank(index: 0, startPressureBar: 200),
      const DiveTank(index: 0, volumeL: 12),
    );
    expect(tank.volumeL, 12);
    expect(tank.workingPressureBar, isNull);
  });

  test('T79.4 the gas stays, an empty one is filled', () async {
    final kept = await replaceTank(
      const DiveTank(index: 0, gas: _ean32),
      const DiveTank(index: 0, gas: _air),
    );
    expect(kept.gas?.o2, 0.32);
    final filled = await replaceTank(
      const DiveTank(index: 0, volumeL: 12),
      const DiveTank(index: 0, gas: _air),
    );
    expect(filled.gas?.o2, 0.21);
  });

  group('T79.5 pressures', () {
    const stored = DiveTank(
      index: 0,
      startPressureBar: 200,
      endPressureBar: 60,
    );
    for (final (name, fresh, start, end) in [
      ('stay without any in the import', const DiveTank(index: 0), 200.0, 60.0),
      (
        'come from the import',
        const DiveTank(index: 0, startPressureBar: 210, endPressureBar: 50),
        210.0,
        50.0,
      ),
      (
        'fill up: only the start in the import',
        const DiveTank(index: 0, startPressureBar: 210),
        210.0,
        60.0,
      ),
      (
        'a kept end above the new start goes',
        const DiveTank(index: 0, startPressureBar: 50),
        50.0,
        null,
      ),
      (
        'review N2: a kept end equal to the new start goes',
        const DiveTank(index: 0, startPressureBar: 60),
        60.0,
        null,
      ),
      (
        'a kept start below the new end goes',
        const DiveTank(index: 0, endPressureBar: 205),
        null,
        205.0,
      ),
    ]) {
      test(name, () async {
        final tank = await replaceTank(stored, fresh);
        expect((tank.startPressureBar, tank.endPressureBar), (start, end));
      });
    }
  });

  test('T79.6 all tanks stay when the import has none', () async {
    final dive = await replace(
      _imported(const [
        DiveTank(index: 0, volumeL: 15, startPressureBar: 200, gas: _ean32),
        DiveTank(index: 1, volumeL: 7),
      ]),
      _imported(const [], maxDepthM: 19),
    );
    expect(dive.tanks.map((t) => (t.index, t.volumeL)), [(0, 15.0), (1, 7.0)]);
    expect(dive.tanks.first.startPressureBar, 200);
    expect(dive.tanks.first.gas?.o2, 0.32);
  });

  test('review N1: no tank yet, or only a further one in the import', () async {
    final none = await replace(
      _imported(const []),
      _imported(const [
        DiveTank(index: 0, volumeL: 12, gas: _air),
      ], maxDepthM: 19),
    );
    expect(none.tanks.single.volumeL, 12);
    expect(none.tanks.single.gas?.o2, 0.21);

    final further = await replace(
      _imported(const [DiveTank(index: 0, volumeL: 15)]),
      _imported(const [DiveTank(index: 1, volumeL: 7)], maxDepthM: 19),
    );
    expect(further.tanks.map((t) => (t.index, t.volumeL)), [
      (0, 15.0),
      (1, 7.0),
    ]);
  });

  test('T79.7 only the first tank is merged', () async {
    final dive = await replace(
      _imported(const [
        DiveTank(index: 0, volumeL: 15),
        DiveTank(index: 1, volumeL: 7, gas: _ean32),
      ]),
      _imported(const [
        DiveTank(index: 0, volumeL: 12),
        DiveTank(index: 1, volumeL: 5.7),
      ], maxDepthM: 19),
    );
    expect(dive.tanks.map((t) => (t.index, t.volumeL)), [(0, 15.0), (1, 5.7)]);
    expect(dive.tanks.last.gas, isNull);
  });

  group('T79.8 temperatures and mean depth', () {
    final stored = _imported(
      const [],
      avgDepthM: 12,
      minTemperatureC: 24,
      maxTemperatureC: 27,
    );

    test('stay when the import has none', () async {
      final dive = await replace(stored, _imported(const [], maxDepthM: 19));
      expect((dive.minTemperatureC, dive.maxTemperatureC), (24, 27));
      expect(dive.avgDepthM, 12);
    });

    test('come from the import', () async {
      final dive = await replace(
        stored,
        _imported(
          const [],
          maxDepthM: 19,
          avgDepthM: 14,
          minTemperatureC: 26,
          maxTemperatureC: 28,
        ),
      );
      expect((dive.minTemperatureC, dive.maxTemperatureC), (26, 28));
      expect(dive.avgDepthM, 14);
    });

    test('go when they do not fit the new values', () async {
      final shallow = await replace(
        stored,
        _imported(const [], maxDepthM: 10, maxTemperatureC: 20),
      );
      expect(shallow.avgDepthM, isNull);
      expect((shallow.minTemperatureC, shallow.maxTemperatureC), (null, 20));
      final warm = await replace(
        stored,
        _imported(const [], maxDepthM: 19, minTemperatureC: 29),
      );
      expect((warm.minTemperatureC, warm.maxTemperatureC), (29, null));
    });
  });

  test('T79.9, T79.10 the profile is the import\'s, the rest stays; '
      'confirmed twice nothing doubles', () async {
    final service = ImportService(repo);
    final first = await service.importDives(anna, [
      _imported(const [DiveTank(index: 0, volumeL: 12)]),
    ]);
    final id = (first.single as Saved).saved.id!;
    await repo.save(
      (await repo.findById(id))!.copyWith(
        siteName: 'Elphinstone',
        notes: 'schön',
        rating: 4,
        weightKg: 6,
        partners: const [Partner(name: 'Anna')],
        visibility: WaterVisibility.good,
        tanks: const [
          DiveTank(index: 0, volumeL: _al80, workingPressureBar: _bar3000),
        ],
      ),
    );

    final fresh = _imported(
      const [DiveTank(index: 0, startPressureBar: 200, endPressureBar: 60)],
      maxDepthM: 19,
      durationS: 3000,
      start: DateTime.utc(2026, 3, 1, 10, 5),
      samples: const [
        DiveSample(timeS: 0, depthM: 0),
        DiveSample(timeS: 60, depthM: 19),
      ],
      events: const [DiveEvent(timeS: 60, type: 'ascent')],
    );
    for (var round = 0; round < 2; round++) {
      final result = await service.importDives(anna, [fresh], confirmed: {0});
      expect(result.single, isA<Saved>());
      final dive = (await repo.findById(id))!;
      expect(dive.maxDepthM, 19);
      expect(dive.durationS, 3000);
      expect(dive.start, DateTime.utc(2026, 3, 1, 10, 5));
      expect(dive.samples.map((s) => s.depthM), [0, 19]);
      expect(dive.events.single.type, 'ascent');
      expect(dive.siteName, 'Elphinstone');
      expect(dive.notes, 'schön');
      expect(dive.rating, 4);
      expect(dive.weightKg, 6);
      expect(dive.partners?.single.name, 'Anna');
      expect(dive.visibility, WaterVisibility.good);
      final tank = dive.tanks.single;
      expect((tank.volumeL, tank.workingPressureBar), (_al80, _bar3000));
      expect((tank.startPressureBar, tank.endPressureBar), (200, 60));
      // Edited by hand, so the same import asks again.
      await repo.save(dive.copyWith(durationS: 2820));
    }
  });
}
