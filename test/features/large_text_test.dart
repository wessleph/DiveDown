// T58.1-T58.4: 200 % text on 320 dp breaks no layout (review W15.3,
// ui-spec §4, §7).
import 'package:clock/clock.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

Future<void> _open(
  WidgetTester tester,
  AppDatabase db,
  String location, {
  double textScale = 2,
}) async {
  await _loadManrope();
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(320, 8000),
    textScale: textScale,
    location: location,
  );
}

Future<void> _site(WidgetTester tester, String name) async {
  final field = find.byWidgetPredicate(
    (w) =>
        w is TextField &&
        (w.decoration?.labelText?.startsWith('Tauchplatz') ?? false),
  );
  await tester.ensureVisible(field);
  await tester.enterText(field, name);
  await tester.pumpAndSettle();
}

/// The sentence has room, the button below it is whole.
void _expectRoom(WidgetTester tester, Finder sentence, Finder button) {
  expect(tester.takeException(), isNull);
  expect(sentence, findsOneWidget);
  expect(
    tester.getSize(sentence).width,
    greaterThan(160),
    reason: 'the sentence is not squeezed beside the button',
  );
  expect(
    tester.getRect(button).top,
    greaterThanOrEqualTo(tester.getRect(sentence).bottom),
    reason: 'the button is below the sentence',
  );
  expect(tester.getRect(button).right, lessThanOrEqualTo(320));
}

void main() {
  testWidgets('T58.1 statistics: year and number on one line', (tester) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    final anna = (await seedActiveDiver(db)).id!;
    for (var n = 1; n <= 120; n++) {
      await seedDive(
        db,
        exampleDive(
          anna,
          number: n,
          source: DiveSource.manual,
          samples: const [],
          start: DateTime.utc(2026, 1, 1 + n, 10),
        ),
      );
    }
    await _open(tester, db, StatisticsScreen.path);

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text('2026')).height, lessThan(60));
    final counts = find.text('120');
    expect(counts, findsWidgets);
    for (final e in counts.evaluate()) {
      expect(e.size!.height, lessThan(60));
    }
  });

  testWidgets('T58.2 backup reminder: sentence above the button', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    final anna = await seedActiveDiver(db);
    await seedDive(db, exampleDive(anna.id!));
    await db
        .into(db.appMeta)
        .insertOnConflictUpdate(
          AppMetaCompanion.insert(
            key: 'backup_baseline',
            value: DateTime.now()
                .toUtc()
                .subtract(const Duration(days: 40))
                .toIso8601String(),
          ),
        );
    await _open(tester, db, LogbookScreen.path);

    _expectRoom(
      tester,
      find.text('Noch keine Sicherung.'),
      find.widgetWithText(TextButton, 'Jetzt sichern'),
    );
    expect(
      tester.getRect(find.byTooltip('Erinnerung ausblenden')).right,
      lessThanOrEqualTo(320),
    );
  });

  group('T58.3 form: hints above their buttons', () {
    testWidgets('weight and conditions', (tester) async {
      await withClock(Clock.fixed(DateTime(2026, 11, 20, 12)), () async {
        final db = newTestDatabase();
        addTearDown(db.close);
        final anna = (await seedActiveDiver(db)).id!;
        await seedDive(
          db,
          exampleDive(anna, siteName: 'Elphinstone').copyWith(
            weightKg: 6.5,
            visibility: WaterVisibility.good,
            current: WaterCurrent.light,
            kinds: {DiveKind.reef},
          ),
        );
        await _open(tester, db, ManualDiveScreen.newPath);
        await _site(tester, 'Elphinstone');

        final apply = find.widgetWithText(TextButton, 'Übernehmen');
        expect(apply, findsNWidgets(2));
        final weight = find.text('Zuletzt bei Elphinstone: 6,5 kg');
        final conditions = find.textContaining(
          'Zuletzt bei Elphinstone: Sicht gut',
        );
        final buttons =
            [
              for (final i in [0, 1]) apply.at(i),
            ]..sort(
              (a, b) => tester.getRect(a).top.compareTo(tester.getRect(b).top),
            );
        final hints = [weight, conditions]
          ..sort(
            (a, b) => tester.getRect(a).top.compareTo(tester.getRect(b).top),
          );
        _expectRoom(tester, hints[0], buttons[0]);
        _expectRoom(tester, hints[1], buttons[1]);
      });
    });

    testWidgets('no equipment yet', (tester) async {
      final db = newTestDatabase();
      addTearDown(db.close);
      await seedActiveDiver(db);
      await _open(tester, db, ManualDiveScreen.newPath);

      _expectRoom(
        tester,
        find.text('Noch keine Ausrüstung. Lege sie in den Einstellungen an.'),
        find.widgetWithText(TextButton, 'Ausrüstung anlegen'),
      );
    });
  });

  testWidgets('T58.4 normal text: the button stays beside the sentence', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);
    await _open(tester, db, ManualDiveScreen.newPath, textScale: 1);

    expect(tester.takeException(), isNull);
    final sentence = tester.getRect(
      find.text('Noch keine Ausrüstung. Lege sie in den Einstellungen an.'),
    );
    final button = tester.getRect(
      find.widgetWithText(TextButton, 'Ausrüstung anlegen'),
    );
    expect(button.left, greaterThanOrEqualTo(sentence.right));
    expect(button.top, lessThan(sentence.bottom));
  });
}
