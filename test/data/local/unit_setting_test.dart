// T76.2, T76.4, T76.17: the setting „Einheiten“ (ADR 0010).
import 'dart:io';

import 'package:divedown/app/startup.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../support/test_app.dart';

void main() {
  test('T76.2 metric when never set or unreadable', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    final settings = DriftAppSettings(db);
    expect(await settings.unitSystem(), UnitSystem.metric);

    await db
        .into(db.appMeta)
        .insert(AppMetaCompanion.insert(key: unitSystemKey, value: 'furlong'));
    expect(await settings.unitSystem(), UnitSystem.metric);
  });

  test('T76.4 the choice is kept', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    for (final system in UnitSystem.values) {
      await DriftAppSettings(db).setUnitSystem(system);
      expect(await DriftAppSettings(db).unitSystem(), system);
    }
  });

  group('T76.17 backup', () {
    late Directory root;
    setUp(() => root = Directory.systemTemp.createTempSync('divedown_units_'));
    tearDown(() => root.deleteSync(recursive: true));

    Directory folder(String name) =>
        Directory(p.join(root.path, name, databaseFolderName))
          ..createSync(recursive: true);
    AppDatabase open(Directory dir) =>
        AppDatabase(NativeDatabase(File(p.join(dir.path, databaseFileName))));

    /// The units after restoring a backup whose setting is [stored].
    Future<UnitSystem> afterRestore(String? stored) async {
      final source = folder('source');
      final db = open(source);
      final diver = await seedActiveDiver(db);
      await seedDive(db, exampleDive(diver.id!));
      if (stored != null) {
        await db
            .into(db.appMeta)
            .insert(AppMetaCompanion.insert(key: unitSystemKey, value: stored));
      }
      final bytes = await LogbookBackup(
        folder: source,
        appVersion: '1.2.0',
      ).create(db);
      await db.close();

      final target = folder('target');
      final empty = open(target);
      await seedActiveDiver(empty);
      final result = await LogbookBackup(
        folder: target,
        appVersion: '1.2.0',
      ).restore(bytes, closeDatabase: empty.close);
      expect(result, isA<Restored>());

      final restored = open(target);
      try {
        return await DriftAppSettings(restored).unitSystem();
      } finally {
        await restored.close();
      }
    }

    test('keeps imperial', () async {
      expect(await afterRestore('imperial'), UnitSystem.imperial);
    });

    test('an old backup without the setting is metric', () async {
      expect(await afterRestore(null), UnitSystem.metric);
    });
  });
}
