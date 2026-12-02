// T60.1, T64.6, T64.7: after a failed restore the app opens the logbook
// again, so the old connection must be closed; a rejected file leaves it
// open (review T56/T57 and T58-T60).
import 'dart:io';

import 'package:divedown/app/providers.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/app/startup.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;

import '../support/test_app.dart';

/// Closing fails the first time, as if a query were still running.
class _StubbornDatabase extends AppDatabase {
  _StubbornDatabase(super.e);

  var tries = 0;

  @override
  Future<void> close() {
    if (++tries == 1) throw StateError('busy');
    return super.close();
  }
}

/// Counts how often it is closed.
class _CountingDatabase extends AppDatabase {
  _CountingDatabase(super.e);

  var closed = 0;

  @override
  Future<void> close() {
    closed++;
    return super.close();
  }
}

/// The app's folder is [dir].
void _usePlatform(Directory dir) {
  PackageInfo.setMockInitialValues(
    appName: 'DiveDown',
    packageName: 'x',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
  );
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (_) async => dir.path);
  addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Directory folder() {
    final dir = Directory.systemTemp.createTempSync('divedown_actions');
    addTearDown(() => dir.deleteSync(recursive: true));
    return dir;
  }

  test('T60.1 the folder cannot be read: failed, database closed', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    // No platform here, so the folder of the logbook cannot be found.
    final result = await AppBackupActions(db).restore(Uint8List(10));

    expect(result, isA<RestoreFailed>());
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(anything),
      reason: 'closed, so the restart opens the only connection',
    );
  });

  test('T64.6 closing fails once: tried again before the restart', () async {
    final dir = folder();
    Directory(p.join(dir.path, databaseFolderName)).createSync();
    _usePlatform(dir);
    final other = AppDatabase(
      NativeDatabase(File(p.join(dir.path, 'other.sqlite'))),
    );
    final bytes = await LogbookBackup(
      folder: dir,
      appVersion: '1.0.0',
    ).create(other);
    await other.close();
    final db = _StubbornDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    final result = await AppBackupActions(db).restore(bytes);

    expect(result, isA<RestoreFailed>());
    expect(db.tries, 2);
  });

  test('T64.7 a rejected file leaves the logbook open', () async {
    _usePlatform(folder());
    final db = _CountingDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(db.close);

    final result = await AppBackupActions(db).restore(Uint8List(10));

    expect(result, isA<RestoreRejected>());
    // T67.9: an in-memory database also answers once closed.
    expect(db.closed, 0);
    expect(await db.customSelect('SELECT 1').get(), hasLength(1));
  });
}
