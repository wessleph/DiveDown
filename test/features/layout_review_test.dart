// T64.1-T64.5: findings of the review of T58-T60 (review.md).
import 'package:divedown/data/local/database.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/common/hint_row.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/profile_fullscreen_screen.dart';
import 'package:divedown/features/settings/equipment_edit_screen.dart';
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

/// A dive with everything the profile can show.
Dive _dive(String id) => exampleDive(
  id,
  samples: [
    for (var t = 0; t <= 2820; t += 60)
      DiveSample(
        timeS: t,
        depthM: 10,
        temperatureC: 21,
        heartRate: 100,
        pressures: [
          TankPressure(tankIndex: 0, pressureBar: 200 - t / 2820 * 150),
        ],
      ),
  ],
);

Future<void> _open(
  WidgetTester tester,
  Size size,
  double textScale,
  String Function(String diveId) location, {
  bool backupDue = false,
}) async {
  await _loadManrope();
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  final dive = await seedDive(db, _dive(anna));
  if (backupDue) {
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
  }
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: location(dive.id!),
  );
}

void main() {
  group('T64.1 full screen: the profile keeps its height', () {
    for (final size in [const Size(568, 320), const Size(667, 375)]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('${size.width.round()} × ${size.height.round()}, '
            'text ×${scale.round()}', (tester) async {
          await _open(tester, size, scale, ProfileFullscreenScreen.pathFor);

          expect(tester.takeException(), isNull);
          expect(
            tester.getSize(find.byKey(const ValueKey('profile-plot'))).height,
            greaterThanOrEqualTo(150),
          );
          // Every chip can still be reached and used.
          for (final name in ['Luftverbrauch', 'Puls']) {
            final chip = find.widgetWithText(FilterChip, name);
            await tester.ensureVisible(chip);
            await tester.pumpAndSettle();
            await tester.tap(chip);
            await tester.pumpAndSettle();
            expect(tester.widget<FilterChip>(chip).selected, isTrue);
          }
        });
      }
    }
  });

  testWidgets('T64.2 equipment form on 320 dp with 200 % text', (tester) async {
    await _open(
      tester,
      const Size(320, 2000),
      2,
      (_) => EquipmentEditScreen.newPath,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(
      find.byWidgetPredicate((w) => w is DropdownButtonFormField),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('T64.3 „Als Tabelle anzeigen“ and „Vollbild“ are 8 dp apart', (
    tester,
  ) async {
    await _open(tester, const Size(320, 8000), 2, DiveDetailScreen.pathFor);
    final table = tester.getRect(
      find.widgetWithText(TextButton, 'Als Tabelle anzeigen'),
    );
    final full = tester.getRect(
      find.ancestor(
        of: find.text('Vollbild'),
        matching: find.byWidgetPredicate((w) => w is TextButton),
      ),
    );
    expect(
      full.top - table.bottom >= 7.99 || full.left - table.right >= 7.99,
      isTrue,
      reason: '$table and $full',
    );
  });

  testWidgets('T64.4 reminder with large text: „Jetzt sichern“ is read before '
      '„ausblenden“, 8 dp apart', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(
      tester,
      const Size(320, 3000),
      2,
      (_) => LogbookScreen.path,
      backupDue: true,
    );
    final read = [
      for (final n in tester.semantics.simulatedAccessibilityTraversal())
        '${n.getSemanticsData().label}|${n.getSemanticsData().tooltip}',
    ];
    final action = read.indexWhere((s) => s.contains('Jetzt sichern'));
    final dismiss = read.indexWhere((s) => s.contains('Erinnerung ausblenden'));
    expect(action, greaterThanOrEqualTo(0));
    expect(dismiss, greaterThan(action));
    expect(
      tester.getRect(find.widgetWithText(TextButton, 'Jetzt sichern')).top -
          tester.getRect(find.byTooltip('Erinnerung ausblenden')).bottom,
      greaterThanOrEqualTo(7.99),
    );
    semantics.dispose();
  });

  group('T64.5 a hint stacks exactly when the text gets large', () {
    for (final (scale, below) in [(1.0, false), (1.15, false), (1.3, true)]) {
      testWidgets('text ×$scale', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: HintRow(
                  text: const Text('Satz'),
                  action: TextButton(
                    onPressed: () {},
                    child: const Text('Knopf'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getRect(find.byType(TextButton)).top >=
              tester.getRect(find.text('Satz')).bottom,
          below,
        );
      });
    }

    testWidgets('layer chips beside each other are 8 dp apart', (tester) async {
      await _open(tester, const Size(400, 4000), 1, DiveDetailScreen.pathFor);
      final chips = find.byType(FilterChip);
      final a = tester.getRect(chips.at(0));
      final b = tester.getRect(chips.at(1));
      expect(b.top, a.top, reason: 'on one line');
      expect(b.left - a.right, greaterThanOrEqualTo(7.99));
    });
  });
}
