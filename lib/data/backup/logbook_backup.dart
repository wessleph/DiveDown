import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../../app/startup.dart' show databaseFileName;
import '../local/database.dart';

/// File extension of a backup: a ZIP with `manifest.json` and
/// `divedown.sqlite` (security.md O1 a), ui-spec §5.12).
const backupFileExtension = 'divedown';

/// Larger files are rejected before they are read (T11.7).
const maxBackupBytes = 200 * 1024 * 1024;

/// Larger unpacked contents are rejected before they are unpacked, so a
/// small archive cannot fill the memory (security.md O1, K6, T47.5).
const maxUnpackedBackupBytes = 512 * 1024 * 1024;

/// Format of `manifest.json`; a newer format is not read.
const backupFormat = 1;

/// What `manifest.json` says about a backup.
class BackupManifest {
  const BackupManifest({
    required this.format,
    required this.appVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.sha256,
    required this.diveCount,
  });

  final int format;
  final String appVersion;

  /// `AppDatabase.schemaVersion` of the copied database.
  final int schemaVersion;

  /// UTC.
  final DateTime createdAt;

  /// Hex SHA-256 of `divedown.sqlite` in the archive.
  final String sha256;

  /// Dives that are not deleted, for the summary (ui-spec §5.12).
  final int diveCount;
}

/// Why a file cannot be restored (ui-spec §5.12 texts).
enum BackupProblem {
  /// Larger than [maxBackupBytes].
  tooLarge,

  /// Not a ZIP, unexpected entries (e.g. `../evil`), no or broken manifest.
  invalid,

  /// Checksum or database header does not match.
  corrupt,

  /// Written by a newer schema than this app knows.
  newerVersion,
}

sealed class BackupCheck {
  const BackupCheck();
}

class BackupReadable extends BackupCheck {
  const BackupReadable(this.manifest);

  final BackupManifest manifest;
}

class BackupRejected extends BackupCheck {
  const BackupRejected(this.problem);

  final BackupProblem problem;
}

sealed class RestoreResult {
  const RestoreResult();
}

class Restored extends RestoreResult {
  const Restored(this.manifest);

  final BackupManifest manifest;
}

class RestoreRejected extends RestoreResult {
  const RestoreRejected(this.problem);

  final BackupProblem problem;
}

/// Replacing the database failed; the previous logbook was put back.
class RestoreFailed extends RestoreResult {
  const RestoreFailed(
    this.error, {
    this.oldLogbookKept = true,
    this.copyKept = true,
  });

  final Object error;

  /// False when the old logbook cannot be read afterwards (T64.8, T66).
  final bool oldLogbookKept;

  /// Whether there is a copy with dives that can be read; only checked when
  /// [oldLogbookKept] is false (T67.6, T68.6).
  final bool copyKept;
}

/// Writes the restored database file; replaceable to simulate a failure
/// in the middle of writing (T11.6).
typedef DatabaseWriter = Future<void> Function(File target, Uint8List bytes);

/// Creates, checks and restores `.divedown` backups of the database in
/// [folder] (`<support>/db/`, T16.1). Archive entries are only read into
/// memory by their exact names, never extracted to a path (security A2).
class LogbookBackup {
  LogbookBackup({
    required this.folder,
    required this.appVersion,
    this.maxBytes = maxBackupBytes,
    this.maxUnpackedBytes = maxUnpackedBackupBytes,
    DatabaseWriter? writeDatabase,
  }) : writeDatabase = writeDatabase ?? _write;

  /// Folder of the live database file [databaseFileName].
  final Directory folder;
  final String appVersion;
  final int maxBytes;
  final int maxUnpackedBytes;
  final DatabaseWriter writeDatabase;

  static Future<void> _write(File target, Uint8List bytes) =>
      target.writeAsBytes(bytes, flush: true);

  static const _manifestName = 'manifest.json';
  static const _databaseName = 'divedown.sqlite';
  static const _snapshotName = 'backup-snapshot.sqlite';
  static const _maxManifestBytes = 64 * 1024;
  static const _requiredTables = [
    'divers',
    'dives',
    'dive_samples',
    'dive_tanks',
    'app_meta',
  ];
  static int _nextProbeId = 0;

  /// Copy of the database before the last restore, next to the live one.
  static const previousDatabaseName = 'before-restore.sqlite';

  /// Where a logbook goes that must not replace that copy: damaged, or
  /// without any dive (T67.1, T67.3). Further ones are numbered from 3 on
  /// ([_copyFile], T68.1).
  static const secondDatabaseName = 'before-restore-second.sqlite';
  static final _sqliteHeader = ascii.encode('SQLite format 3\u0000');

  /// The archive of the open database [db] (consistent copy).
  Future<Uint8List> create(AppDatabase db) async {
    final snapshot = File(p.join(folder.path, _snapshotName));
    if (snapshot.existsSync()) snapshot.deleteSync();
    try {
      // VACUUM INTO writes a consistent copy, also with a WAL in use.
      final quoted = snapshot.path.replaceAll("'", "''");
      await db.customStatement("VACUUM INTO '$quoted'");
      final data = await snapshot.readAsBytes();
      final count = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM dives WHERE deleted_at IS NULL',
          )
          .getSingle();
      final manifest = {
        'format': backupFormat,
        'appVersion': appVersion,
        'schemaVersion': db.schemaVersion,
        'createdAt': clock.now().toUtc().toIso8601String(),
        'sha256': sha256.convert(data).toString(),
        'diveCount': count.read<int>('n'),
      };
      final archive = Archive()
        ..addFile(
          ArchiveFile.bytes(_manifestName, utf8.encode(jsonEncode(manifest))),
        )
        ..addFile(ArchiveFile.bytes(_databaseName, data));
      return Uint8List.fromList(ZipEncoder().encode(archive));
    } finally {
      if (snapshot.existsSync()) snapshot.deleteSync();
    }
  }

  /// Checks [bytes] without touching the live database.
  BackupCheck inspect(Uint8List bytes) => switch (_read(bytes)) {
    final BackupRejected r => r,
    (final BackupManifest m, _) => BackupReadable(m),
    _ => const BackupRejected(BackupProblem.invalid),
  };

  /// [BackupRejected] or (manifest, database bytes).
  Object _read(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      return const BackupRejected(BackupProblem.tooLarge);
    }
    const invalid = BackupRejected(BackupProblem.invalid);
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } on Object {
      return invalid;
    }
    // Exactly the two known names: nothing else, no paths or symlinks (security A2).
    final names = [for (final f in archive.files) f.name];
    if (names.length != 2 ||
        !names.contains(_manifestName) ||
        !names.contains(_databaseName) ||
        archive.files.any((f) => !f.isFile || f.isSymbolicLink)) {
      return invalid;
    }
    // Sizes from the archive directory as fast pre-check before unpacking.
    final unpacked = archive.files.fold<int>(0, (sum, f) => sum + f.size);
    if (unpacked > maxUnpackedBytes) {
      return const BackupRejected(BackupProblem.tooLarge);
    }
    final BackupManifest manifest;
    try {
      final manifestBytes = _unpackBounded(
        archive.findFile(_manifestName)!,
        _maxManifestBytes,
      );
      final json =
          jsonDecode(utf8.decode(manifestBytes)) as Map<String, Object?>;
      manifest = BackupManifest(
        format: json['format']! as int,
        appVersion: json['appVersion']! as String,
        schemaVersion: json['schemaVersion']! as int,
        createdAt: DateTime.parse(json['createdAt']! as String).toUtc(),
        sha256: json['sha256']! as String,
        diveCount: json['diveCount']! as int,
      );
    } on _UnpackedTooLargeException {
      return const BackupRejected(BackupProblem.tooLarge);
    } on Object {
      return invalid;
    }
    if (manifest.format != backupFormat ||
        manifest.schemaVersion < 1 ||
        manifest.diveCount < 0) {
      return invalid;
    }
    final Uint8List data;
    try {
      data = _unpackBounded(archive.findFile(_databaseName)!, maxUnpackedBytes);
    } on _UnpackedTooLargeException {
      return const BackupRejected(BackupProblem.tooLarge);
    } on Object {
      return const BackupRejected(BackupProblem.corrupt);
    }
    const corrupt = BackupRejected(BackupProblem.corrupt);
    if (sha256.convert(data).toString() != manifest.sha256 ||
        data.length < 100 ||
        !_startsWith(data, _sqliteHeader)) {
      return corrupt;
    }
    if (manifest.schemaVersion > AppDatabase.latestSchemaVersion) {
      return const BackupRejected(BackupProblem.newerVersion);
    }
    // SQLite header bytes 60-63: user_version (T47.5).
    if (ByteData.sublistView(data).getUint32(60) != manifest.schemaVersion) {
      return corrupt;
    }
    if (!_intact(data)) return corrupt;
    return (manifest, data);
  }

  /// Decompresses [file] with a hard streaming byte limit so a spoofed ZIP
  /// header cannot exhaust memory.
  static Uint8List _unpackBounded(ArchiveFile file, int limit) {
    final output = _BoundedOutputStream(limit);
    file.writeContent(output, freeMemory: true);
    return output.getBytes();
  }

  /// `PRAGMA quick_check` and required DiveDown tables on a unique temporary
  /// copy inside [folder], before the live database is touched (T47.5).
  bool _intact(Uint8List data) {
    final probe = File(
      p.join(folder.path, 'restore-check-$pid-${_nextProbeId++}.sqlite'),
    );
    try {
      folder.createSync(recursive: true);
      probe.writeAsBytesSync(data, flush: true);
      final db = sqlite3.open(probe.path, mode: OpenMode.readOnly);
      try {
        final rows = db.select('PRAGMA quick_check');
        if (rows.length != 1 || rows.single.values.single != 'ok') {
          return false;
        }
        final tables = {
          for (final r in db.select(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ))
            r['name'] as String,
        };
        return _requiredTables.every(tables.contains);
      } finally {
        db.close();
      }
    } on Object {
      return false;
    } finally {
      try {
        if (probe.existsSync()) probe.deleteSync();
      } on FileSystemException {
        // Removed on the next check.
      }
    }
  }

  static bool _startsWith(List<int> data, List<int> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (data[i] != prefix[i]) return false;
    }
    return true;
  }

  /// Replaces the live database with the backup in [bytes]. Calls
  /// [closeDatabase] before touching the file and keeps a copy of the
  /// previous database next to it. The new one is written to a file of its
  /// own and only then takes the place of the old one, so the old logbook
  /// stays whole whatever happens meanwhile (T66).
  Future<RestoreResult> restore(
    Uint8List bytes, {
    required Future<void> Function() closeDatabase,
  }) async {
    final read = _read(bytes);
    if (read is BackupRejected) return RestoreRejected(read.problem);
    final (manifest, data) = read as (BackupManifest, Uint8List);

    final live = File(p.join(folder.path, databaseFileName));
    final previous = File(p.join(folder.path, previousDatabaseName));
    final next = File('${live.path}.new');
    // Without a copy of the old logbook nothing is replaced (K4, T46.7).
    try {
      await closeDatabase();
      if (live.existsSync() && live.lengthSync() > 0) {
        // Always copied (T67.1), but a damaged or empty logbook must not
        // replace a copy that holds something (T66.3, T67.3, T68.1).
        final renews = _sound(live) && _hasDives(live);
        await _copy(live, renews ? previous : _freeCopyFor(live));
      }
    } on Object catch (error) {
      return _failed(error, live);
    }
    final stashedSidecars = <(File, File)>[];
    try {
      await writeDatabase(next, data);
      // Move leftovers aside before rename; delete them only after rename
      // succeeds, or roll them back if rename fails.
      for (final suffix in ['-wal', '-shm', '-journal']) {
        final side = File('${live.path}$suffix');
        if (side.existsSync()) {
          final stash = File('${live.path}$suffix.old');
          if (stash.existsSync()) stash.deleteSync();
          await side.rename(stash.path);
          stashedSidecars.add((side, stash));
        }
      }
      await next.rename(live.path);
      for (final (_, stash) in stashedSidecars) {
        try {
          if (stash.existsSync()) stash.deleteSync();
        } on Object {
          // Non-fatal cleanup.
        }
      }
      return Restored(manifest);
    } on Object catch (error) {
      for (final (orig, stash) in stashedSidecars) {
        try {
          if (stash.existsSync() && !orig.existsSync()) {
            stash.renameSync(orig.path);
          }
        } on Object {
          // Never thrown on.
        }
      }
      try {
        if (next.existsSync()) next.deleteSync();
      } on Object {
        // Never thrown on (T46.12); the next restore writes it anew.
      }
      return _failed(error, live);
    }
  }

  /// What to tell after [error]: what can still be read.
  RestoreFailed _failed(Object error, File live) {
    final kept = !live.existsSync() || _readable(live);
    return RestoreFailed(
      error,
      oldLogbookKept: kept,
      copyKept: kept || _copies.any((c) => _readable(c) && _hasDives(c)),
    );
  }

  File _copyFile(int n) => File(
    p.join(folder.path, switch (n) {
      1 => previousDatabaseName,
      2 => secondDatabaseName,
      _ => 'before-restore-$n.sqlite',
    }),
  );

  /// The copies there are. A gap among the first two is possible.
  Iterable<File> get _copies sync* {
    for (var n = 1; n <= 2 || _copyFile(n).existsSync(); n++) {
      if (_copyFile(n).existsSync()) yield _copyFile(n);
    }
  }

  /// The first copy of which nothing is lost when [live] replaces it.
  File _freeCopyFor(File live) {
    for (var n = 1; ; n++) {
      final copy = _copyFile(n);
      if (!copy.existsSync() ||
          copy.lengthSync() == 0 ||
          (_sound(copy) && !_hasDives(copy)) ||
          _same(copy, live)) {
        return copy;
      }
    }
  }

  static bool _same(File a, File b) {
    final len = a.lengthSync();
    if (len != b.lengthSync()) return false;
    final ra = a.openSync();
    final rb = b.openSync();
    try {
      const chunkSize = 64 * 1024;
      final bufA = Uint8List(chunkSize);
      final bufB = Uint8List(chunkSize);
      var remaining = len;
      while (remaining > 0) {
        final n = remaining < chunkSize ? remaining : chunkSize;
        final readA = ra.readIntoSync(bufA, 0, n);
        final readB = rb.readIntoSync(bufB, 0, n);
        if (readA != readB || readA == 0) return false;
        for (var i = 0; i < readA; i++) {
          if (bufA[i] != bufB[i]) return false;
        }
        remaining -= readA;
      }
      return true;
    } finally {
      ra.closeSync();
      rb.closeSync();
    }
  }

  /// Copies to a part file first: a copy that fails half-way neither
  /// damages the last one nor stays behind.
  static Future<void> _copy(File from, File to) async {
    final part = File('${to.path}.part');
    try {
      await from.copy(part.path);
      await part.rename(to.path);
    } on Object {
      try {
        if (part.existsSync()) part.deleteSync();
      } on Object {
        // Overwritten by the next copy.
      }
      rethrow;
    }
  }

  /// Whether [file] is a logbook that can be read; never throws. An empty
  /// file is a valid database for SQLite, but no logbook.
  static bool _sound(File file) {
    try {
      if (!file.existsSync()) return false;
      final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        return db.select('PRAGMA quick_check').single.values.single == 'ok' &&
            db
                .select("SELECT 1 FROM sqlite_master WHERE name = 'divers'")
                .isNotEmpty;
      } finally {
        db.close();
      }
    } on Object {
      return false;
    }
  }

  /// Whether divers and dives in [file] can be read, even if something else
  /// in it is damaged (T68.4); never throws.
  static bool _readable(File file) {
    try {
      if (!file.existsSync()) return false;
      final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        db
          ..select('SELECT * FROM divers')
          ..select('SELECT * FROM dives');
        return true;
      } finally {
        db.close();
      }
    } on Object {
      return false;
    }
  }

  /// Whether the logbook in [file] holds a dive, deleted ones included;
  /// never throws. Divers do not count: without one the settings, and so a
  /// restore, cannot be reached (T67.3).
  static bool _hasDives(File file) {
    try {
      if (!file.existsSync()) return false;
      final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      try {
        return db.select('SELECT 1 FROM dives LIMIT 1').isNotEmpty;
      } finally {
        db.close();
      }
    } on Object {
      return false;
    }
  }
}

class _UnpackedTooLargeException implements Exception {
  const _UnpackedTooLargeException();
}

class _BoundedOutputStream extends OutputMemoryStream {
  _BoundedOutputStream(this.maxBytes);

  final int maxBytes;

  void _check(int additional) {
    if (length + additional > maxBytes) {
      throw const _UnpackedTooLargeException();
    }
  }

  @override
  void reserve(int total) {
    if (total > maxBytes) throw const _UnpackedTooLargeException();
    super.reserve(total);
  }

  @override
  void writeByte(int value) {
    _check(1);
    super.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    _check(length ?? bytes.length);
    super.writeBytes(bytes, length: length);
  }

  @override
  void writeBackReference(int distance, int count) {
    _check(count);
    super.writeBackReference(distance, count);
  }

  @override
  void writeStream(InputStream stream) {
    while (!stream.isEOS) {
      final chunk = stream.readBytes(32768);
      if (chunk.length == 0) break;
      writeBytes(chunk.toUint8List());
    }
  }
}

/// Whether the logbook shows the backup reminder (ui-spec §5.2, T11.8):
/// more than 30 days since the last backup, or since [baseline] (first
/// start of the app) when there never was one; not while snoozed.
bool backupReminderDue({
  required DateTime now,
  DateTime? lastBackup,
  DateTime? baseline,
  DateTime? snoozedUntil,
  bool hasDives = true,
}) {
  if (!hasDives) return false;
  if (snoozedUntil != null && now.isBefore(snoozedUntil)) return false;
  final since = lastBackup ?? baseline;
  if (since == null) return false;
  return now.difference(since) > const Duration(days: 30);
}

/// A backup ready to share: file name and content (ui-spec §5.12).
class BackupFile {
  const BackupFile(this.name, this.bytes);

  /// `DiveDown-Sicherung-2026-11-22.divedown`
  final String name;
  final Uint8List bytes;
}

/// What the settings and the logbook reminder do with backups; the app
/// wires it to [LogbookBackup] and the open database.
abstract interface class BackupActions {
  /// [fileNamePrefix] from the app language, e.g. `DiveDown-Backup`
  /// (ADR 0009).
  Future<BackupFile> create({String fileNamePrefix = 'DiveDown-Sicherung'});
  FutureOr<BackupCheck> inspect(Uint8List bytes);

  /// Replaces the logbook; the app reopens the database afterwards.
  Future<RestoreResult> restore(Uint8List bytes);
}
