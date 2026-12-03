// T72.1-T72.12, T72.18: the app numbers the dives itself (ui-spec §5.2).
import 'dart:io';

import 'package:divedown/app/startup.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/platform/backup_exclusion.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/number_failure.dart';

Dive _dive(String diverId, String site, DateTime start) => Dive(
  diverId: diverId,
  siteName: site,
  source: DiveSource.manual,
  start: start,
  durationS: 2820,
  maxDepthM: 18.4,
  notes: 'Notiz $site',
  rating: 4,
  samples: const [DiveSample(timeS: 0, depthM: 0)],
);

DateTime _day(int day) => DateTime.utc(2026, 3, day, 10);

class _NoExclusion extends BackupExclusion {
  @override
  Future<void> excludeDirectory(String path) async {}
}

/// Counts the statements that change the database.
class _Writes extends QueryInterceptor {
  var count = 0;

  @override
  Future<int> runUpdate(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return super.runUpdate(executor, statement, args);
  }

  @override
  Future<void> runCustom(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return super.runCustom(executor, statement, args);
  }

  @override
  Future<int> runInsert(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) {
    count++;
    return super.runInsert(executor, statement, args);
  }

  @override
  Future<void> runBatched(
    QueryExecutor executor,
    BatchedStatements statements,
  ) {
    count += statements.arguments.length;
    return super.runBatched(executor, statements);
  }
}

void main() {
  late AppDatabase db;
  late DriftDiverRepository divers;
  late DriftDiveRepository dives;
  late String anna;
  final writes = _Writes();

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory().interceptWith(writes));
    divers = DriftDiverRepository(db);
    dives = DriftDiveRepository(db);
    anna = (await divers.create(const Diver(name: 'Anna'))).id!;
  });

  tearDown(() => db.close());

  Future<Dive> add(String site, DateTime start, {String? diver}) async =>
      (await dives.save(_dive(diver ?? anna, site, start))).dive;

  /// „site number“, oldest first.
  Future<List<String>> numbered([String? diver]) async {
    final list = await dives.listForDiver(diver ?? anna);
    return [for (final d in list) '${d.siteName} ${d.number}']..sort(
      (a, b) =>
          int.parse(a.split(' ').last).compareTo(int.parse(b.split(' ').last)),
    );
  }

  Future<Dive> three() async {
    await add('A', _day(1));
    final b = await add('B', _day(2));
    await add('C', _day(3));
    return b;
  }

  test('T72.1 deleting the middle dive leaves no gap', () async {
    await dives.delete((await three()).id!);
    expect(await numbered(), ['A 1', 'C 2']);
  });

  test('T72.2 undo gives the old order back', () async {
    final b = await three();
    await dives.delete(b.id!);
    await dives.restore(b.id!);
    expect(await numbered(), ['A 1', 'B 2', 'C 3']);
  });

  test('T72.2 undo with the same start time', () async {
    await add('A', _day(1));
    final b = await add('B', _day(1));
    await add('C', _day(1));
    await dives.delete(b.id!);
    await dives.restore(b.id!);
    expect(await numbered(), ['A 1', 'B 2', 'C 3']);
  });

  test('T72.3 a new dive is sorted in by date', () async {
    await add('A', _day(10));
    await add('B', _day(20));
    final old = await add('old', _day(1));
    final middle = await add('middle', _day(15));
    final last = await add('last', _day(25));
    expect([old.number, middle.number, last.number], [1, 3, 5]);
    expect(await numbered(), ['old 1', 'A 2', 'middle 3', 'B 4', 'last 5']);
  });

  test('T72.3 a number given from outside does not count', () async {
    await add('A', _day(1));
    final saved = await dives.save(
      _dive(anna, 'B', _day(2)).copyWith(number: 77),
    );
    expect(saved.dive.number, 2);
    expect(await numbered(), ['A 1', 'B 2']);
  });

  test('T72.3 nor among dives with the same start', () async {
    await add('A', _day(1));
    await dives.save(_dive(anna, 'B', _day(1)).copyWith(number: 0));
    expect(await numbered(), ['A 1', 'B 2']);
  });

  test('T72.4 changing the date changes the numbers', () async {
    final b = await three();
    final saved = await dives.save(
      (await dives.findById(b.id!))!.copyWith(start: _day(9)),
    );
    expect(saved.dive.number, 3);
    expect(await numbered(), ['A 1', 'C 2', 'B 3']);
  });

  test('T72.5 same start time: always the same order, new one last', () async {
    for (final site in ['A', 'B', 'C', 'D']) {
      await add(site, _day(1));
    }
    expect(await numbered(), ['A 1', 'B 2', 'C 3', 'D 4']);
    await add('old', DateTime.utc(2026, 1, 1));
    expect(await numbered(), ['old 1', 'A 2', 'B 3', 'C 4', 'D 5']);
    final b = (await dives.listForDiver(anna))
        .firstWhere((d) => d.siteName == 'B');
    await dives.save((await dives.findById(b.id!))!.copyWith(rating: 1));
    expect(await numbered(), ['old 1', 'A 2', 'B 3', 'C 4', 'D 5']);
  });

  test('T72.6 start number 101; delete, then start at 1', () async {
    final lena = await divers.create(
      const Diver(name: 'Lena', firstDiveNumber: 101),
    );
    await add('A', _day(1), diver: lena.id);
    final b = await add('B', _day(2), diver: lena.id);
    await add('C', _day(3), diver: lena.id);
    await dives.delete(b.id!);
    expect(await numbered(lena.id), ['A 101', 'C 102']);
    await divers.update(lena.copyWith(firstDiveNumber: 1));
    expect(await numbered(lena.id), ['A 1', 'C 2']);
  });

  test('T72.10 counting fails while saving: nothing changed', () async {
    await add('A', _day(10));
    await failNumbering(db);
    await expectLater(add('old', _day(1)), throwsA(anything));
    await stopFailingNumbering(db);
    expect(await numbered(), ['A 1']);
  });

  test('T72.10 counting fails while deleting: nothing changed', () async {
    final b = await three();
    await failNumbering(db);
    await expectLater(dives.delete(b.id!), throwsA(anything));
    await stopFailingNumbering(db);
    expect(await numbered(), ['A 1', 'B 2', 'C 3']);
  });

  test('T72.10 counting fails while restoring: nothing changed', () async {
    final b = await three();
    await dives.delete(b.id!);
    await failNumbering(db);
    await expectLater(dives.restore(b.id!), throwsA(anything));
    await stopFailingNumbering(db);
    expect(await numbered(), ['A 1', 'C 2']);
  });

  test(
    'T72.10 counting fails with a new start number: nothing changed',
    () async {
      await three();
      await failNumbering(db);
      final diver = (await divers.findById(anna))!;
      await expectLater(
        divers.update(diver.copyWith(firstDiveNumber: 50)),
        throwsA(anything),
      );
      await stopFailingNumbering(db);
      expect((await divers.findById(anna))!.firstDiveNumber, 1);
      expect(await numbered(), ['A 1', 'B 2', 'C 3']);
    },
  );

  test('T72.11 only the numbers of this diver change', () async {
    final b = await three();
    final ben = (await divers.create(
      const Diver(name: 'Ben', firstDiveNumber: 50),
    )).id!;
    await add('X', _day(1), diver: ben);
    await add('Y', _day(2), diver: ben);
    await dives.delete(b.id!);
    expect(await numbered(), ['A 1', 'C 2']);
    expect(await numbered(ben), ['X 50', 'Y 51']);
  });

  test('T72.12 deleted dives do not count', () async {
    final b = await three();
    await dives.delete(b.id!);
    await add('D', _day(2));
    expect(await numbered(), ['A 1', 'D 2', 'C 3']);
  });

  test('T72.18 2000 dives: numbered in a single change', () async {
    final oldest = await add('A', _day(1));
    final row = await db.select(db.dives).getSingle();
    await db.batch((b) {
      for (var i = 2; i <= 2000; i++) {
        b.insert(
          db.dives,
          row.copyWith(
            id: 'dive-$i',
            diveNumber: i,
            startLocal: row.startLocal.add(Duration(days: i)),
          ),
        );
      }
    });

    writes.count = 0;
    await dives.delete(oldest.id!);

    expect(writes.count, lessThanOrEqualTo(2)); // deleted mark and numbers
    final list = await dives.listForDiver(anna);
    expect(
      [for (final d in list.reversed) d.number],
      [for (var i = 1; i <= 1999; i++) i],
    );
  });

  group('with files', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('divedown_t72_'));
    tearDown(() => root.deleteSync(recursive: true));

    Directory support(String name) => Directory(p.join(root.path, name));

    Future<AppDatabase> start(String name) => openAppDatabase(
      supportDirectory: support(name),
      backupExclusion: _NoExclusion(),
    );

    /// A logbook as version 1.0 leaves it: gaps, duplicates, own numbers.
    /// By date: A 7, B 3, C 3, D 900; E is deleted.
    Future<void> oldLogbook(AppDatabase old) async {
      final diver = await DriftDiverRepository(old)
          .create(const Diver(name: 'Anna', firstDiveNumber: 10));
      final repo = DriftDiveRepository(old);
      for (final (i, site) in ['A', 'E', 'B', 'C', 'D'].indexed) {
        final saved = await repo.save(_dive(diver.id!, site, _day(1 + i)));
        if (site == 'E') await repo.delete(saved.dive.id!);
      }
      for (final (site, number) in [
        ('A', 7),
        ('B', 3),
        ('C', 3),
        ('D', 900),
        ('E', 1),
      ]) {
        await old.customStatement(
          'UPDATE dives SET dive_number = ? WHERE site_name = ?',
          [number, site],
        );
      }
    }

    Future<List<(String?, int?)>> logbook(AppDatabase db) async {
      final diver = (await DriftDiverRepository(db).list()).single;
      final list = await DriftDiveRepository(db).listForDiver(diver.id!);
      return [for (final d in list.reversed) (d.siteName, d.number)];
    }

    Future<List<Map<String, Object?>>> everything(AppDatabase db) async {
      final rows = await db
          .customSelect('SELECT * FROM dives ORDER BY id')
          .get();
      final samples = await db
          .customSelect('SELECT * FROM dive_samples ORDER BY dive_id')
          .get();
      return [
        for (final r in [...rows, ...samples])
          {...r.data}
            ..remove('dive_number')
            ..remove('updated_at'),
      ];
    }

    const renumbered = [('A', 10), ('B', 11), ('C', 12), ('D', 13)];
    const untouched = [('A', 7), ('B', 3), ('C', 3), ('D', 900)];

    test(
      'T72.7 app start after the update renumbers the old logbook',
      () async {
        final old = await start('a');
        await oldLogbook(old);
        final before = await everything(old);
        await old.close();

        final opened = await start('a');
        addTearDown(opened.close);

        expect(await logbook(opened), renumbered);
        expect(await everything(opened), before);
      },
    );

    test('T72.7 a start with right numbers writes nothing', () async {
      final first = await start('a');
      await oldLogbook(first);
      await first.close();
      final second = await start('a');
      addTearDown(second.close);
      expect(await logbook(second), renumbered);
      Future<List<Object?>> stamps(AppDatabase db) async => [
        for (final r
            in await db
                .customSelect('SELECT updated_at u FROM dives ORDER BY id')
                .get())
          r.data['u'],
      ];
      final before = await stamps(second);
      await second.close();
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      final third = await start('a');
      addTearDown(third.close);
      expect(await stamps(third), before);
    });

    test('T72.8 restoring an old backup renumbers it', () async {
      LogbookBackup backup(String name) => LogbookBackup(
        folder: Directory(p.join(support(name).path, databaseFolderName)),
        appVersion: '1.0.0',
      );
      final source = await start('source');
      await oldLogbook(source);
      final bytes = await backup('source').create(source);
      await source.close();
      final target = await start('target');
      await DriftDiverRepository(target).list(); // creates the empty schema

      final result = await backup('target')
          .restore(bytes, closeDatabase: target.close);
      expect(result, isA<Restored>());
      final opened = await start('target'); // restartApp does the same
      addTearDown(opened.close);

      expect(await logbook(opened), renumbered);
    });

    test('T72.9 counting fails at the start: old numbers, app opens', () async {
      final old = await start('a');
      await oldLogbook(old);
      await failNumbering(old);
      await old.close();

      final opened = await start('a');
      addTearDown(opened.close);

      expect(await logbook(opened), untouched);
      await stopFailingNumbering(opened);
      await opened.close();
      final again = await start('a');
      addTearDown(again.close);
      expect(await logbook(again), renumbered);
    });
  });
}
