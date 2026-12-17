// T59.1-T59.5: at least 8 dp between things to tap (review W15.4,
// ui-spec §7).
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/share_dive_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// Every two of [targets] are at least 8 dp apart, sideways or downwards,
/// and inside 320 dp.
void _expectApart(WidgetTester tester, Finder targets, {required int atLeast}) {
  final rects = [
    for (var i = 0; i < targets.evaluate().length; i++)
      tester.getRect(targets.at(i)),
  ];
  expect(rects.length, greaterThanOrEqualTo(atLeast));
  for (final (i, a) in rects.indexed) {
    expect(a.right, lessThanOrEqualTo(320));
    for (final b in rects.skip(i + 1)) {
      final across = a.left < b.left ? b.left - a.right : a.left - b.right;
      final down = a.top < b.top ? b.top - a.bottom : a.top - b.bottom;
      expect(
        across >= 7.99 || down >= 7.99,
        isTrue,
        reason: '$a and $b: $across across, $down down',
      );
    }
  }
}

Future<void> _open(WidgetTester tester, AppDatabase db, String location) =>
    pumpTestApp(
      tester,
      db: db,
      size: const Size(320, 6000),
      location: location,
    );

void main() {
  late AppDatabase db;
  late String anna;

  Future<void> seed() async {
    db = newTestDatabase();
    addTearDown(db.close);
    anna = (await seedActiveDiver(db)).id!;
  }

  testWidgets('T59.1 form: chips for conditions and equipment', (tester) async {
    await seed();
    for (final name in ['Anzug', 'Jacket', 'Automat', 'Computer', 'Lampe']) {
      await DriftEquipmentRepository(db)
          .save(Equipment(diverId: anna, kind: EquipmentKind.suit, name: name));
    }
    await _open(tester, db, ManualDiveScreen.newPath);

    _expectApart(tester, find.byType(ChoiceChip), atLeast: 6);
    _expectApart(tester, find.byType(FilterChip), atLeast: 10);
  });

  testWidgets('T78.17 form: chips for dive partners', (tester) async {
    await seed();
    final dive = await seedDive(
      db,
      exampleDive(anna).copyWith(
        partners: [
          for (final name in ['Ben', 'Cem', 'Dana', 'Finn', 'Ida'])
            Partner(name: name),
        ],
      ),
    );
    await _open(tester, db, ManualDiveScreen.editPathFor(dive.id!));
    _expectApart(tester, find.byType(InputChip), atLeast: 5);
  });

  testWidgets('T59.2 form: the five stars on one line', (tester) async {
    await seed();
    await _open(tester, db, ManualDiveScreen.newPath);
    final stars = find.byWidgetPredicate(
      (w) => w is IconButton && (w.tooltip?.contains('Stern') ?? false),
    );

    _expectApart(tester, stars, atLeast: 5);
    expect({
      for (var i = 0; i < 5; i++) tester.getRect(stars.at(i)).top,
    }, hasLength(1));
  });

  testWidgets('T59.3 profile: layer chips', (tester) async {
    await seed();
    final dive = await seedDive(
      db,
      exampleDive(
        anna,
        samples: [
          for (var t = 0; t <= 2820; t += 60)
            DiveSample(
              timeS: t,
              depthM: 10,
              temperatureC: 21,
              pressures: [
                TankPressure(tankIndex: 0, pressureBar: 200 - t / 2820 * 150),
              ],
            ),
        ],
      ),
    );
    await _open(tester, db, DiveDetailScreen.pathFor(dive.id!));

    _expectApart(tester, find.byType(FilterChip), atLeast: 3);
  });

  testWidgets('T59.4 backup reminder: button and ✕', (tester) async {
    await seed();
    await seedDive(db, exampleDive(anna));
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
    // The real font; the test font is much wider than 320 dp allow.
    final loader = FontLoader('Manrope');
    for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
    }
    await loader.load();
    await _open(tester, db, LogbookScreen.path);

    expect(tester.takeException(), isNull);
    _expectApart(
      tester,
      find.byWidgetPredicate(
        (w) =>
            (w is IconButton && w.tooltip == 'Erinnerung ausblenden') ||
            (w is TextButton &&
                w.child is Text &&
                (w.child! as Text).data == 'Jetzt sichern'),
      ),
      atLeast: 2,
    );
  });

  testWidgets('T59.5 share page: buttons that wrap', (tester) async {
    await seed();
    final dive = await seedDive(db, exampleDive(anna));
    // Large text: the buttons need more than one line.
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(320, 3000),
      textScale: 2,
      location: ShareDiveScreen.pathFor(dive.id!),
    );
    final position = find.byWidgetPredicate(
      (w) =>
          w is OutlinedButton &&
          w.child is Text &&
          const {'Oben', 'Mitte', 'Unten'}.contains((w.child! as Text).data),
    );

    await tester.scrollUntilVisible(
      position.first,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    _expectApart(tester, position, atLeast: 3);
  });
}
