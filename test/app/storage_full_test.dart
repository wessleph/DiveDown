// T46.11: full storage is recognised as the app's database reports it
// (ui-spec §4). The app opens it with createInBackground, so SQLite errors
// arrive wrapped (review T46, Wichtig 1).
import 'dart:io';

import 'package:divedown/app/storage_full.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

class _Db extends GeneratedDatabase {
  _Db(super.e);

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  int get schemaVersion => 1;
}

void main() {
  test('T46.11 SQLITE_FULL from a background database', () async {
    final dir = Directory.systemTemp.createTempSync('divedown_full_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final db = _Db(
      NativeDatabase.createInBackground(File('${dir.path}/full.sqlite')),
    );
    addTearDown(db.close);
    await db.customStatement('CREATE TABLE t (b BLOB)');
    // A tiny database file stands in for a full disk.
    await db.customStatement('PRAGMA max_page_count = 4');

    Object? error;
    try {
      await db.customStatement('INSERT INTO t VALUES (?)', [
        Uint8List(64 * 1024),
      ]);
    } on Object catch (e) {
      error = e;
    }

    expect(error, isNotNull);
    expect(isStorageFull(error!), isTrue, reason: '${error.runtimeType}');
    expect(isStorageFull(const FileSystemException('x')), isFalse);
    expect(
      isStorageFull(
        const FileSystemException('x', 'p', OSError('No space left', 28)),
      ),
      isTrue,
    );
  });
}
