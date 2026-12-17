// T78.1-T78.5, T78.9-T78.13, T78.15, T78.20, T78.22: dive partners in the
// database (ADR 0011).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:divedown/app/startup.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_partner_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/test_app.dart';

const _anna = Partner(name: 'Anna');
const _ben = Partner(name: 'Ben');
const _omar = Partner(name: 'Omar', role: PartnerRole.guide);

/// Writes a database file in schema v3 with one dive, equipment and lead.
void _writeV3(File file) {
  final raw = sqlite3.open(file.path);
  raw.execute(File('test/fixtures/db/schema_v3.sql').readAsStringSync());
  raw.execute('''
    INSERT INTO divers (id, created_at, updated_at, name, first_dive_number)
      VALUES ('eva', 0, 0, 'Eva', 7);
    INSERT INTO dives (id, created_at, updated_at, diver_id, dive_number,
        site_name, source, start_local, duration_s, max_depth_m, weight_kg)
      VALUES ('d1', 0, 0, 'eva', 7, 'Elphinstone', 'manual', 1763116920,
        2820, 18.4, 6);
    INSERT INTO equipment (id, created_at, updated_at, diver_id, kind, name)
      VALUES ('e1', 0, 0, 'eva', 'bcd', 'Hydros Pro');
    INSERT INTO dive_equipment (dive_id, equipment_id) VALUES ('d1', 'e1');
    PRAGMA user_version = 3;
  ''');
  raw.close();
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('divedown_partner_'));
  tearDown(() => root.deleteSync(recursive: true));

  Directory folder(String name) =>
      Directory(p.join(root.path, name, databaseFolderName))
        ..createSync(recursive: true);
  AppDatabase open(Directory dir) =>
      AppDatabase(NativeDatabase(File(p.join(dir.path, databaseFileName))));

  test('T78.1 migration v3 → v4 keeps everything', () async {
    final dir = folder('v3');
    _writeV3(File(p.join(dir.path, databaseFileName)));
    final db = open(dir);
    addTearDown(db.close);
    final repo = DriftDiveRepository(db);

    final dive = (await repo.findById('d1'))!;
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    // Runs on to the newest schema (v5 since T77).
    expect(version.read<int>('user_version'), AppDatabase.latestSchemaVersion);
    expect(dive.number, 7);
    expect(dive.weightKg, 6);
    expect(dive.equipmentIds, ['e1']);
    expect(dive.partners, isEmpty);

    await repo.save(dive.copyWith(partners: [_anna]));
    expect((await repo.findById('d1'))!.partners!.single.name, 'Anna');
  });

  group('repository', () {
    late AppDatabase db;
    late DriftDiveRepository dives;
    late DriftPartnerRepository partners;
    late String eva;
    setUp(() async {
      db = newTestDatabase();
      dives = DriftDiveRepository(db);
      partners = DriftPartnerRepository(db);
      eva = (await seedActiveDiver(db, name: 'Eva')).id!;
    });
    tearDown(() => db.close());

    /// Saves a dive on this day of November and reads it back.
    Future<Dive> dive(int day, List<Partner>? with_) async {
      final saved = await dives.save(
        exampleDive(
          eva,
          number: day,
          start: DateTime.utc(2026, 11, day, 10),
        ).copyWith(partners: with_),
      );
      return (await dives.findById(saved.dive.id!))!;
    }

    Future<List<String>> names() async => [
      for (final x in await partners.list(eva)) x.name,
    ];

    Future<Partner> named(String name) async =>
        (await partners.list(eva)).singleWhere((x) => x.name == name);

    test('T78.2 list by name, rename on old dives too, delete hides', () async {
      final d = await dive(1, const [
        Partner(name: 'tom'),
        _ben,
        Partner(name: ' Anna '),
      ]);
      expect(await names(), ['Anna', 'Ben', 'tom']);

      final tom = await named('tom');
      await partners.update(Partner(id: tom.id, name: ' Thomas '));
      expect([
        for (final x in (await dives.findById(d.id!))!.partners!) x.name,
      ], unorderedEquals(['Anna', 'Ben', 'Thomas']));

      await partners.delete(tom.id!);
      expect(await names(), ['Anna', 'Ben']);
    });

    test('T78.3 the same name is the same person', () async {
      final first = await dive(1, const [_anna, Partner(name: 'Özil')]);
      final second = await dive(2, const [
        Partner(name: ' anna ', role: PartnerRole.guide),
        Partner(name: 'özil'),
      ]);
      expect(
        {for (final x in second.partners!) x.id},
        {for (final x in first.partners!) x.id},
      );
      expect(await names(), ['Anna', 'Özil']);
      expect((await named('Anna')).role, PartnerRole.buddy);
    });

    test('T78.4 a deleted name comes back as the same person', () async {
      final old = await dive(1, const [_anna]);
      await partners.delete(old.partners!.single.id!);
      expect((await dives.findById(old.id!))!.partners!.single.deleted, isTrue);

      await dive(2, const [Partner(name: 'Anna', role: PartnerRole.guide)]);
      final again = (await dives.findById(old.id!))!.partners!.single;
      expect(again.id, old.partners!.single.id);
      expect(again.deleted, isFalse);
      expect(again.role, PartnerRole.guide);
    });

    test('T78.5 renaming to a taken name is refused', () async {
      await dive(1, const [_anna, _ben]);
      final ben = await named('Ben');
      await expectLater(
        partners.update(Partner(id: ben.id, name: 'ANNA')),
        throwsA(isA<PartnerNameTaken>()),
      );
      expect(await names(), ['Anna', 'Ben']);
      // Its own name in another spelling is fine.
      await partners.update(Partner(id: ben.id, name: 'BEN'));
      expect(await names(), ['Anna', 'BEN']);
    });

    test(
      'T78.5 renaming to the name of someone deleted joins the two',
      () async {
        final both = await dive(1, const [_anna, Partner(name: 'Ana')]);
        final old = await dive(2, const [_anna]);
        await partners.delete((await named('Anna')).id!);
        final ana = await named('Ana');
        await partners.update(Partner(id: ana.id, name: 'Anna'));
        for (final d in [both, old]) {
          final now = (await dives.findById(d.id!))!.partners!.single;
          expect((now.id, now.name, now.deleted), (ana.id, 'Anna', false));
        }
        expect((await partners.ranking(eva)).single.dives, 2);
      },
    );

    test('T78.9 recent: newest dives first', () async {
      await dive(1, const [_anna, _omar]);
      await dive(3, const [_ben]);
      await dive(2, const [_anna]);
      expect(
        [for (final x in await partners.recent(eva)) x.name],
        ['Ben', 'Anna', 'Omar'],
      );
    });

    test('T78.10 partners change only when given', () async {
      final d = await dive(1, const [_anna, _ben]);
      await dives.save(d.copyWith(notes: 'schön'));
      expect((await dives.findById(d.id!))!.partners, hasLength(2));

      await dives.save(
        d.copyWith(partners: [d.partners!.firstWhere((x) => x.name == 'Ben')]),
      );
      expect((await dives.findById(d.id!))!.partners!.single.name, 'Ben');
      await dives.save(d.copyWith(partners: const []));
      expect((await dives.findById(d.id!))!.partners, isEmpty);
      expect(await names(), ['Anna', 'Ben'], reason: 'the people stay');
    });

    test('T78.11 null keeps the links, as when an import replaces the dive; '
        'deleting and restoring too', () async {
      final d = await dive(1, const [_anna]);
      // What ImportService writes: the dive built anew, without partners.
      await dives.save(
        exampleDive(eva, start: d.start).copyWith(id: d.id, number: d.number),
      );
      expect((await dives.findById(d.id!))!.partners!.single.name, 'Anna');

      await dives.delete(d.id!);
      await dives.restore(d.id!);
      expect((await dives.findById(d.id!))!.partners!.single.name, 'Anna');
    });

    test(
      'T78.11 an import that replaces the dive keeps the partners',
      () async {
        ImportedDive imported(double depth) => ImportedDive(
          source: DiveSource.diveComputer,
          sourceId: 'eon-1',
          start: DateTime.utc(2026, 3, 1, 10),
          durationS: 2820,
          maxDepthM: depth,
        );
        final service = ImportService(dives);
        final first = await service.importDives(eva, [imported(18)]);
        final id = (first.single as Saved).saved.id!;
        await dives.save(
          (await dives.findById(id))!.copyWith(partners: const [_anna, _omar]),
        );
        await service.importDives(eva, [imported(19)], confirmed: {0});
        final replaced = (await dives.findById(id))!;
        expect(replaced.maxDepthM, 19);
        expect([for (final x in replaced.partners!) x.name], ['Anna', 'Omar']);
      },
    );

    test('T78.13 ranking: most dives first, deleted dives do not count, '
        'deleted people do', () async {
      for (var day = 1; day <= 3; day++) {
        await dive(day, [_anna, if (day > 1) _ben, if (day == 3) _omar]);
      }
      await dive(4, null);
      final gone = await dive(5, const [_omar, _omar]);
      await dives.delete(gone.id!);
      await partners.delete((await named('Ben')).id!);

      final ranking = await partners.ranking(eva);
      expect(
        [for (final r in ranking) (r.partner.name, r.dives)],
        [('Anna', 3), ('Ben', 2), ('Omar', 1)],
      );
      expect(ranking[1].partner.deleted, isTrue);
      expect(await partners.ranking(eva, limit: 1), hasLength(1));
    });

    test('T78.20 a new role counts for old dives too', () async {
      final a = await dive(1, const [_omar]);
      final b = await dive(2, const [_omar]);
      final omar = await named('Omar');
      expect(omar.role, PartnerRole.guide);
      await partners.update(Partner(id: omar.id, name: 'Omar'));
      for (final d in [a, b]) {
        final now = (await dives.findById(d.id!))!.partners!.single;
        expect((now.id, now.role), (omar.id, PartnerRole.buddy));
      }
    });

    test('T78.22 an unknown role counts as buddy', () async {
      final d = await dive(1, const [_omar]);
      await db.customStatement("UPDATE partners SET role = 'captain'");
      expect((await named('Omar')).role, PartnerRole.buddy);
      expect(
        (await dives.findById(d.id!))!.partners!.single.role,
        PartnerRole.buddy,
      );
    });

    test('T78.7 a dive that cannot be saved leaves nobody behind', () async {
      await db.customStatement(
        'CREATE TRIGGER broken BEFORE INSERT ON dive_partners '
        "BEGIN SELECT RAISE(ABORT, 'disk I/O error'); END",
      );
      await expectLater(dive(1, const [_anna]), throwsA(anything));
      expect(await names(), isEmpty);
      expect(await dives.listForDiver(eva), isEmpty);
    });
  });

  group('T78.15 backup', () {
    Future<AppDatabase> restore(Uint8List bytes) async {
      final target = folder('target');
      final empty = open(target);
      await seedActiveDiver(empty);
      final result = await LogbookBackup(
        folder: target,
        appVersion: '1.2.0',
      ).restore(bytes, closeDatabase: empty.close);
      expect(result, isA<Restored>());
      final restored = open(target);
      addTearDown(restored.close);
      return restored;
    }

    test('keeps name and role', () async {
      final source = folder('source');
      final db = open(source);
      final eva = await seedActiveDiver(db, name: 'Eva');
      final dive = await seedDive(
        db,
        exampleDive(eva.id!).copyWith(partners: [_omar]),
      );
      final bytes = await LogbookBackup(
        folder: source,
        appVersion: '1.2.0',
      ).create(db);
      await db.close();
      final restored = await restore(bytes);
      final omar = (await DriftDiveRepository(restored).findById(dive.id!))!
          .partners!
          .single;
      expect((omar.name, omar.role), ('Omar', PartnerRole.guide));
    });

    test(
      'a backup from version 1.1 (schema v3) opens without partners',
      () async {
        final source = folder('source');
        final file = File(p.join(source.path, databaseFileName));
        _writeV3(file);
        final data = file.readAsBytesSync();
        // Put together by hand: the app would migrate the file first.
        final archive = Archive()
          ..addFile(
            ArchiveFile.string(
              'manifest.json',
              jsonEncode({
                'format': backupFormat,
                'appVersion': '1.1.0',
                'schemaVersion': 3,
                'createdAt': '2026-12-04T10:00:00.000Z',
                'sha256': sha256.convert(data).toString(),
                'diveCount': 1,
              }),
            ),
          )
          ..addFile(ArchiveFile.bytes('divedown.sqlite', data));
        final restored = await restore(
          Uint8List.fromList(ZipEncoder().encode(archive)),
        );
        final dive = (await DriftDiveRepository(restored).findById('d1'))!;
        expect(dive.number, 7);
        expect(dive.partners, isEmpty);
        expect(await DriftPartnerRepository(restored).list('eva'), isEmpty);
      },
    );
  });
}
