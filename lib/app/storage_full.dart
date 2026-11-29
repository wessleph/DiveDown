import 'dart:io';

import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart';

/// Whether [error] means the device storage is full (ui-spec §4, T46.9):
/// SQLite `SQLITE_FULL` or `ENOSPC` from the file system. The database runs
/// in a background isolate, so SQLite errors arrive wrapped (T46.11).
bool isStorageFull(Object error) => switch (error) {
  SqliteException(:final resultCode) => resultCode == _sqliteFull,
  FileSystemException(:final osError?) => osError.errorCode == _enospc,
  DriftRemoteException(:final remoteCause) => isStorageFull(remoteCause),
  DriftWrappedException(:final cause?) => isStorageFull(cause),
  _ => false,
};

const _sqliteFull = 13;

/// `ENOSPC` on Android (Linux) and iOS (Darwin).
const _enospc = 28;
