// T60.1: an error before the restore proper (review T56/T57): the app opens
// the logbook again afterwards, so the old connection must be closed.
import 'dart:typed_data';

import 'package:divedown/app/providers.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
}
