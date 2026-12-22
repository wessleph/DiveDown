// Schema v6 (certifications) and v7 (card image): old logbooks and backups
// open in this app with everything in them (ADR 0004).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:divedown/app/startup.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_certification_repository.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/certification/certification.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../support/test_app.dart';

/// Writes a database file in schema [version] (5 or 6): one dive with a
/// sample, a tank, equipment and a guide; from v6 also a certification.
void _write(File file, int version) {
  final raw = sqlite3.open(file.path);
  raw.execute(File('test/fixtures/db/schema_v$version.sql').readAsStringSync());
  raw.execute('''
    INSERT INTO divers (id, created_at, updated_at, name, first_dive_number)
      VALUES ('eva', 0, 0, 'Eva', 7);
    INSERT INTO dives (id, created_at, updated_at, diver_id, dive_number,
        site_name, source, start_local, duration_s, max_depth_m, notes,
        weight_kg)
      VALUES ('d1', 0, 0, 'eva', 7, 'Elphinstone', 'manual', 1763116920,
        2820, 18.4, 'Longimanus', 6);
    INSERT INTO dive_samples (dive_id, time_s, depth_m)
      VALUES ('d1', 60, 18.4);
    INSERT INTO dive_tanks (dive_id, tank_index, volume_l,
        working_pressure_bar, start_pressure_bar, end_pressure_bar, o2, he)
      VALUES ('d1', 0, 10.9520612, 206.8427, 200, 50, 0.32, 0);
    INSERT INTO equipment (id, created_at, updated_at, diver_id, kind, name)
      VALUES ('e1', 0, 0, 'eva', 'bcd', 'Hydros Pro');
    INSERT INTO dive_equipment (dive_id, equipment_id) VALUES ('d1', 'e1');
    INSERT INTO partners (id, created_at, updated_at, diver_id, name, role)
      VALUES ('p1', 0, 0, 'eva', 'Omar', 'guide');
    INSERT INTO dive_partners (dive_id, partner_id) VALUES ('d1', 'p1');
  ''');
  if (version >= 6) {
    raw.execute('''
      INSERT INTO certifications (id, created_at, updated_at, diver_id,
          organization, name, number)
        VALUES ('c1', 0, 0, 'eva', 'PADI', 'OWD', '111');
    ''');
  }
  raw.execute('PRAGMA user_version = $version;');
  raw.close();
}

/// Every column as `table.name type notnull default pk`, in any order:
/// a migrated table has its new columns at the end.
Future<Set<String>> _columns(AppDatabase db) async {
  final rows = await db.customSelect('''
    SELECT m.name || '.' || c.name || ' ' || c.type || ' ' || c."notnull"
        || ' ' || coalesce(c.dflt_value, '-') || ' ' || c.pk AS line
      FROM sqlite_master m JOIN pragma_table_info(m.name) c
      WHERE m.type = 'table'
  ''').get();
  return {for (final row in rows) row.read<String>('line')};
}

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('divedown_cert_'));
  tearDown(() => root.deleteSync(recursive: true));

  Directory folder(String name) =>
      Directory(p.join(root.path, name, databaseFolderName))
        ..createSync(recursive: true);
  AppDatabase open(Directory dir) =>
      AppDatabase(NativeDatabase(File(p.join(dir.path, databaseFileName))));

  /// The old logbook is complete and the new fields can be used.
  Future<void> expectMigrated(AppDatabase db, int from) async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), AppDatabase.latestSchemaVersion);

    final dive = (await DriftDiveRepository(db).findById('d1'))!;
    expect(
      (dive.number, dive.siteName, dive.durationS, dive.maxDepthM),
      (7, 'Elphinstone', 2820, 18.4),
    );
    expect((dive.notes, dive.weightKg), ('Longimanus', 6));
    expect(dive.samples.single.depthM, 18.4);
    final tank = dive.tanks.single;
    expect(
      (tank.volumeL, tank.workingPressureBar, tank.gas!.o2),
      (10.9520612, 206.8427, 0.32),
    );
    expect((tank.startPressureBar, tank.endPressureBar), (200, 50));
    final equipment = await DriftEquipmentRepository(db).forDive('d1');
    expect(equipment.single.name, 'Hydros Pro');
    expect(dive.partners!.single.name, 'Omar');

    final repo = DriftCertificationRepository(db);
    final old = await repo.list('eva');
    expect(
      [for (final c in old) (c.organization, c.name, c.number, c.cardImage)],
      [if (from >= 6) ('PADI', 'OWD', '111', null)],
    );
    final image = Uint8List.fromList([137, 80, 78, 71]);
    final saved = await repo.save(
      'eva',
      old.isEmpty
          ? Certification(organization: 'SSI', name: 'AOWD', cardImage: image)
          : old.single.copyWith(cardImage: image),
    );
    final now = (await repo.list('eva')).single;
    expect(now.id, saved.id);
    expect(now.cardImage, image);
  }

  for (final version in [5, 6]) {
    test('migration v$version → latest keeps the logbook', () async {
      final dir = folder('old');
      _write(File(p.join(dir.path, databaseFileName)), version);
      final db = open(dir);
      addTearDown(db.close);
      await expectMigrated(db, version);

      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(await _columns(db), await _columns(fresh));
    });

    test('a backup in schema v$version restores', () async {
      final file = File(p.join(folder('source').path, databaseFileName));
      _write(file, version);
      final data = file.readAsBytesSync();
      final archive = Archive()
        ..addFile(
          ArchiveFile.string(
            'manifest.json',
            jsonEncode({
              'format': backupFormat,
              'appVersion': '1.2.0',
              'schemaVersion': version,
              'createdAt': '2026-12-18T10:00:00.000Z',
              'sha256': sha256.convert(data).toString(),
              'diveCount': 1,
            }),
          ),
        )
        ..addFile(ArchiveFile.bytes('divedown.sqlite', data));

      final target = folder('target');
      final empty = open(target);
      await seedActiveDiver(empty);
      final result = await LogbookBackup(folder: target, appVersion: '1.3.0')
          .restore(
            Uint8List.fromList(ZipEncoder().encode(archive)),
            closeDatabase: empty.close,
          );
      expect(result, isA<Restored>());
      final restored = open(target);
      addTearDown(restored.close);
      await expectMigrated(restored, version);
    });
  }
}
