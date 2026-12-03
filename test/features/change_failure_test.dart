// T73.1-T73.5, T73.11: undo, start number and name say when they fail.
import 'dart:io';

import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';

import '../support/test_app.dart';

const _undoFailed = 'Der Tauchgang ist noch gelöscht. Versuch es erneut.';
const _changeFailed = 'Änderung nicht gespeichert. Versuch es erneut.';
const _full =
    'Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.';
final _diskFull = SqliteException(
  extendedResultCode: 13,
  message: 'database or disk is full',
);
const _broken = FileSystemException('io');

/// Restoring fails while [error] is set.
class _Dives extends DriftDiveRepository {
  _Dives(super.db, this.error);
  Object? error;

  @override
  Future<void> restore(String id) async {
    if (error case final e?) throw e;
    return super.restore(id);
  }
}

class _Divers extends DriftDiverRepository {
  _Divers(super.db, this.error);
  final Object error;

  @override
  Future<void> update(Diver diver) async => throw error;
}

Dive _dive(String diverId, String site, int day) => exampleDive(
  diverId,
  number: null,
  siteName: site,
  source: DiveSource.manual,
  start: DateTime.utc(2026, 11, day, 9),
);

Future<(AppDatabase, String, _Dives, MemoryDiagnosticLog)> _deleted(
  WidgetTester tester,
  Object error, {
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  final a = await seedDive(db, _dive(anna, 'A', 1));
  await seedDive(db, _dive(anna, 'B', 2));
  final dives = _Dives(db, error);
  final log = MemoryDiagnosticLog();
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: DiveDetailScreen.pathFor(a.id!),
    overrides: [diveRepositoryProvider.overrideWithValue(dives)],
    diagnosticLog: log,
  );
  await tester.tap(find.byTooltip('Menü anzeigen'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Löschen'));
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Löschen'),
    ),
  );
  await tester.pumpAndSettle();
  return (db, anna, dives, log);
}

Future<void> _undo(WidgetTester tester) async {
  await tester.tap(find.text('Rückgängig'));
  await tester.pumpAndSettle();
}

Future<List<(String?, int?)>> _logbook(AppDatabase db, String diverId) async =>
    [
      for (final d in (await DriftDiveRepository(
        db,
      ).listForDiver(diverId)).reversed)
        (d.siteName, d.number),
    ];

Future<(AppDatabase, String)> _settings(
  WidgetTester tester,
  Object error, {
  Size size = const Size(400, 1700),
  double textScale = 1,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  await seedDive(db, _dive(anna, 'A', 1));
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: SettingsScreen.path,
    overrides: [diverRepositoryProvider.overrideWithValue(_Divers(db, error))],
  );
  return (db, anna);
}

Future<void> _change(WidgetTester tester, String row, String text) async {
  await tester.ensureVisible(find.text(row));
  await tester.pumpAndSettle();
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), text);
  await tester.pump();
  await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
  await tester.pumpAndSettle();
}

Future<void> _startNumber(WidgetTester tester) async {
  await _change(tester, 'Nummerierung beginnt bei', '101');
  await tester.tap(find.text('Verschieben'));
  await tester.pumpAndSettle();
}

Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

void main() {
  testWidgets('T73.1 undo fails: said, the dive stays deleted', (tester) async {
    final (db, anna, _, log) = await _deleted(tester, _broken);
    await _undo(tester);

    expect(find.text(_undoFailed), findsOneWidget);
    expect(find.text('Rückgängig'), findsOneWidget);
    expect(await _logbook(db, anna), [('B', 1)]);
    expect(
      log.stored.where((l) => l.contains('undo failed: FileSystemException')),
      hasLength(1),
    );
    // There is time to read it and try again: 10 seconds.
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    expect(find.text(_undoFailed), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text(_undoFailed), findsNothing);
  });

  testWidgets('T73.2 trying again brings the dive back', (tester) async {
    final (db, anna, dives, _) = await _deleted(tester, _broken);
    await _undo(tester);
    await _undo(tester); // fails again, can still be repeated
    expect(find.text(_undoFailed), findsOneWidget);
    dives.error = null;
    await _undo(tester);

    expect(find.text(_undoFailed), findsNothing);
    expect(await _logbook(db, anna), [('A', 1), ('B', 2)]);
    expect(find.text('#2'), findsOneWidget);
  });

  testWidgets('T73.3 start number fails: dialog, nothing changed', (
    tester,
  ) async {
    final (db, anna) = await _settings(tester, _broken);
    await _startNumber(tester);

    expect(find.text(_changeFailed), findsOneWidget);
    expect(find.text('Logs an Entwickler senden'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(currentLocation(tester), SettingsScreen.path);
    expect(find.text('101'), findsNothing);
    expect(await _logbook(db, anna), [('A', 1)]);
  });

  testWidgets('T73.4 name fails: dialog, the old name stays', (tester) async {
    await _settings(tester, _broken);
    await _change(tester, 'Anna', 'Lena');

    expect(find.text(_changeFailed), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('Lena'), findsNothing);
  });

  testWidgets('T73.5 storage full: undo', (tester) async {
    final (db, anna, dives, _) = await _deleted(tester, _diskFull);
    await _undo(tester);
    expect(find.text(_full), findsOneWidget);
    expect(find.text(_undoFailed), findsNothing);
    dives.error = null;
    await _undo(tester);
    expect(await _logbook(db, anna), [('A', 1), ('B', 2)]);
  });

  testWidgets('T73.5 storage full: start number', (tester) async {
    await _settings(tester, _diskFull);
    await _startNumber(tester);
    expect(find.text(_full), findsOneWidget);
    expect(find.text('Logs an Entwickler senden'), findsNothing);
  });

  testWidgets('T73.5 storage full: name', (tester) async {
    await _settings(tester, _diskFull);
    await _change(tester, 'Anna', 'Lena');
    expect(find.text(_full), findsOneWidget);
  });

  testWidgets('T73.11 undo message at 320 dp and 200 %', (tester) async {
    await _loadManrope();
    await _deleted(tester, _broken, size: const Size(320, 640), textScale: 2);
    await _undo(tester);
    expect(tester.takeException(), isNull);
    for (final text in [_undoFailed, 'Rückgängig']) {
      final box = tester.getRect(find.text(text));
      expect(box.left, greaterThanOrEqualTo(0), reason: text);
      expect(box.right, lessThanOrEqualTo(320), reason: text);
      expect(box.bottom, lessThanOrEqualTo(640), reason: text);
      expect(
        tester.renderObject<RenderParagraph>(find.text(text)).didExceedMaxLines,
        isFalse,
        reason: text,
      );
    }
  });

  testWidgets('T73.11 dialog at 320 dp and 200 %', (tester) async {
    await _loadManrope();
    await _settings(tester, _broken, size: const Size(320, 640), textScale: 2);
    await _change(tester, 'Anna', 'Lena');
    expect(tester.takeException(), isNull);
    expect(find.text(_changeFailed), findsOneWidget);
    expect(find.text('OK').hitTestable(), findsOneWidget);
  });
}
