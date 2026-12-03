// T72.10, T72.13-T72.17: automatic dive numbers on the pages (ui-spec §5.2).
import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_file_import.dart';
import '../support/number_failure.dart';
import '../support/test_app.dart';

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

Dive _dive(String diverId, String site, int day, {double depth = 18.4}) =>
    exampleDive(
      diverId,
      number: null,
      siteName: site,
      source: DiveSource.manual,
      start: DateTime.utc(2026, 11, day, 9),
    ).copyWith(maxDepthM: depth);

Future<AppDatabase> _db() async {
  final db = newTestDatabase();
  addTearDown(db.close);
  return db;
}

Future<List<(String?, int?)>> _logbook(AppDatabase db, String diverId) async =>
    [
      for (final d in (await DriftDiveRepository(
        db,
      ).listForDiver(diverId)).reversed)
        (d.siteName, d.number),
    ];

Future<void> _openPreview(
  WidgetTester tester,
  AppDatabase db,
  List<ImportedDive> dives,
) async {
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(400, 2000),
    location: ImportScreen.path,
    overrides: [
      importFilePickerProvider.overrideWithValue(FakeFilePicker()),
      sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
      fileDiveSourceProvider.overrideWithValue(
        FakeFileDiveSource()..result = FileDives(dives),
      ),
    ],
  );
  await tester.tap(find.text('FIT-Datei'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle(); // the numbers are read from the logbook
}

/// The number the preview shows for the dive of Nov [day], null for none.
String? _shown(WidgetTester tester, int day) {
  final title = tester.widget<Text>(find.textContaining('$day.11.2026'));
  final match = RegExp(r'#\d+').firstMatch(title.data!);
  return match?.group(0);
}

Future<void> _toggle(WidgetTester tester, int day) async {
  await tester.tap(find.textContaining('$day.11.2026'));
  await tester.pump();
}

Future<void> _deleteOpenDive(WidgetTester tester) async {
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
}

void main() {
  testWidgets('T72.13 the preview shows the numbers of afterwards', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    await seedDive(db, _dive(anna, 'X', 12));
    await seedDive(db, _dive(anna, 'Y', 18));
    await _openPreview(tester, db, [fitDive(20), fitDive(10), fitDive(15)]);

    // 10th, X, 15th, Y, 20th
    expect(_shown(tester, 10), '#1');
    expect(_shown(tester, 15), '#3');
    expect(_shown(tester, 20), '#5');

    await _toggle(tester, 10);
    expect(_shown(tester, 10), isNull);
    expect(_shown(tester, 15), '#2');
    expect(_shown(tester, 20), '#4');

    await _toggle(tester, 10);
    await _toggle(tester, 15);
    expect(_shown(tester, 10), '#1');
    expect(_shown(tester, 20), '#4');
    await tester.tap(find.text('2 Tauchgänge importieren'));
    await tester.pumpAndSettle();

    final list = await DriftDiveRepository(db).listForDiver(anna);
    expect(
      [for (final d in list.reversed) (d.start.day, d.number)],
      [(10, 1), (12, 2), (18, 3), (20, 4)],
    );
  });

  testWidgets('T72.13 preview with a start number and a same start time', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db, firstDiveNumber: 101)).id!;
    await seedDive(db, _dive(anna, 'X', 15, depth: 40)); // same time, not alike
    await _openPreview(tester, db, [fitDive(15), fitDive(10)]);

    expect(_shown(tester, 10), '#101');
    expect(_shown(tester, 15), '#103');
    await tester.tap(find.text('2 Tauchgänge importieren'));
    await tester.pumpAndSettle();

    expect(await _logbook(db, anna), hasLength(3));
    final fit = await DriftDiveRepository(db)
        .findBySource(anna, DiveSource.fit, '777:15');
    expect(fit!.number, 103);
  });

  testWidgets('T72.14 replacing a dive: right numbers, nothing twice', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    // Same id as the import, but stored with another day.
    final stored = await seedDive(
      db,
      fitDive(15)
          .toDive(diverId: anna)
          .copyWith(siteName: 'Mine', start: DateTime.utc(2026, 11, 5, 9)),
    );
    await seedDive(db, _dive(anna, 'X', 8));
    await seedDive(db, _dive(anna, 'Y', 18));
    await _openPreview(tester, db, [fitDive(15)]);

    if (_shown(tester, 15) == null) await _toggle(tester, 15);
    expect(_shown(tester, 15), '#2');
    await tester.tap(find.text('1 Tauchgang importieren'));
    await tester.pumpAndSettle();

    expect(await _logbook(db, anna), [('X', 1), ('Mine', 2), ('Y', 3)]);
    expect((await DriftDiveRepository(db).findById(stored.id!))!.number, 2);
  });

  testWidgets('T72.15 no field „Nr.“ in a new dive', (tester) async {
    final db = await _db();
    await seedActiveDiver(db);
    await pumpTestApp(tester, db: db, location: ManualDiveScreen.newPath);

    expect(_field('Dauer'), findsOneWidget);
    expect(_field('Nr.'), findsNothing);
  });

  testWidgets('T72.15 no field „Nr.“ when editing, no duplicate hint', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    final a = await seedDive(db, _dive(anna, 'A', 1));
    await seedDive(db, _dive(anna, 'B', 2));
    await pumpTestApp(
      tester,
      db: db,
      location: ManualDiveScreen.editPathFor(a.id!),
    );

    expect(_field('Nr.'), findsNothing);
    await tester.enterText(_field('Max. Tiefe'), '20');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.textContaining('gibt es schon'), findsNothing);
    expect(find.text('#1'), findsOneWidget);
    expect(await _logbook(db, anna), [('A', 1), ('B', 2)]);
  });

  testWidgets('T72.16 settings: start number stays, renumbering is gone', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    await seedDive(db, _dive(anna, 'B', 2));
    await seedDive(db, _dive(anna, 'A', 1));
    await db.customStatement(
      "UPDATE dives SET dive_number = 9 WHERE site_name = 'A'",
    );
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 1700),
      location: SettingsScreen.path,
    );

    expect(find.text('Nummerierung beginnt bei'), findsOneWidget);
    expect(find.text('Nummern nach Datum neu vergeben'), findsNothing);
  });

  testWidgets('T72.17 logbook, detail and statistics show the new numbers', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    final a = await seedDive(db, _dive(anna, 'A', 1));
    final b = await seedDive(db, _dive(anna, 'B', 2, depth: 31));
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 2000),
      location: DiveDetailScreen.pathFor(b.id!),
    );
    expect(find.text('#2'), findsOneWidget);
    // Someone still looks at the detail of B while A is deleted.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final detail = container.listen(diveDetailProvider(b.id!), (_, _) {});
    addTearDown(detail.close);
    router(tester).go(DiveDetailScreen.pathFor(a.id!));
    await tester.pumpAndSettle();

    await _deleteOpenDive(tester);

    expect(currentLocation(tester), LogbookScreen.path);
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsNothing);
    router(tester).go(DiveDetailScreen.pathFor(b.id!));
    await tester.pumpAndSettle();
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsNothing);
    router(tester).go('/logbook/statistics');
    await tester.pumpAndSettle();
    expect(find.text('#1 · B'), findsWidgets);
    expect(find.text('#2 · B'), findsNothing);
  });

  testWidgets('T72.17 undo: all pages show the old numbers again', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    final a = await seedDive(db, _dive(anna, 'A', 1));
    final b = await seedDive(db, _dive(anna, 'B', 2));
    await pumpTestApp(
      tester,
      db: db,
      location: DiveDetailScreen.pathFor(a.id!),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    final detail = container.listen(diveDetailProvider(b.id!), (_, _) {});
    addTearDown(detail.close);
    await _deleteOpenDive(tester);
    expect(find.text('#2'), findsNothing);
    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();

    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
    router(tester).go(DiveDetailScreen.pathFor(b.id!));
    await tester.pumpAndSettle();
    expect(find.text('#2'), findsOneWidget);
  });

  testWidgets('T72.10 form: counting fails, message, inputs stay', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    // Later than the new dive, so it would have to move.
    await seedDive(
      db,
      exampleDive(anna, siteName: 'A', start: DateTime.utc(2100)),
    );
    await failNumbering(db);
    await pumpTestApp(tester, db: db, location: ManualDiveScreen.newPath);
    await tester.enterText(_field('Dauer'), '45');
    await tester.enterText(_field('Max. Tiefe'), '18');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Speichern fehlgeschlagen. Deine Eingaben sind noch da. '
        'Versuch es erneut.',
      ),
      findsOneWidget,
    );
    expect(await _logbook(db, anna), hasLength(1));
  });

  testWidgets('T72.10 delete: counting fails, message, the dive stays', (
    tester,
  ) async {
    final db = await _db();
    final anna = (await seedActiveDiver(db)).id!;
    final a = await seedDive(db, _dive(anna, 'A', 1));
    await seedDive(db, _dive(anna, 'B', 2));
    await failNumbering(db);
    await pumpTestApp(
      tester,
      db: db,
      location: DiveDetailScreen.pathFor(a.id!),
    );
    await _deleteOpenDive(tester);

    expect(
      find.text(
        'Löschen fehlgeschlagen. Der Tauchgang ist noch da. '
        'Versuch es erneut.',
      ),
      findsOneWidget,
    );
    expect(find.text('Rückgängig'), findsNothing);
    expect(await _logbook(db, anna), [('A', 1), ('B', 2)]);
  });
}
