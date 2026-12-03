import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../data/local/catalogue_loader.dart';
import '../data/local/database.dart';
import '../data/local/drift_dive_repository.dart';
import '../data/platform/backup_exclusion.dart';

/// Folder below Application Support that holds the database and its
/// `-wal`/`-journal` files, so one backup exclusion covers all of them.
const databaseFolderName = 'db';
const databaseFileName = 'divedown.sqlite';

const catalogueAsset = 'assets/data/dive_sites.json.gz';
const catalogueVersionAsset = 'assets/data/dive_sites.version';

/// Opens (or creates) `<supportDirectory>/db/divedown.sqlite` and excludes
/// the folder from backups on every start (T16.1, T11.9).
Future<AppDatabase> openAppDatabase({
  required Directory supportDirectory,
  required BackupExclusion backupExclusion,
}) async {
  final folder = Directory(p.join(supportDirectory.path, databaseFolderName));
  await folder.create(recursive: true);
  try {
    await backupExclusion.excludeDirectory(folder.path);
  } on Exception {
    // Offline-first wins: the logbook opens even if the flag cannot be set.
    // It is set again on the next start (T16.2).
  }
  final file = File(p.join(folder.path, databaseFileName));
  await copyBeforeMigration(file);
  final db = AppDatabase(NativeDatabase.createInBackground(file));
  try {
    // Also after an update or a restore (T72).
    for (final diver in await DriftDiverRepository(db).list()) {
      await renumberDives(db, diver.id!);
    }
  } on Exception {
    // The logbook opens with the old numbers; the next start tries again.
  }
  return db;
}

/// Copy of the database from before the last schema migration, next to it
/// and so excluded from backups like it (security.md G4, T8.4, T47.4).
const beforeMigrationFileName = 'before-migration.sqlite';

/// Copies [database] to [beforeMigrationFileName] when its schema is older
/// than this app's, before Drift migrates it. Reads `user_version` from the
/// SQLite header (bytes 60-63); the app does not use WAL, so the header is
/// current once the database is closed.
Future<void> copyBeforeMigration(File database) async {
  if (!database.existsSync()) return;
  final RandomAccessFile raf;
  try {
    raf = await database.open();
  } on FileSystemException {
    return;
  }
  final int version;
  try {
    final header = await raf.read(64);
    if (header.length < 64) return;
    version = ByteData.sublistView(header).getUint32(60);
  } finally {
    await raf.close();
  }
  if (version <= 0 || version >= AppDatabase.latestSchemaVersion) return;
  // First a part file, then renamed: a copy that fails half-way (storage
  // full) never replaces the last good one, and the app still opens; the
  // migration itself runs in a transaction (review T47).
  final target = p.join(database.parent.path, beforeMigrationFileName);
  final part = File('$target.part');
  try {
    await database.copy(part.path);
    await part.rename(target);
  } on FileSystemException {
    try {
      if (part.existsSync()) await part.delete();
    } on FileSystemException {
      // Overwritten by the next copy.
    }
  }
}

/// Loads the bundled site catalogue when its version changed (T16.3, T8.7).
Future<void> loadBundledCatalogue(AppDatabase db, AssetBundle bundle) async {
  final version = (await bundle.loadString(catalogueVersionAsset)).trim();
  await CatalogueLoader(db).ensureLoaded(
    version: version,
    readGzip: () async {
      final data = await bundle.load(catalogueAsset);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    },
  );
}
