import 'dart:io';

import 'package:sqlite3/common.dart';

/// Whether [error] means the device storage is full (ui-spec §4, T46.9):
/// SQLite `SQLITE_FULL` or `ENOSPC` from the file system.
bool isStorageFull(Object error) => switch (error) {
  SqliteException(:final resultCode) => resultCode == _sqliteFull,
  FileSystemException(:final osError?) => osError.errorCode == _enospc,
  _ => false,
};

const _sqliteFull = 13;

/// `ENOSPC` on Android (Linux) and iOS (Darwin).
const _enospc = 28;
