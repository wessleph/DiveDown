// T50.12: the logbook list loads a thin profile, not every sample
// (review W16, ui-spec §5.2: 500+ dives).
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  test(
    'T50.12 one hour at 1 s: at most 121 points, start, end, deepest',
    () async {
      final db = newTestDatabase();
      addTearDown(db.close);
      final anna = await seedActiveDiver(db);
      final repo = DriftDiveRepository(db);
      await repo.save(
        Dive(
          diverId: anna.id!,
          source: DiveSource.diveComputer,
          start: DateTime.utc(2026, 9, 5, 8),
          durationS: 3600,
          maxDepthM: 31.7,
          samples: [
            for (var t = 0; t < 3600; t++)
              DiveSample(timeS: t, depthM: t == 1234 ? 31.7 : 12),
          ],
        ),
      );
      await repo.save(
        Dive(
          diverId: anna.id!,
          source: DiveSource.manual,
          start: DateTime.utc(2026, 9, 6, 8),
          durationS: 60,
          maxDepthM: 5,
          samples: const [
            DiveSample(timeS: 0, depthM: 0),
            DiveSample(timeS: 30, depthM: 5),
            DiveSample(timeS: 60, depthM: 0),
          ],
        ),
      );

      final list = await repo.listForDiver(anna.id!);
      final long = list.singleWhere((d) => d.durationS == 3600).samples;
      expect(long.length, lessThanOrEqualTo(121));
      expect(long.first.timeS, 0);
      expect(long.last.timeS, 3599);
      expect(long.map((s) => s.timeS), contains(1234));
      expect([
        for (var i = 1; i < long.length; i++) long[i].timeS > long[i - 1].timeS,
      ], everyElement(isTrue));
      // Short profiles stay whole.
      expect(list.singleWhere((d) => d.durationS == 60).samples, hasLength(3));
    },
  );

  test(
    'T50.14 a flat bottom at max depth stays thin too (review T50)',
    () async {
      final db = newTestDatabase();
      addTearDown(db.close);
      final anna = await seedActiveDiver(db);
      final repo = DriftDiveRepository(db);
      await repo.save(
        Dive(
          diverId: anna.id!,
          source: DiveSource.diveComputer,
          start: DateTime.utc(2026, 9, 5, 8),
          durationS: 3600,
          maxDepthM: 18,
          samples: [
            for (var t = 0; t < 3600; t++)
              DiveSample(timeS: t, depthM: t > 600 && t < 3000 ? 18 : 6),
          ],
        ),
      );
      final samples = (await repo.listForDiver(anna.id!)).single.samples;
      expect(samples.length, lessThanOrEqualTo(121));
      expect(samples.map((s) => s.timeS), contains(601));
    },
  );
}
