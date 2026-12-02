// T55.1-T55.5: labels on the right axes and the minute table (review W13.2,
// ui-spec §6).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/profile_axes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const _height = 182.0;

List<AxisLabel> _labels({
  bool temperature = false,
  bool pressure = false,
  bool sac = false,
  bool pulse = false,
}) => rightAxisLabels(
  height: _height,
  temperature: temperature ? (lo: 20, hi: 30) : null,
  pressureMax: pressure ? 203.4 : null,
  sacMax: sac ? 24.26 : null,
  pulse: pulse ? (lo: 80, hi: 140) : null,
);

Map<String, double> _byText(List<AxisLabel> labels) => {
  for (final l in labels) l.text: l.y,
};

final _painter = find.byWidgetPredicate(
  (w) =>
      w is CustomPaint && w.painter.runtimeType.toString() == '_ProfilePainter',
);

/// Number of texts the profile paints.
int _texts(WidgetTester tester) {
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(_painter)
      .painter!
      .paint(canvas, tester.getSize(_painter));
  return canvas.invocations
      .where((i) => i.invocation.memberName == #drawParagraph)
      .length;
}

Future<void> _open(WidgetTester tester, Dive Function(String) dive) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  final saved = await seedDive(db, dive(anna.id!));
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(400, 2400),
    location: DiveDetailScreen.pathFor(saved.id!),
  );
}

/// With measured pressure and, if [pulse], heart rate instead.
Dive _dive(String id, {bool pulse = false}) => exampleDive(
  id,
  tanks: pulse ? const [] : null,
  samples: [
    for (var t = 0; t <= 2820; t += 60)
      DiveSample(
        timeS: t,
        depthM: t < 1410 ? t / 1410 * 18.4 : 10,
        temperatureC: pulse ? null : 21,
        heartRate: pulse ? 95 : null,
        pressures: [
          if (!pulse)
            TankPressure(tankIndex: 0, pressureBar: 200 - t / 2820 * 150),
        ],
      ),
  ],
);

Future<void> _toggle(WidgetTester tester, String chip) async {
  await tester.tap(find.widgetWithText(FilterChip, chip));
  await tester.pumpAndSettle();
}

void main() {
  group('T55.1 lowest and highest value with the unit', () {
    test('pressure over the full height', () {
      final y = _byText(_labels(pressure: true));
      expect(y.keys, unorderedEquals(['203 bar', '0 bar']));
      expect(y['203 bar'], closeTo(0, 8));
      expect(y['0 bar'], closeTo(_height, 8));
    });

    test('consumption over the lower 60 %', () {
      final y = _byText(_labels(sac: true));
      expect(y.keys, unorderedEquals(['24,3 l/min', '0 l/min']));
      expect(y['24,3 l/min'], closeTo(_height * 0.4, 8));
      expect(y['0 l/min'], closeTo(_height, 8));
    });

    test('temperature and pulse', () {
      expect(
        _byText(_labels(temperature: true)).keys,
        unorderedEquals(['30°', '20°']),
      );
      expect(
        _byText(_labels(pulse: true)).keys,
        unorderedEquals(['140 /min', '80 /min']),
      );
    });

    test('nothing on: no labels', () => expect(_labels(), isEmpty));
  });

  group('T55.2 two axes at once', () {
    for (final (name, labels) in [
      (
        'temperature and pressure',
        () => _labels(temperature: true, pressure: true),
      ),
      ('temperature and sac', () => _labels(temperature: true, sac: true)),
      ('temperature and pulse', () => _labels(temperature: true, pulse: true)),
      ('pressure and sac', () => _labels(pressure: true, sac: true)),
    ]) {
      test('$name: all four inside and apart', () {
        final ys = [for (final l in labels()) l.y]..sort();
        expect(ys, hasLength(4));
        for (var i = 1; i < ys.length; i++) {
          expect(ys[i] - ys[i - 1], greaterThanOrEqualTo(12));
        }
        expect(ys.first, greaterThanOrEqualTo(0));
        expect(ys.last, lessThanOrEqualTo(_height));
      });
    }

    test('every label fits beside the plot', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await (FontLoader(
        'Manrope',
      )..addFont(rootBundle.load('assets/fonts/Manrope-Medium.ttf'))).load();
      for (final l in [
        ..._labels(temperature: true, pressure: true),
        ..._labels(sac: true, pulse: true),
      ]) {
        final painter = TextPainter(
          text: TextSpan(
            text: l.text,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 10,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        addTearDown(painter.dispose);
        expect(
          painter.width + 4,
          lessThanOrEqualTo(profileRightAxis),
          reason: l.text,
        );
      }
    });
  });

  testWidgets('T55.3 the profile paints both ends of pressure and '
      'consumption', (tester) async {
    await _open(tester, _dive);
    // Temperature and pressure are on.
    final both = _texts(tester);
    await _toggle(tester, 'Flaschendruck');
    final temperatureOnly = _texts(tester);
    await _toggle(tester, 'Luftverbrauch');

    expect(both - temperatureOnly, 2, reason: 'pressure');
    expect(_texts(tester) - temperatureOnly, 2, reason: 'consumption');
  });

  group('minute table', () {
    Future<Finder> table(
      WidgetTester tester,
      Dive Function(String) dive,
    ) async {
      await _open(tester, dive);
      await tester.ensureVisible(find.text('Als Tabelle anzeigen'));
      await tester.tap(find.text('Als Tabelle anzeigen'));
      await tester.pumpAndSettle();
      return find.byType(BottomSheet);
    }

    Finder inTable(Finder sheet, String text) =>
        find.descendant(of: sheet, matching: find.text(text));

    testWidgets('T55.4 has column headings', (tester) async {
      final sheet = await table(tester, _dive);
      for (final heading in ['Zeit', 'Tiefe', 'Temperatur', 'Flaschendruck']) {
        expect(inTable(sheet, heading), findsOneWidget, reason: heading);
      }
      expect(inTable(sheet, 'Puls'), findsNothing);
    });

    testWidgets('T55.5 shows the pulse, no empty columns', (tester) async {
      final sheet = await table(tester, (id) => _dive(id, pulse: true));
      expect(inTable(sheet, 'Puls'), findsOneWidget);
      expect(inTable(sheet, '95 /min'), findsWidgets);
      expect(inTable(sheet, 'Temperatur'), findsNothing);
      expect(inTable(sheet, 'Flaschendruck'), findsNothing);
    });
  });
}
