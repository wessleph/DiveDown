// T61.1-T61.4: what a screen reader says in the import preview and when
// comparing (review W15.5, ui-spec §5.9, §7).
import 'package:divedown/app/providers.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_file_import.dart';
import '../../support/test_app.dart';

/// The preview of the dives of Nov 14 and 15; with [similar] the logbook
/// already has one like the first (18,0 m, 45 min, entered by hand).
Future<void> _open(WidgetTester tester, {bool similar = false}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  if (similar) {
    await seedDive(
      db,
      exampleDive(
        anna.id!,
        number: 1,
        source: DiveSource.manual,
        samples: const [],
        start: DateTime.utc(2026, 11, 14, 9),
      ).copyWith(maxDepthM: 18, durationS: 2700),
    );
  }
  final source = FakeFileDiveSource()
    ..result = FileDives([fitDive(14), fitDive(15)]);
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(400, 2400),
    location: ImportScreen.path,
    overrides: [
      importFilePickerProvider.overrideWithValue(FakeFilePicker()),
      sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
      fileDiveSourceProvider.overrideWithValue(source),
    ],
  );
  await tester.tap(find.text('FIT-Datei'));
  await tester.pumpAndSettle();
}

Future<void> _compare(WidgetTester tester) async {
  await _open(tester, similar: true);
  await tester.tap(find.text('Vergleichen'));
  await tester.pumpAndSettle();
  expect(find.text('Tauchgänge vergleichen'), findsOneWidget);
}

void main() {
  testWidgets('T61.1 a tick box says which dive it selects', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    for (final (i, day) in [(0, '14.11.2026'), (1, '15.11.2026')]) {
      final label = tester
          .getSemantics(find.byType(Checkbox).at(i))
          .getSemanticsData()
          .label;
      expect(label, contains(day));
      expect(label, contains('09:00'));
      expect(label, contains('18,4 m'));
      expect(label, contains('47 min'));
    }
    semantics.dispose();
  });

  testWidgets('T61.2 the tick box still says on or off and can be used', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    final box = find.byType(Checkbox).first;

    expect(
      tester.getSemantics(box),
      isSemantics(isChecked: true, hasCheckedState: true, hasTapAction: true),
    );
    await tester.tap(box);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(box),
      isSemantics(isChecked: false, hasCheckedState: true),
    );
    semantics.dispose();
  });

  testWidgets('T61.3 the chart of the comparison is described', (tester) async {
    final semantics = tester.ensureSemantics();
    await _compare(tester);

    expect(
      find.bySemanticsLabel(
        'Profile im Vergleich. Neu: max. 18,4 m, Dauer 47 min. '
        'Im Logbuch: max. 18,0 m, Dauer 45 min.',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('T61.4 a row of the comparison is read as one and says when '
      'the values differ', (tester) async {
    final semantics = tester.ensureSemantics();
    await _compare(tester);

    expect(
      find.bySemanticsLabel(
        'Max. Tiefe: Neu 18,4 m, Im Logbuch 18,0 m, abweichend',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Datum: Neu 14.11.2026, Im Logbuch 14.11.2026'),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('T67.8 date, depth and duration of a dive are read once', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);

    for (final text in ['14\\.11\\.2026', '15\\.11\\.2026']) {
      expect(find.bySemanticsLabel(RegExp(text)), findsOneWidget);
    }
    expect(find.bySemanticsLabel(RegExp('18,4 m')), findsNWidgets(2));
    expect(find.bySemanticsLabel(RegExp('47 min')), findsNWidgets(2));
    semantics.dispose();
  });

  testWidgets('T67.10 a missing value in the comparison is said', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _compare(tester);

    expect(
      find.bySemanticsLabel(
        RegExp(r': Neu ohne Angabe, Im Logbuch 10,0 m, abweichend$'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('T68.8 „Vergleichen“ is 8 dp away from both rows', (
    tester,
  ) async {
    await _open(tester, similar: true);

    Rect row(int i) => tester.getRect(
      find
          .ancestor(
            of: find.byType(Checkbox).at(i),
            matching: find.byType(InkWell),
          )
          .first,
    );
    final button = tester.getRect(
      find.widgetWithText(TextButton, 'Vergleichen'),
    );
    expect(button.top - row(0).bottom, greaterThanOrEqualTo(8));
    expect(row(1).top - button.bottom, greaterThanOrEqualTo(8));
  });

  testWidgets('T68.9 „Vergleichen“ is read on its own, not with the row', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, similar: true);

    expect(find.bySemanticsLabel('Vergleichen'), findsOneWidget);
    expect(
      // With everything merged into the row.
      tester.getSemantics(find.byType(Checkbox).first).getSemanticsData().label,
      isNot(contains('Vergleichen')),
    );
    semantics.dispose();
  });

  testWidgets('T68.10 a tap on the text of a row selects the dive', (
    tester,
  ) async {
    await _open(tester);
    bool? on() => tester.widget<Checkbox>(find.byType(Checkbox).first).value;
    expect(on(), isTrue);

    await tester.tap(find.textContaining('14.11.2026'));
    await tester.pumpAndSettle();
    expect(on(), isFalse);
    await tester.tap(find.textContaining('14.11.2026'));
    await tester.pumpAndSettle();
    expect(on(), isTrue);
  });
}
