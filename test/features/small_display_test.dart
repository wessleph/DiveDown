// T63.1-T63.3: small displays and landscape (review W16.3, ui-spec §8).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/share_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/profile/profile_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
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
  Size size,
  String Function(String diveId) location, {
  double textScale = 1,
}) async {
  await _loadManrope();
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = (await seedActiveDiver(db)).id!;
  final dive = await seedDive(
    db,
    exampleDive(
      anna,
      samples: [
        for (var t = 0; t <= 2820; t += 60)
          DiveSample(
            timeS: t,
            depthM: t < 1410 ? t / 1410 * 18.4 : 10,
            temperatureC: 21,
            pressures: [
              TankPressure(tankIndex: 0, pressureBar: 200 - t / 2820 * 150),
            ],
          ),
      ],
    ),
  );
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: location(dive.id!),
  );
}

Rect _label(WidgetTester tester, String text) =>
    tester.getRect(find.text(text).first);

void main() {
  group('T63.1 key figures', () {
    for (final width in [320.0, 359.0]) {
      testWidgets('${width.round()} dp: one below the other', (tester) async {
        await _open(tester, Size(width, 3000), DiveDetailScreen.pathFor);

        expect(tester.takeException(), isNull);
        final depth = _label(tester, 'Max. Tiefe');
        final duration = _label(tester, 'Dauer');
        expect(duration.left, depth.left);
        expect(duration.top, greaterThan(depth.bottom));
      });
    }

    testWidgets('T63.2 from 360 dp: three beside each other', (tester) async {
      await _open(tester, const Size(360, 3000), DiveDetailScreen.pathFor);

      expect(tester.takeException(), isNull);
      final depth = _label(tester, 'Max. Tiefe');
      expect(_label(tester, 'Dauer').top, depth.top);
      expect(_label(tester, 'Ø-Tiefe').top, depth.top);
    });
  });

  group('T63.3 nothing overflows', () {
    for (final (name, location) in <(String, String Function(String))>[
      ('logbook', (_) => LogbookScreen.path),
      ('detail', DiveDetailScreen.pathFor),
      ('form', (_) => ManualDiveScreen.newPath),
      ('statistics', (_) => StatisticsScreen.path),
      ('import', (_) => ImportScreen.path),
      ('profile', (_) => ProfileScreen.path),
      ('settings', (_) => SettingsScreen.path),
      ('share', ShareDiveScreen.pathFor),
    ]) {
      for (final (size, scale) in [
        (const Size(320, 568), 1.0),
        (const Size(320, 568), 2.0),
        (const Size(568, 320), 1.0),
        (const Size(568, 320), 2.0),
        (const Size(844, 390), 1.0),
      ]) {
        testWidgets('$name, ${size.width.round()} × ${size.height.round()}, '
            'text ×${scale.round()}', (tester) async {
          await _open(tester, size, location, textScale: scale);
          expect(tester.takeException(), isNull);
          // Down the page, so everything is laid out once.
          for (var i = 0; i < 12; i++) {
            final list = find.byType(Scrollable);
            if (list.evaluate().isEmpty) break;
            await tester.drag(
              list.first,
              const Offset(0, -150),
              warnIfMissed: false,
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  });
}
