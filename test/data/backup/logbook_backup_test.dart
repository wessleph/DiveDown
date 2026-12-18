// T11.1-T11.8: backup and restore of the logbook (security.md O1 a),
// ui-spec §5.12). Real database files in a temporary folder.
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
import 'package:divedown/domain/dive/diver.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('divedown_backup_'));
  tearDown(() => root.deleteSync(recursive: true));

  Directory folder(String name) =>
      Directory(p.join(root.path, name, databaseFolderName))
        ..createSync(recursive: true);

  AppDatabase open(Directory dir) =>
      AppDatabase(NativeDatabase(File(p.join(dir.path, databaseFileName))));

  /// One diver with ten dives (one diver per app, ui-spec §2).
  Future<AppDatabase> seeded(Directory dir) async {
    final db = open(dir);
    final diver = await DriftDiverRepository(db)
        .create(const Diver(name: 'Anna', firstDiveNumber: 101));
    final dives = DriftDiveRepository(db);
    for (var i = 0; i < 10; i++) {
      await dives.save(
        Dive(
          diverId: diver.id!,
          source: DiveSource.manual,
          siteName: 'Platz $i',
          start: DateTime.utc(2026, 11, 1 + i, 9),
          durationS: 2400 + i,
          maxDepthM: 10.0 + i,
          samples: [
            for (var t = 0; t <= 600; t += 60) DiveSample(timeS: t, depthM: 5),
          ],
        ),
      );
    }
    return db;
  }

  LogbookBackup backupFor(
    Directory dir, {
    int? maxBytes,
    int? maxUnpackedBytes,
    DatabaseWriter? w,
  }) => LogbookBackup(
    folder: dir,
    appVersion: '1.0.0',
    maxBytes: maxBytes ?? maxBackupBytes,
    maxUnpackedBytes: maxUnpackedBytes ?? maxUnpackedBackupBytes,
    writeDatabase: w,
  );

  Archive unzip(Uint8List bytes) => ZipDecoder().decodeBytes(bytes);

  Uint8List zip(Map<String, List<int>> entries) {
    final archive = Archive();
    for (final e in entries.entries) {
      archive.addFile(ArchiveFile.bytes(e.key, e.value));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Map<String, Object?> manifestOf(Uint8List bytes) {
    final file = unzip(bytes).findFile('manifest.json')!;
    return jsonDecode(utf8.decode(file.content)) as Map<String, Object?>;
  }

  List<int> dbOf(Uint8List bytes) =>
      unzip(bytes).findFile('divedown.sqlite')!.content;

  test('T11.1 the backup is a ZIP with the database and a manifest', () async {
    final dir = folder('a');
    final db = await seeded(dir);
    addTearDown(db.close);

    final bytes = await backupFor(dir).create(db);

    final names = {for (final f in unzip(bytes).files) f.name};
    expect(names, {'manifest.json', 'divedown.sqlite'});
    final manifest = manifestOf(bytes);
    expect(manifest['format'], 1);
    expect(manifest['appVersion'], '1.0.0');
    expect(manifest['schemaVersion'], db.schemaVersion);
    expect(manifest['diveCount'], 10);
    expect(DateTime.parse(manifest['createdAt']! as String).isUtc, isTrue);
    expect(manifest['sha256'], sha256.convert(dbOf(bytes)).toString());
    expect(utf8.decode(dbOf(bytes).sublist(0, 15)), 'SQLite format 3');

    final check = backupFor(dir).inspect(bytes);
    expect(check, isA<BackupReadable>());
    expect((check as BackupReadable).manifest.diveCount, 10);
  });

  test('T11.2 restore into an empty app gives the same logbook', () async {
    final source = folder('source');
    final db = await seeded(source);
    final bytes = await backupFor(source).create(db);
    await db.close();

    final target = folder('target');
    final empty = open(target);
    await DriftDiverRepository(empty).list(); // creates the empty schema
    var closed = false;

    final result = await backupFor(target).restore(
      bytes,
      closeDatabase: () async {
        closed = true;
        await empty.close();
      },
    );

    expect(result, isA<Restored>());
    expect(closed, isTrue);
    final restored = open(target);
    addTearDown(restored.close);
    final divers = await DriftDiverRepository(restored).list();
    expect(divers.single.name, 'Anna');
    expect(divers.single.firstDiveNumber, 101);
    final dives = await DriftDiveRepository(restored)
        .listForDiver(divers.single.id!);
    expect(dives, hasLength(10));
    expect(
      [for (final d in dives.reversed) d.number],
      [for (var n = 101; n <= 110; n++) n],
    );
    expect(dives.first.siteName, 'Platz 9');
    expect(dives.first.samples, hasLength(11));
  });

  test(
    'T11.3 wrong checksum: corrupt, the live database is untouched',
    () async {
      final dir = folder('a');
      final db = await seeded(dir);
      addTearDown(db.close);
      final good = await backupFor(dir).create(db);
      final broken = Uint8List.fromList(dbOf(good));
      broken[broken.length ~/ 2] ^= 0xFF;
      final bytes = zip({
        'manifest.json': utf8.encode(jsonEncode(manifestOf(good))),
        'divedown.sqlite': broken,
      });

      expect(
        (backupFor(dir).inspect(bytes) as BackupRejected).problem,
        BackupProblem.corrupt,
      );
      var closed = false;
      final result = await backupFor(dir)
          .restore(bytes, closeDatabase: () async => closed = true);
      expect((result as RestoreRejected).problem, BackupProblem.corrupt);
      expect(closed, isFalse);
      expect(await DriftDiverRepository(db).list(), hasLength(1));
    },
  );

  test('T11.2 a backup from schema v2 restores into this app (T40)', () async {
    // A v2 database file as an app before T40 wrote it.
    final old = folder('old');
    final file = File(p.join(old.path, databaseFileName));
    final raw = sqlite3.open(file.path);
    raw.execute(File('test/fixtures/db/schema_v2.sql').readAsStringSync());
    raw.execute('''
      INSERT INTO divers (id, created_at, updated_at, name, first_dive_number)
        VALUES ('anna', 0, 0, 'Anna', 1);
      INSERT INTO dives (id, created_at, updated_at, diver_id, dive_number,
          site_name, source, start_local, duration_s, max_depth_m, weight_kg)
        VALUES ('d1', 0, 0, 'anna', 7, 'Elphinstone', 'manual', 1763116920,
          2820, 18.4, 6);
      PRAGMA user_version = 2;
    ''');
    raw.close();
    final data = file.readAsBytesSync();
    final bytes = zip({
      'manifest.json': utf8.encode(
        jsonEncode({
          'format': backupFormat,
          'appVersion': '1.0.0',
          'schemaVersion': 2,
          'createdAt': '2026-11-26T10:00:00.000Z',
          'sha256': sha256.convert(data).toString(),
          'diveCount': 1,
        }),
      ),
      'divedown.sqlite': data,
    });

    final target = folder('target');
    final empty = open(target);
    await DriftDiverRepository(empty).list();
    final result = await backupFor(target)
        .restore(bytes, closeDatabase: empty.close);

    expect(result, isA<Restored>());
    final restored = open(target);
    addTearDown(restored.close);
    final dive = (await DriftDiveRepository(restored).findById('d1'))!;
    expect(dive.number, 7);
    expect(dive.weightKg, 6);
    expect(dive.kinds, isEmpty);
    await DriftDiveRepository(restored)
        .save(dive.copyWith(visibility: WaterVisibility.good));
    expect(
      (await DriftDiveRepository(restored).findById('d1'))!.visibility,
      WaterVisibility.good,
    );
  });

  test('T11.4 schema newer than the app: newerVersion', () async {
    final dir = folder('a');
    final db = await seeded(dir);
    addTearDown(db.close);
    final good = await backupFor(dir).create(db);
    final manifest = manifestOf(good)..['schemaVersion'] = db.schemaVersion + 1;
    final bytes = zip({
      'manifest.json': utf8.encode(jsonEncode(manifest)),
      'divedown.sqlite': dbOf(good),
    });

    expect(
      (backupFor(dir).inspect(bytes) as BackupRejected).problem,
      BackupProblem.newerVersion,
    );
  });

  group('T47.5 a manipulated backup never replaces the logbook (K6)', () {
    /// The archive of [good] with [data] as database and a fitting checksum.
    Uint8List tampered(
      Uint8List good,
      List<int> data, [
      Map<String, Object?> changes = const {},
    ]) {
      final manifest = manifestOf(good)
        ..['sha256'] = sha256.convert(data).toString()
        ..addAll(changes);
      return zip({
        'manifest.json': utf8.encode(jsonEncode(manifest)),
        'divedown.sqlite': data,
      });
    }

    Future<(Directory, Uint8List)> good() async {
      final dir = folder('a');
      final db = await seeded(dir);
      final bytes = await backupFor(dir).create(db);
      await db.close();
      return (dir, bytes);
    }

    Future<void> expectRejected(
      Directory dir,
      Uint8List bytes,
      BackupProblem problem, {
      int? maxUnpackedBytes,
    }) async {
      final backup = backupFor(dir, maxUnpackedBytes: maxUnpackedBytes);
      expect((backup.inspect(bytes) as BackupRejected).problem, problem);
      var closed = false;
      final result = await backup.restore(
        bytes,
        closeDatabase: () async => closed = true,
      );
      expect((result as RestoreRejected).problem, problem);
      expect(closed, isFalse, reason: 'the live logbook was not touched');
    }

    test('unpacks to more than the limit: tooLarge, not unpacked', () async {
      final (dir, bytes) = await good();
      // A few kilobytes that would unpack to 20 MB.
      final bomb = tampered(bytes, Uint8List(20 * 1024 * 1024));
      expect(bomb.length, lessThan(100 * 1024));
      await expectRejected(
        dir,
        bomb,
        BackupProblem.tooLarge,
        maxUnpackedBytes: 1024 * 1024,
      );
    });

    test(
      'user_version in the file differs from the manifest: corrupt',
      () async {
        final (dir, bytes) = await good();
        final data = Uint8List.fromList(dbOf(bytes));
        // SQLite header bytes 60-63: user_version, big-endian.
        data[63] = 1;
        await expectRejected(dir, tampered(bytes, data), BackupProblem.corrupt);
      },
    );

    test('SQLite header, but broken content: corrupt', () async {
      final (dir, bytes) = await good();
      final data = Uint8List.fromList(dbOf(bytes));
      for (var i = 4096; i < data.length; i++) {
        data[i] = 0xA5;
      }
      await expectRejected(dir, tampered(bytes, data), BackupProblem.corrupt);
    });

    test('schema version 0 or negative dive count: invalid', () async {
      final (dir, bytes) = await good();
      final data = dbOf(bytes);
      await expectRejected(
        dir,
        tampered(bytes, data, {'schemaVersion': 0}),
        BackupProblem.invalid,
      );
      await expectRejected(
        dir,
        tampered(bytes, data, {'diveCount': -1}),
        BackupProblem.invalid,
      );
    });

    test(
      'valid SQLite file without DiveDown tables is rejected as corrupt',
      () async {
        final (dir, bytes) = await good();
        final emptyFile = File(p.join(dir.path, 'empty.sqlite'));
        final raw = sqlite3.open(emptyFile.path);
        raw.execute('CREATE TABLE unrelated (x INT); PRAGMA user_version = 5;');
        raw.close();
        final emptyBytes = emptyFile.readAsBytesSync();
        await expectRejected(
          dir,
          tampered(bytes, emptyBytes),
          BackupProblem.corrupt,
        );
      },
    );

    test(
      'ZIP bomb with spoofed small uncompressed header is rejected',
      () async {
        final (dir, bytes) = await good();
        // Create a 2 MB zero payload compressed to a few KB, then overwrite the
        // ZIP uncompressedSize fields (both local file header and central dir)
        // to claim only 100 bytes.
        final bomb = Uint8List.fromList(
          tampered(bytes, Uint8List(2 * 1024 * 1024)),
        );
        final view = ByteData.sublistView(bomb);
        const targetSize = 2 * 1024 * 1024;
        var patched = 0;
        for (var i = 0; i <= bomb.length - 4; i++) {
          if (view.getUint32(i, Endian.little) == targetSize) {
            view.setUint32(i, 100, Endian.little);
            patched++;
          }
        }
        expect(patched, greaterThanOrEqualTo(2));
        await expectRejected(
          dir,
          bomb,
          BackupProblem.corrupt,
          maxUnpackedBytes: 256 * 1024,
        );
      },
    );
  });

  group('T11.5 invalid files', () {
    test('an entry named ../evil: invalid, nothing written outside', () async {
      final dir = folder('a');
      final db = await seeded(dir);
      addTearDown(db.close);
      final good = await backupFor(dir).create(db);
      final bytes = zip({
        'manifest.json': utf8.encode(jsonEncode(manifestOf(good))),
        'divedown.sqlite': dbOf(good),
        '../evil': utf8.encode('x'),
      });

      final result = await backupFor(dir)
          .restore(bytes, closeDatabase: () async {});
      expect((result as RestoreRejected).problem, BackupProblem.invalid);
      expect(File(p.join(dir.parent.path, 'evil')).existsSync(), isFalse);
      expect(File(p.join(dir.path, 'evil')).existsSync(), isFalse);
    });

    test('not a ZIP, or no manifest: invalid', () {
      final backup = backupFor(folder('a'));
      expect(
        (backup.inspect(
          Uint8List.fromList(utf8.encode('hello')),
        ) as BackupRejected).problem,
        BackupProblem.invalid,
      );
      expect(
        (backup.inspect(
          zip({
            'divedown.sqlite': [1, 2, 3],
          }),
        ) as BackupRejected).problem,
        BackupProblem.invalid,
      );
    });
  });

  test('T11.6 writing fails: the previous logbook comes back', () async {
    final source = folder('source');
    final other = await seeded(source);
    final bytes = await backupFor(source).create(other);
    await other.close();

    final dir = folder('live');
    final live = open(dir);
    final anna = await DriftDiverRepository(live)
        .create(const Diver(name: 'Lena'));
    await DriftDiveRepository(live).save(
      Dive(
        diverId: anna.id!,
        source: DiveSource.manual,
        start: DateTime.utc(2026, 1, 1),
        durationS: 60,
        maxDepthM: 3,
      ),
    );

    final failing = backupFor(
      dir,
      w: (target, data) async {
        await target.writeAsBytes(data.sublist(0, data.length ~/ 3));
        throw const FileSystemException('disk full');
      },
    );
    final result = await failing.restore(bytes, closeDatabase: live.close);

    expect(result, isA<RestoreFailed>());
    final reopened = open(dir);
    addTearDown(reopened.close);
    final divers = await DriftDiverRepository(reopened).list();
    expect(divers.single.name, 'Lena');
    expect(
      await DriftDiveRepository(reopened).listForDiver(divers.single.id!),
      hasLength(1),
    );
  });

  test(
    'T46.7 the copy of the old logbook fails: RestoreFailed, no throw (K4)',
    () async {
      final source = folder('source');
      final other = await seeded(source);
      final bytes = await backupFor(source).create(other);
      await other.close();

      final dir = folder('live');
      final live = open(dir);
      await DriftDiverRepository(live).create(const Diver(name: 'Lena'));
      // Where the copy would go is a folder: copying fails like a full disk.
      Directory(p.join(dir.path, LogbookBackup.previousDatabaseName))
          .createSync();

      final result = await backupFor(dir)
          .restore(bytes, closeDatabase: live.close);

      expect(result, isA<RestoreFailed>());
      final reopened = open(dir);
      addTearDown(reopened.close);
      expect((await DriftDiverRepository(reopened).list()).single.name, 'Lena');
    },
  );

  test(
    'T46.12 writing and putting the old logbook back fail: no throw',
    () async {
      final source = folder('source');
      final other = await seeded(source);
      final bytes = await backupFor(source).create(other);
      await other.close();

      final dir = folder('live');
      final live = open(dir);
      await DriftDiverRepository(live).create(const Diver(name: 'Lena'));
      final previous = File(
        p.join(dir.path, LogbookBackup.previousDatabaseName),
      );

      final result = await backupFor(
        dir,
        w: (target, data) async {
          // The copy of the old logbook goes missing, then writing fails.
          previous.renameSync('${previous.path}.moved');
          throw const FileSystemException('disk full');
        },
      ).restore(bytes, closeDatabase: live.close);

      expect(result, isA<RestoreFailed>());
      // T66.2: the old logbook is not touched while writing.
      expect((result as RestoreFailed).oldLogbookKept, isTrue);
    },
  );

  test('T46.12 closing the database fails: RestoreFailed', () async {
    final source = folder('source');
    final other = await seeded(source);
    final bytes = await backupFor(source).create(other);
    await other.close();

    final result = await backupFor(folder('live'))
        .restore(bytes, closeDatabase: () async => throw StateError('busy'));
    expect(result, isA<RestoreFailed>());
  });

  group('T66 the old logbook survives a failed restore', () {
    /// A backup of Anna's logbook, and a folder with Lena's, closed.
    Future<(Uint8List, Directory)> prepare() async {
      final source = folder('source');
      final other = await seeded(source);
      final bytes = await backupFor(source).create(other);
      await other.close();
      final dir = folder('live');
      final live = open(dir);
      final lena = await DriftDiverRepository(live)
          .create(const Diver(name: 'Lena'));
      await DriftDiveRepository(live).save(
        Dive(
          diverId: lena.id!,
          source: DiveSource.manual,
          start: DateTime.utc(2026, 1, 1),
          durationS: 60,
          maxDepthM: 3,
        ),
      );
      await live.close();
      return (bytes, dir);
    }

    File liveIn(Directory dir) => File(p.join(dir.path, databaseFileName));
    File copyIn(Directory dir) =>
        File(p.join(dir.path, LogbookBackup.previousDatabaseName));

    /// Names of the divers in [file]; a copy is opened, not the file.
    Future<List<String>> divers(File file) async {
      final copy = file.copySync(p.join(root.path, 'look.sqlite'));
      final db = AppDatabase(NativeDatabase(copy));
      try {
        return [for (final d in await DriftDiverRepository(db).list()) d.name];
      } finally {
        await db.close();
        copy.deleteSync();
      }
    }

    test('T66.1 while writing, the logbook is still the old one', () async {
      final (bytes, dir) = await prepare();
      List<String>? during;

      final result = await backupFor(
        dir,
        w: (target, data) async {
          await target.writeAsBytes(data.sublist(0, data.length ~/ 3));
          during = await divers(liveIn(dir)).onError((_, _) => ['damaged']);
          await target.writeAsBytes(data);
        },
      ).restore(bytes, closeDatabase: () async {});

      expect(during, ['Lena'], reason: 'the app could be closed right now');
      expect(result, isA<Restored>());
      expect(await divers(liveIn(dir)), ['Anna']);
    });

    test(
      'T66.2 writing fails and the copy is gone: still the old one',
      () async {
        final (bytes, dir) = await prepare();

        final result = await backupFor(
          dir,
          w: (target, data) async {
            await target.writeAsBytes(data.sublist(0, data.length ~/ 3));
            copyIn(dir).deleteSync();
            throw const FileSystemException('disk full');
          },
        ).restore(bytes, closeDatabase: () async {});

        expect((result as RestoreFailed).oldLogbookKept, isTrue);
        expect(await divers(liveIn(dir)), ['Lena']);
      },
    );

    test(
      'T64.8 the old logbook was damaged and writing fails: says so',
      () async {
        final (bytes, dir) = await prepare();
        liveIn(dir).copySync(copyIn(dir).path);
        liveIn(dir).writeAsStringSync('broken');

        final result = await backupFor(
          dir,
          w: (_, _) async => throw const FileSystemException('disk full'),
        ).restore(bytes, closeDatabase: () async {});

        expect((result as RestoreFailed).oldLogbookKept, isFalse);
        expect(await divers(copyIn(dir)), ['Lena']);
      },
    );

    for (final (name, damage) in <(String, void Function(File))>[
      ('no database', (f) => f.writeAsStringSync('broken')),
      ('empty', (f) => f.writeAsBytesSync(const [])),
      (
        'cut off',
        (f) {
          final all = f.readAsBytesSync();
          f.writeAsBytesSync(all.sublist(0, all.length ~/ 3));
        },
      ),
    ]) {
      test(
        'T66.3 a damaged logbook ($name) does not replace the copy',
        () async {
          final (bytes, dir) = await prepare();
          liveIn(dir).copySync(copyIn(dir).path);
          damage(liveIn(dir));

          final result = await backupFor(dir)
              .restore(bytes, closeDatabase: () async {});

          expect(result, isA<Restored>());
          expect(await divers(copyIn(dir)), ['Lena']);
          expect(await divers(liveIn(dir)), ['Anna']);
        },
      );
    }

    test('T66.4 a sound logbook does replace the copy', () async {
      final (bytes, dir) = await prepare();
      copyIn(dir).writeAsStringSync('older copy');

      await backupFor(dir).restore(bytes, closeDatabase: () async {});

      expect(await divers(copyIn(dir)), ['Lena']);
    });

    for (final fails in [false, true]) {
      test(
        'T66.5 ${fails ? 'failed' : 'done'}: no file is left over',
        () async {
          final (bytes, dir) = await prepare();

          await backupFor(
            dir,
            w: fails
                ? (target, data) async {
                    await target.writeAsBytes(data.sublist(0, 100));
                    throw const FileSystemException('disk full');
                  }
                : null,
          ).restore(bytes, closeDatabase: () async {});

          expect(
            {for (final f in dir.listSync()) p.basename(f.path)},
            {databaseFileName, LogbookBackup.previousDatabaseName},
          );
          expect(await divers(liveIn(dir)), [fails ? 'Lena' : 'Anna']);
        },
      );
    }
  });

  group('T67 the old logbook always stays in a copy', () {
    Future<Uint8List> annasBackup() async {
      final source = folder('source');
      final other = await seeded(source);
      final bytes = await backupFor(source).create(other);
      await other.close();
      return bytes;
    }

    File liveIn(Directory dir) => File(p.join(dir.path, databaseFileName));
    File copyIn(Directory dir) =>
        File(p.join(dir.path, LogbookBackup.previousDatabaseName));
    File secondIn(Directory dir) =>
        File(p.join(dir.path, 'before-restore-second.sqlite'));

    /// A logbook of [name] with [dives] dives in [dir], closed.
    Future<void> write(Directory dir, String name, {int dives = 1}) async {
      final db = open(dir);
      final diver = await DriftDiverRepository(db).create(Diver(name: name));
      for (var i = 0; i < dives; i++) {
        await DriftDiveRepository(db).save(
          Dive(
            diverId: diver.id!,
            source: DiveSource.manual,
            start: DateTime.utc(2026, 1, 1 + i),
            durationS: 60,
            maxDepthM: 3,
          ),
        );
      }
      await db.close();
    }

    /// Names of the divers in [file], read from a copy.
    List<String> names(File file) {
      if (!file.existsSync()) return ['no file'];
      final copy = file.copySync(p.join(root.path, 'look.sqlite'));
      final db = sqlite3.open(copy.path);
      try {
        return [
          for (final row in db.select('SELECT name FROM divers'))
            row['name'] as String,
        ];
      } finally {
        db.close();
        copy.deleteSync();
      }
    }

    /// A page nobody uses: all dives can be read, `quick_check` complains.
    void damageSlightly(File file) {
      final old = file.readAsBytesSync();
      final header = ByteData.sublistView(old);
      final pageSize = header.getUint16(16);
      header.setUint32(28, header.getUint32(28) + 1);
      file.writeAsBytesSync([...old, ...Uint8List(pageSize)]);
      final db = sqlite3.open(file.path);
      try {
        expect(
          db.select('PRAGMA quick_check').first.values.single,
          contains('never used'),
        );
      } finally {
        db.close();
      }
    }

    for (final (name, oldCopyReadable) in [
      ('a good copy', true),
      ('an unreadable copy', false),
    ]) {
      test(
        'T67.1 slightly damaged logbook next to $name: kept as well',
        () async {
          final bytes = await annasBackup();
          final older = folder('older');
          await write(older, 'Older');
          final dir = folder('live');
          await write(dir, 'Lena');
          if (oldCopyReadable) {
            liveIn(older).copySync(copyIn(dir).path);
          } else {
            copyIn(dir).writeAsStringSync('broken');
          }
          damageSlightly(liveIn(dir));

          final result = await backupFor(dir)
              .restore(bytes, closeDatabase: () async {});

          expect(result, isA<Restored>());
          expect(names(liveIn(dir)), ['Anna']);
          expect(names(secondIn(dir)), ['Lena']);
          if (oldCopyReadable) expect(names(copyIn(dir)), ['Older']);
        },
      );
    }

    test(
      'T67.2 the second copy cannot be written: nothing is replaced',
      () async {
        final bytes = await annasBackup();
        final dir = folder('live');
        await write(dir, 'Lena');
        liveIn(dir).copySync(copyIn(dir).path);
        damageSlightly(liveIn(dir));
        // A folder in its place: copying fails like a full disk.
        Directory(secondIn(dir).path).createSync();

        final result = await backupFor(dir)
            .restore(bytes, closeDatabase: () async {});

        expect(result, isA<RestoreFailed>());
        expect(names(liveIn(dir)), ['Lena']);
        expect(names(copyIn(dir)), ['Lena']);
      },
    );

    for (final missing in [true, false]) {
      test('T67.3 logbook ${missing ? 'missing' : 'empty'}, restore fails, the '
          'app starts anew: the good copy survives the second try', () async {
        final bytes = await annasBackup();
        final dir = folder('live');
        await write(dir, 'Lena');
        liveIn(dir).renameSync(copyIn(dir).path);
        if (!missing) liveIn(dir).writeAsBytesSync(const []);
        await backupFor(
          dir,
          w: (_, _) async => throw const FileSystemException('disk full'),
        ).restore(bytes, closeDatabase: () async {});
        // Settings can only be reached with a diver.
        await write(dir, 'New', dives: 0);

        final result = await backupFor(dir)
            .restore(bytes, closeDatabase: () async {});

        expect(result, isA<Restored>());
        expect(names(liveIn(dir)), ['Anna']);
        expect(names(copyIn(dir)), ['Lena']);
      });
    }

    test('T67.4 no logbook at all and writing fails: nothing lost', () async {
      final bytes = await annasBackup();

      final result = await backupFor(
        folder('live'),
        w: (_, _) async => throw const FileSystemException('disk full'),
      ).restore(bytes, closeDatabase: () async {});

      expect((result as RestoreFailed).oldLogbookKept, isTrue);
    });

    test('T67.5 leftovers of the closed database are removed', () async {
      final bytes = await annasBackup();
      final dir = folder('live');
      await write(dir, 'Lena');

      final result = await backupFor(
        dir,
        w: (target, data) async {
          await target.writeAsBytes(data);
          for (final suffix in ['-wal', '-shm', '-journal']) {
            File('${liveIn(dir).path}$suffix').writeAsStringSync('left over');
          }
        },
      ).restore(bytes, closeDatabase: () async {});

      expect(result, isA<Restored>());
      expect(
        {for (final f in dir.listSync()) p.basename(f.path)},
        {databaseFileName, LogbookBackup.previousDatabaseName},
      );
    });

    for (final (name, copy) in <(String, String?)>[
      ('no copy', null),
      ('an unreadable copy', 'broken'),
      ('a good copy', 'good'),
    ]) {
      test('T67.6 unreadable logbook, writing fails, $name', () async {
        final bytes = await annasBackup();
        final dir = folder('live');
        await write(dir, 'Lena');
        if (copy == 'good') liveIn(dir).copySync(copyIn(dir).path);
        if (copy == 'broken') copyIn(dir).writeAsStringSync('broken');
        liveIn(dir).writeAsStringSync('broken');

        final result = await backupFor(
          dir,
          w: (_, _) async => throw const FileSystemException('disk full'),
        ).restore(bytes, closeDatabase: () async {});

        expect((result as RestoreFailed).oldLogbookKept, isFalse);
        expect(result.copyKept, copy == 'good');
      });
    }
  });

  group('T68 no copy with dives is lost', () {
    File liveIn(Directory dir) => File(p.join(dir.path, databaseFileName));
    File copyIn(Directory dir) =>
        File(p.join(dir.path, LogbookBackup.previousDatabaseName));
    File secondIn(Directory dir) =>
        File(p.join(dir.path, LogbookBackup.secondDatabaseName));

    /// A logbook of [name] with [dives] dives in [dir], closed.
    Future<void> write(Directory dir, String name, {int dives = 1}) async {
      final db = open(dir);
      final diver = await DriftDiverRepository(db).create(Diver(name: name));
      for (var i = 0; i < dives; i++) {
        await DriftDiveRepository(db).save(
          Dive(
            diverId: diver.id!,
            source: DiveSource.manual,
            start: DateTime.utc(2026, 1, 1 + i),
            durationS: 60,
            maxDepthM: 3,
          ),
        );
      }
      await db.close();
    }

    Future<Uint8List> backupOf(String name, {int dives = 1}) async {
      final dir = folder('backup-$name');
      await write(dir, name, dives: dives);
      final db = open(dir);
      final bytes = await backupFor(dir).create(db);
      await db.close();
      return bytes;
    }

    /// `name: dives` of the logbook in [file]; null when unreadable.
    String? content(File file) {
      final copy = file.copySync(p.join(root.path, 'look.sqlite'));
      try {
        final db = sqlite3.open(copy.path);
        try {
          final name = db.select('SELECT name FROM divers').first['name'];
          final n = db.select('SELECT COUNT(*) AS n FROM dives').first['n'];
          return '$name: $n';
        } finally {
          db.close();
        }
      } on Object {
        return null;
      } finally {
        copy.deleteSync();
      }
    }

    /// What all files in [dir] hold.
    List<String?> contents(Directory dir) => [
      for (final f in dir.listSync().whereType<File>()) content(f),
    ];

    /// A page nobody uses: all can be read, `quick_check` complains.
    void damageSlightly(File file) {
      final old = file.readAsBytesSync();
      final header = ByteData.sublistView(old);
      final pageSize = header.getUint16(16);
      header.setUint32(28, header.getUint32(28) + 1);
      file.writeAsBytesSync([...old, ...Uint8List(pageSize)]);
    }

    Future<void> full(File _, Uint8List _) async =>
        throw const FileSystemException('disk full');

    test('T68.1 first the wrong backup, then the right one', () async {
      final wrong = await backupOf('Wrong', dives: 0);
      final right = await backupOf('Right');
      final older = folder('older');
      await write(older, 'Older');
      final dir = folder('live');
      await write(dir, 'Lena', dives: 5);
      liveIn(older).copySync(copyIn(dir).path);
      damageSlightly(liveIn(dir));

      for (final bytes in [wrong, right]) {
        expect(
          await backupFor(dir).restore(bytes, closeDatabase: () async {}),
          isA<Restored>(),
        );
      }

      expect(content(liveIn(dir)), 'Right: 1');
      expect(contents(dir), containsAll(['Lena: 5', 'Older: 1']));
    });

    for (final fails in [true, false]) {
      test('T68.2 unreadable first copy, empty logbook, restore '
          '${fails ? 'fails' : 'works'}: the second copy stays', () async {
        final bytes = await backupOf('Right');
        final dir = folder('live');
        await write(dir, 'Lena', dives: 5);
        damageSlightly(liveIn(dir));
        liveIn(dir).renameSync(secondIn(dir).path);
        copyIn(dir).writeAsStringSync('broken');
        liveIn(dir).writeAsBytesSync(const []);

        await backupFor(
          dir,
          w: fails ? full : null,
        ).restore(bytes, closeDatabase: () async {});

        expect(contents(dir), contains('Lena: 5'));
      });
    }

    test('T68.3 the same damaged logbook again: no third copy', () async {
      final bytes = await backupOf('Right');
      final dir = folder('live');
      await write(dir, 'Lena', dives: 5);
      liveIn(dir).copySync(copyIn(dir).path);
      damageSlightly(liveIn(dir));

      for (var i = 0; i < 3; i++) {
        await backupFor(
          dir,
          w: full,
        ).restore(bytes, closeDatabase: () async {});
      }

      expect(
        {for (final f in dir.listSync()) p.basename(f.path)},
        {
          databaseFileName,
          LogbookBackup.previousDatabaseName,
          LogbookBackup.secondDatabaseName,
        },
      );
      expect(content(secondIn(dir)), 'Lena: 5');
    });

    test('T68.13 three different damaged logbooks: all are kept', () async {
      final bytes = await backupOf('Right');
      final dir = folder('live');
      await write(dir, 'Older');
      liveIn(dir).renameSync(copyIn(dir).path);

      for (final (i, name) in ['Lena', 'Mia', 'Tom'].indexed) {
        if (liveIn(dir).existsSync()) liveIn(dir).deleteSync();
        await write(dir, name, dives: i + 2);
        damageSlightly(liveIn(dir));
        await backupFor(dir).restore(bytes, closeDatabase: () async {});
      }

      expect(
        contents(dir),
        containsAll(['Older: 1', 'Lena: 2', 'Mia: 3', 'Tom: 4', 'Right: 1']),
      );
    });

    for (final olderCopy in [false, true]) {
      test('T68.4 slightly damaged but readable, writing fails, '
          '${olderCopy ? 'an older' : 'no'} copy: still there', () async {
        final bytes = await backupOf('Right');
        final dir = folder('live');
        await write(dir, 'Lena', dives: 5);
        if (olderCopy) liveIn(dir).copySync(copyIn(dir).path);
        damageSlightly(liveIn(dir));

        final result = await backupFor(
          dir,
          w: full,
        ).restore(bytes, closeDatabase: () async {});

        expect(content(liveIn(dir)), 'Lena: 5');
        expect((result as RestoreFailed).oldLogbookKept, isTrue);
      });
    }

    test('T68.5 unreadable logbook, copying fails already: says so', () async {
      final bytes = await backupOf('Right');
      final dir = folder('live');
      await write(dir, 'Lena');
      liveIn(dir).copySync(copyIn(dir).path);
      liveIn(dir).writeAsStringSync('broken');
      // A folder in its place: copying fails like a full disk.
      Directory(secondIn(dir).path).createSync();

      final result = await backupFor(dir)
          .restore(bytes, closeDatabase: () async {});

      expect((result as RestoreFailed).oldLogbookKept, isFalse);
      expect(result.copyKept, isTrue);
      // T68.12
      expect(dir.listSync().where((f) => f.path.endsWith('.part')), isEmpty);
    });

    test('T68.6 only the second copy can be read: counts as a copy', () async {
      final bytes = await backupOf('Right');
      final dir = folder('live');
      await write(dir, 'Lena');
      liveIn(dir).renameSync(secondIn(dir).path);
      copyIn(dir).writeAsStringSync('broken');
      liveIn(dir).writeAsStringSync('broken');

      final result = await backupFor(
        dir,
        w: full,
      ).restore(bytes, closeDatabase: () async {});

      expect((result as RestoreFailed).oldLogbookKept, isFalse);
      expect(result.copyKept, isTrue);
      expect(contents(dir), contains('Lena: 1'));
    });

    test('T68.7 a logbook with only a deleted dive is not empty', () async {
      final bytes = await backupOf('Right');
      final older = folder('older');
      await write(older, 'Older');
      final dir = folder('live');
      await write(dir, 'Lena');
      final db = open(dir);
      await db.customStatement('UPDATE dives SET deleted_at = 1');
      await db.close();
      liveIn(older).copySync(copyIn(dir).path);

      await backupFor(dir).restore(bytes, closeDatabase: () async {});

      expect(content(copyIn(dir)), 'Lena: 1');
    });
  });

  test('T11.7 larger than the limit: tooLarge before reading', () {
    final backup = backupFor(folder('a'), maxBytes: 1000);
    final check = backup.inspect(Uint8List(1001));
    expect((check as BackupRejected).problem, BackupProblem.tooLarge);
  });

  group('T11.8 reminder', () {
    final now = DateTime.utc(2026, 12, 20, 12);

    test('more than 30 days after the last backup', () {
      expect(
        backupReminderDue(
          now: now,
          lastBackup: now.subtract(const Duration(days: 31)),
        ),
        isTrue,
      );
      expect(
        backupReminderDue(
          now: now,
          lastBackup: now.subtract(const Duration(days: 29)),
        ),
        isFalse,
      );
    });

    test('never backed up: counts from the first start', () {
      expect(
        backupReminderDue(
          now: now,
          baseline: now.subtract(const Duration(days: 34)),
        ),
        isTrue,
      );
      expect(
        backupReminderDue(
          now: now,
          baseline: now.subtract(const Duration(days: 3)),
        ),
        isFalse,
      );
    });

    test('snoozed for 7 days, and never without dives', () {
      final old = now.subtract(const Duration(days: 60));
      expect(
        backupReminderDue(
          now: now,
          lastBackup: old,
          snoozedUntil: now.add(const Duration(days: 1)),
        ),
        isFalse,
      );
      expect(
        backupReminderDue(
          now: now,
          lastBackup: old,
          snoozedUntil: now.subtract(const Duration(seconds: 1)),
        ),
        isTrue,
      );
      expect(
        backupReminderDue(now: now, lastBackup: old, hasDives: false),
        isFalse,
      );
    });
  });
}
