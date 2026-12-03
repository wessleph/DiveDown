import 'package:divedown/data/local/database.dart';

/// From now on every change of a dive number fails (T72.9, T72.10).
Future<void> failNumbering(AppDatabase db) => db.customStatement(
  'CREATE TRIGGER fail_numbering BEFORE UPDATE ON dives '
  'WHEN NEW.dive_number <> OLD.dive_number '
  "BEGIN SELECT RAISE(ABORT, 'disk I/O error'); END",
);

Future<void> stopFailingNumbering(AppDatabase db) =>
    db.customStatement('DROP TRIGGER fail_numbering');
