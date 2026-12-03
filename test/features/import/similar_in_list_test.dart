// T73.6-T73.11: alike dives within one import (ui-spec §5.9).
import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_file_import.dart';
import '../../support/test_app.dart';

const _hint = 'Ähnlicher Tauchgang in dieser Liste';

/// Dive of 14 Nov at 9:[minute]:[second], [depth] m; the id is the time.
ImportedDive _dive(
  int minute, {
  int second = 0,
  double depth = 18,
  int hour = 9,
  String? id,
}) => ImportedDive(
  source: DiveSource.fit,
  sourceId: id ?? '$hour:$minute:$second:$depth',
  start: DateTime.utc(2026, 11, 14, hour, minute, second),
  durationS: 2820,
  maxDepthM: depth,
  samples: [
    const DiveSample(timeS: 0, depthM: 0),
    DiveSample(timeS: 1410, depthM: depth),
    const DiveSample(timeS: 2820, depthM: 0),
  ],
);

Future<(AppDatabase, String)> _open(
  WidgetTester tester,
  List<ImportedDive> dives, {
  List<ImportedDive> stored = const [],
  Size size = const Size(400, 2000),
  double textScale = 1,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  for (final d in stored) {
    await seedDive(db, d.toDive(diverId: anna));
  }
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: ImportScreen.path,
    overrides: [
      importFilePickerProvider.overrideWithValue(FakeFilePicker()),
      sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
      fileDiveSourceProvider.overrideWithValue(
        FakeFileDiveSource()..result = FileDives(dives),
      ),
    ],
  );
  await tester.ensureVisible(find.text('FIT-Datei'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('FIT-Datei'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
  return (db, anna);
}

/// Whether each dive is ticked, in the order of the list.
List<bool> _ticked(WidgetTester tester) => [
  for (final c in tester.widgetList<Checkbox>(find.byType(Checkbox))) c.value!,
];

Future<void> _tap(WidgetTester tester, int i) async {
  await tester.tap(find.byType(Checkbox).at(i));
  await tester.pump();
}

/// „number time“ of every row that shows a number.
List<String> _shown(WidgetTester tester) => [
  for (final t in tester.widgetList<Text>(find.textContaining('14.11.2026')))
    if (RegExp(r'#(\d+).*?(\d\d:\d\d)').firstMatch(t.data!) case final m?)
      '${m[1]} ${m[2]}',
];

Future<List<String>> _saved(AppDatabase db, String anna) async => [
  for (final d in (await DriftDiveRepository(db).listForDiver(anna)).reversed)
    '${d.number} ${d.start.hour.toString().padLeft(2, '0')}:'
        '${d.start.minute.toString().padLeft(2, '0')}',
];

void main() {
  testWidgets('T73.6 the second alike dive is marked and not ticked', (
    tester,
  ) async {
    await _open(tester, [_dive(0), _dive(1, depth: 18.2), _dive(30)]);

    expect(find.text(_hint), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_outlined), findsOneWidget);
    expect(_ticked(tester), [true, false, true]);
    expect(find.text('Vergleichen'), findsNothing);
    expect(find.text('2 Tauchgänge importieren'), findsOneWidget);
  });

  testWidgets('T73.6 limits: 2 minutes and 0.5 m, both included', (
    tester,
  ) async {
    await _open(tester, [_dive(0), _dive(2, depth: 18.5)]);
    expect(_ticked(tester), [true, false]);
  });

  testWidgets('T73.6 also when the later one is earlier in time', (
    tester,
  ) async {
    await _open(tester, [_dive(2), _dive(0)]);
    expect(_ticked(tester), [true, false]);
  });

  testWidgets('T73.7 both ticked: both saved with the shown numbers', (
    tester,
  ) async {
    final (db, anna) = await _open(tester, [
      _dive(0),
      _dive(1, depth: 18.2),
      _dive(30),
    ]);
    await _tap(tester, 1);
    final shown = _shown(tester);
    expect(shown, ['1 09:00', '2 09:01', '3 09:30']);
    await tester.tap(find.text('3 Tauchgänge importieren'));
    await tester.pumpAndSettle();

    expect(await _saved(db, anna), shown);
    expect(find.text('3 Tauchgänge importiert'), findsOneWidget);
  });

  testWidgets('T73.7 both ticked, the later one first in the list', (
    tester,
  ) async {
    final (db, anna) = await _open(tester, [_dive(30), _dive(1), _dive(0)]);
    expect(_ticked(tester), [true, true, false]);
    await _tap(tester, 2);
    final shown = _shown(tester)..sort();
    expect(shown, ['1 09:00', '2 09:01', '3 09:30']);
    await tester.tap(find.text('3 Tauchgänge importieren'));
    await tester.pumpAndSettle();

    expect(await _saved(db, anna), shown);
  });

  testWidgets('T73.10 replaced and alike, the later one first', (tester) async {
    final (db, anna) = await _open(
      tester,
      [_dive(1), _dive(0, id: 'r')],
      stored: [_dive(0, hour: 15, id: 'r')],
    );
    expect(_ticked(tester), [true, false]);
    await _tap(tester, 1);
    final shown = _shown(tester)..sort();
    await tester.tap(find.text('2 Tauchgänge importieren'));
    await tester.pumpAndSettle();
    expect(shown, ['1 09:00', '2 09:01']);
    expect(await _saved(db, anna), shown);
  });

  testWidgets('T73.8 only the second: only that one saved', (tester) async {
    final (db, anna) = await _open(tester, [_dive(0), _dive(1, depth: 18.2)]);
    await _tap(tester, 0);
    await _tap(tester, 1);
    expect(_shown(tester), ['1 09:01']);
    await tester.tap(find.text('1 Tauchgang importieren'));
    await tester.pumpAndSettle();

    expect(await _saved(db, anna), ['1 09:01']);
  });

  testWidgets('T73.8 left as offered: the first is saved, as shown', (
    tester,
  ) async {
    final (db, anna) = await _open(tester, [
      _dive(0),
      _dive(1, depth: 18.2),
      _dive(30),
    ]);
    final shown = _shown(tester);
    expect(shown, ['1 09:00', '2 09:30']);
    await tester.tap(find.text('2 Tauchgänge importieren'));
    await tester.pumpAndSettle();
    expect(await _saved(db, anna), shown);
  });

  for (final (name, other) in [
    ('same start, another depth', _dive(0, depth: 18.6)),
    ('same depth, more than 2 minutes', _dive(2, second: 1)),
  ]) {
    testWidgets('T73.9 $name: no hint, both ticked', (tester) async {
      await _open(tester, [_dive(0), other]);
      expect(find.text(_hint), findsNothing);
      expect(_ticked(tester), [true, true]);
    });
  }

  testWidgets('T73.10 alike in the logbook: the usual hint goes first', (
    tester,
  ) async {
    await _open(
      tester,
      [_dive(1), _dive(2), _dive(3)],
      stored: [_dive(0, id: 'stored')],
    );

    // 9:01 and 9:02 are alike to the stored 9:00, 9:03 only to the list.
    expect(
      find.textContaining('Ähnlicher Tauchgang vorhanden ('),
      findsNWidgets(2),
    );
    expect(find.text('Vergleichen'), findsNWidgets(2));
    expect(find.text(_hint), findsOneWidget);
    expect(_ticked(tester), [false, false, false]);
  });

  testWidgets('T73.10 alike to a dive that replaces a stored one', (
    tester,
  ) async {
    final (db, anna) = await _open(
      tester,
      [_dive(0, id: 'r'), _dive(1)],
      stored: [_dive(0, hour: 15, id: 'r')],
    );
    expect(
      find.text('Gleiche Kennung, aber abweichende Daten'),
      findsOneWidget,
    );
    expect(find.text(_hint), findsOneWidget);
    await _tap(tester, 0);
    await _tap(tester, 1);
    final shown = _shown(tester);
    await tester.tap(find.text('2 Tauchgänge importieren'));
    await tester.pumpAndSettle();
    expect(await _saved(db, anna), shown);
  });

  testWidgets('T73.10 the same dive twice stays „Bereits …“', (tester) async {
    await _open(tester, [_dive(0), _dive(0)]);
    expect(find.text(_hint), findsNothing);
    expect(find.text('Bereits im Logbuch'), findsOneWidget);
  });

  testWidgets('T73.11 hint at 320 dp and 200 %', (tester) async {
    final loader = FontLoader('Manrope');
    for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
    }
    await loader.load();
    await _open(
      tester,
      [_dive(0), _dive(1)],
      size: const Size(320, 3000),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final hint = tester.renderObject<RenderParagraph>(find.text(_hint));
    expect(hint.didExceedMaxLines, isFalse);
    expect(tester.getRect(find.text(_hint)).right, lessThanOrEqualTo(320));
  });
}
