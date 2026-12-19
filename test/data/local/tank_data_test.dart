// T77.2, T77.6: the working pressure of a tank in the database (ADR 0010).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:divedown/app/startup.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/test_app.dart';

const _al80 = DiveTank(
  index: 0,
  volumeL: 10.9520612,
  workingPressureBar: 206.8427,
  startPressureBar: 200,
  endPressureBar: 50,
);

/// Writes a database file in schema v4: one dive, two tanks, a guide.
void _writeV4(File file) {
  final raw = sqlite3.open(file.path);
  raw.execute(File('test/fixtures/db/schema_v4.sql').readAsStringSync());
  raw.execute('''
    INSERT INTO divers (id, created_at, updated_at, name, first_dive_number)
      VALUES ('eva', 0, 0, 'Eva', 7);
    INSERT INTO dives (id, created_at, updated_at, diver_id, dive_number,
        site_name, source, start_local, duration_s, max_depth_m, weight_kg)
      VALUES ('d1', 0, 0, 'eva', 7, 'Elphinstone', 'manual', 1763116920,
        2820, 18.4, 6);
    INSERT INTO dive_tanks (dive_id, tank_index, volume_l,
        start_pressure_bar, end_pressure_bar, o2, he)
      VALUES ('d1', 0, 12.04, 201.5, 60.5, 0.32, 0), ('d1', 1, NULL, 180,
        NULL, NULL, NULL);
    INSERT INTO partners (id, created_at, updated_at, diver_id, name, role)
      VALUES ('p1', 0, 0, 'eva', 'Omar', 'guide');
    INSERT INTO dive_partners (dive_id, partner_id) VALUES ('d1', 'p1');
    PRAGMA user_version = 4;
  ''');
  raw.close();
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('divedown_tank_'));
  tearDown(() => root.deleteSync(recursive: true));

  Directory folder(String name) =>
      Directory(p.join(root.path, name, databaseFolderName))
        ..createSync(recursive: true);
  AppDatabase open(Directory dir) =>
      AppDatabase(NativeDatabase(File(p.join(dir.path, databaseFileName))));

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

  /// The v4 dive as it was, with no working pressure.
  Future<void> expectV4Dive(AppDatabase db) async {
    final dive = (await DriftDiveRepository(db).findById('d1'))!;
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), AppDatabase.latestSchemaVersion);
    expect(dive.number, 7);
    expect(dive.weightKg, 6);
    expect(dive.partners!.single.name, 'Omar');
    final [a, b] = dive.tanks;
    expect(
      (a.volumeL, a.startPressureBar, a.endPressureBar, a.gas!.o2),
      (12.04, 201.5, 60.5, 0.32),
    );
    expect((b.volumeL, b.startPressureBar, b.gas), (null, 180, null));
    expect([a.workingPressureBar, b.workingPressureBar], [null, null]);
  }

  test('T77.2 migration v4 → v5 keeps the tanks', () async {
    final dir = folder('v4');
    _writeV4(File(p.join(dir.path, databaseFileName)));
    final db = open(dir);
    addTearDown(db.close);
    await expectV4Dive(db);

    final repo = DriftDiveRepository(db);
    final dive = (await repo.findById('d1'))!;
    await repo.save(dive.copyWith(tanks: const [_al80]));
    expect(
      (await repo.findById('d1'))!.tanks.single.workingPressureBar,
      206.8427,
    );
  });

  test('T77.2 a backup in schema v4 restores', () async {
    final source = folder('source');
    final file = File(p.join(source.path, databaseFileName));
    _writeV4(file);
    final data = file.readAsBytesSync();
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'manifest.json',
          jsonEncode({
            'format': backupFormat,
            'appVersion': '1.2.0',
            'schemaVersion': 4,
            'createdAt': '2026-12-17T10:00:00.000Z',
            'sha256': sha256.convert(data).toString(),
            'diveCount': 1,
          }),
        ),
      )
      ..addFile(ArchiveFile.bytes('divedown.sqlite', data));
    await expectV4Dive(
      await restore(Uint8List.fromList(ZipEncoder().encode(archive))),
    );
  });

  test('T77.6 saved, listed for the statistics, backed up', () async {
    final source = folder('source');
    final db = open(source);
    final eva = (await seedActiveDiver(db, name: 'Eva')).id!;
    final dive = await seedDive(db, exampleDive(eva, tanks: const [_al80]));
    final listed = await DriftDiveRepository(db).listWithTanksForDiver(eva);
    final bytes = await LogbookBackup(
      folder: source,
      appVersion: '1.2.0',
    ).create(db);
    await db.close();

    final restored = await restore(bytes);
    final tank = (await DriftDiveRepository(restored).findById(dive.id!))!
        .tanks
        .single;
    expect(tank.volumeL, 10.9520612);
    expect(tank.workingPressureBar, 206.8427);
    expect(listed.single.tanks.single.workingPressureBar, 206.8427);
  });
}
