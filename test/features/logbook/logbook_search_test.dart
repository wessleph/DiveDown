import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('searches and filters dives in the logbook', (tester) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    final diver = await seedActiveDiver(db);
    final repo = DriftDiveRepository(db);

    await repo.save(
      Dive(
        diverId: diver.id!,
        source: DiveSource.manual,
        start: DateTime.utc(2026, 7, 10, 10, 0),
        durationS: 2700,
        maxDepthM: 22,
        siteName: 'Elphinstone',
        notes: 'Manta am Nordplateau',
        rating: 5,
        kinds: const {DiveKind.reef},
        partners: const [Partner(name: 'Marco')],
      ),
    );
    await repo.save(
      Dive(
        diverId: diver.id!,
        source: DiveSource.manual,
        start: DateTime.utc(2025, 4, 15, 21, 0),
        durationS: 1800,
        maxDepthM: 12,
        siteName: 'Walensee',
        rating: 3,
        kinds: const {DiveKind.night},
      ),
    );

    await pumpTestApp(tester, db: db);
    expect(find.text('Elphinstone'), findsOneWidget);
    expect(find.text('Walensee'), findsOneWidget);

    // Open search and filter by partner name.
    await tester.tap(find.byTooltip('Tauchgänge suchen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Marco');
    await tester.pumpAndSettle();

    expect(find.text('Elphinstone'), findsOneWidget);
    expect(find.text('Walensee'), findsNothing);
    expect(find.text('1 von 2'), findsOneWidget);

    // Query with no match shows reset button.
    await tester.enterText(find.byType(TextField), 'Unbekannt');
    await tester.pumpAndSettle();
    expect(find.text('Keine Tauchgänge passen zur Suche.'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Filter zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Elphinstone'), findsOneWidget);
    expect(find.text('Walensee'), findsOneWidget);

    // Filter by year chip.
    await tester.tap(find.widgetWithText(FilterChip, '2025'));
    await tester.pumpAndSettle();
    expect(find.text('Walensee'), findsOneWidget);
    expect(find.text('Elphinstone'), findsNothing);
  });
}
