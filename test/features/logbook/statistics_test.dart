// T39.4-T39.7: the statistics page (ui-spec §5.15).
import 'package:divedown/app/providers.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const _statsPath = '/statistics';

/// #1 2025 Walensee 8 m, #2-#4 2026 at Elphinstone, #4 the deepest (31 m)
/// and coldest (19 °C), #3 the longest (62 min).
Future<String> _open(
  WidgetTester tester, {
  bool dives = true,
  List<DiveTank>? tanks,
  String location = LogbookScreen.path,
  Set<String> countries = const {'EG', 'CH'},
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  String? deepestId;
  if (dives) {
    Dive d(
      int n,
      DateTime start,
      String site,
      double depth,
      int min,
      double t,
    ) => exampleDive(
      anna,
      number: n,
      siteName: site,
      start: start,
      source: DiveSource.manual,
      tanks: tanks,
    ).copyWith(maxDepthM: depth, durationS: min * 60, minTemperatureC: t);
    await seedDive(
      db,
      d(1, DateTime.utc(2025, 7, 1, 10), 'Walensee', 8, 40, 21),
    );
    await seedDive(
      db,
      d(2, DateTime.utc(2026, 3, 1, 10), 'Elphinstone', 24, 50, 24),
    );
    await seedDive(
      db,
      d(3, DateTime.utc(2026, 3, 2, 10), 'Elphinstone', 20, 62, 23),
    );
    deepestId = (await seedDive(
      db,
      d(4, DateTime.utc(2026, 3, 3, 10), 'Elphinstone', 31, 45, 19),
    )).id;
  }
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(400, 2000),
    location: location,
    overrides: [
      visitedCountriesProvider.overrideWith((ref) async => countries),
    ],
  );
  return deepestId ?? '';
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('T39.5 the tab opens the page; figures; record opens the dive', (
    tester,
  ) async {
    final deepest = await _open(tester);

    await _tap(tester, find.text('Statistik'));
    expect(currentLocation(tester), _statsPath);
    expect(find.text('Statistik'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);

    expect(find.text('4'), findsOneWidget);
    expect(find.text('Tauchgänge'), findsOneWidget);
    expect(find.text('3 h 17 min'), findsOneWidget); // 40 + 50 + 62 + 45
    expect(find.text('unter Wasser'), findsOneWidget);
    expect(find.text('REKORDE'), findsOneWidget);
    expect(find.text('Tiefster Tauchgang'), findsOneWidget);
    expect(find.text('31,0 m'), findsOneWidget);
    expect(find.text('#4 · Elphinstone'), findsNWidgets(2)); // deepest, coldest
    expect(find.text('Längster Tauchgang'), findsOneWidget);
    expect(find.text('62 min'), findsOneWidget);
    expect(find.text('#3 · Elphinstone'), findsOneWidget);
    expect(find.text('Kältestes Wasser'), findsOneWidget);
    expect(find.text('19 °C'), findsOneWidget);
    expect(find.text('Länder'), findsOneWidget);
    expect(find.text('2'), findsWidgets);

    await _tap(tester, find.text('Tiefster Tauchgang'));
    expect(currentLocation(tester), DiveDetailScreen.pathFor(deepest));
  });

  testWidgets('T39.5 a figure is read with its name', (tester) async {
    await _open(tester, location: _statsPath);
    expect(find.bySemanticsLabel('4\nTauchgänge'), findsOneWidget);
    expect(find.bySemanticsLabel('2\nLänder'), findsOneWidget);
  });

  testWidgets('T39.6 per year, spoken with the number', (tester) async {
    await _open(tester, location: _statsPath);

    expect(find.text('PRO JAHR'), findsOneWidget);
    expect(find.bySemanticsLabel('2025: 1 Tauchgang'), findsOneWidget);
    expect(find.bySemanticsLabel('2026: 3 Tauchgänge'), findsOneWidget);
  });

  testWidgets('T39.7 sites and air: without pressure the hint', (tester) async {
    await _open(
      tester,
      location: _statsPath,
      tanks: const [DiveTank(index: 0, volumeL: 12)],
    );

    expect(find.text('TAUCHPLÄTZE'), findsOneWidget);
    expect(find.text('Elphinstone'), findsOneWidget);
    expect(find.text('3×'), findsOneWidget);
    expect(find.text('Walensee'), findsOneWidget);
    expect(find.text('LUFTVERBRAUCH'), findsOneWidget);
    expect(
      find.text(
        'Für den Verlauf braucht es mindestens zwei Tauchgänge mit '
        'Flaschendruck und Flaschengröße.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('T39.7 air trend: average and latest', (tester) async {
    await _open(tester, location: _statsPath);

    // exampleDive: 12 l, 200 → 50 bar; the times and depths differ.
    expect(
      find.textContaining(RegExp(r'^Ø \d+,\d l/min · zuletzt \d+,\d l/min$')),
      findsOneWidget,
    );
  });

  testWidgets('T51.3 no dive at a catalogue site: no „Länder 0“', (
    tester,
  ) async {
    await _open(tester, location: _statsPath, countries: const {});

    expect(find.text('Tiefster Tauchgang'), findsOneWidget);
    expect(find.text('Länder'), findsNothing);
  });

  testWidgets('T39.4 no dives: the empty text', (tester) async {
    await _open(tester, dives: false, location: _statsPath);

    expect(
      find.text('Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.'),
      findsOneWidget,
    );
  });

  testWidgets('T39.9 read error: message, „Erneut versuchen“ loads again', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);
    var fail = true;
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 2000),
      location: _statsPath,
      overrides: [
        statisticsDivesProvider.overrideWith((ref) async {
          if (fail) throw StateError('disk I/O error');
          return const <Dive>[];
        }),
      ],
    );

    expect(
      find.text('Die Statistik konnte nicht geladen werden.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    // T49.5 (review W12, ui-spec §4): the second way out.
    expect(find.text('Logs an Entwickler senden'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Erneut versuchen'));
    await tester.pumpAndSettle();
    expect(
      find.text('Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.'),
      findsOneWidget,
    );
  });
}
