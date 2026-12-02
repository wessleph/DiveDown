// T56.1-T56.7: findings of the review of T54 and T55 (review.md).
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/metrics/air_profile.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/profile_axes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

final _plot = find.byKey(const ValueKey('profile-plot'));
final _painter = find.byWidgetPredicate(
  (w) =>
      w is CustomPaint && w.painter.runtimeType.toString() == '_ProfilePainter',
);

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

/// Every minute: depth, temperature, pressure from [pressure], and pulse.
Dive _dive(
  String id, {
  double Function(int timeS)? pressure,
  bool pulse = true,
}) => exampleDive(
  id,
  samples: [
    for (var t = 0; t <= 2820; t += 60)
      DiveSample(
        timeS: t,
        depthM: 10,
        temperatureC: 21,
        heartRate: pulse ? 101 : null,
        pressures: [
          TankPressure(
            tankIndex: 0,
            pressureBar: pressure?.call(t) ?? 200 - t / 2820 * 150,
          ),
        ],
      ),
  ],
);

Future<void> _open(
  WidgetTester tester,
  Dive Function(String) dive, {
  Size size = const Size(400, 2400),
  double textScale = 1,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  final saved = await seedDive(db, dive(anna.id!));
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: DiveDetailScreen.pathFor(saved.id!),
  );
}

Future<void> _openTable(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Als Tabelle anzeigen'));
  await tester.tap(find.text('Als Tabelle anzeigen'));
  await tester.pumpAndSettle();
}

Finder _inTable(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

List<RecordedInvocation> _painted(WidgetTester tester) {
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(_painter)
      .painter!
      .paint(canvas, tester.getSize(_painter));
  return canvas.invocations;
}

bool _is(Object? paint, Color color) =>
    paint is Paint && paint.color.toARGB32() == color.toARGB32();

/// Shortest of five runs, in µs: [AirProfile.at] for every sample.
int _airTime(int samples) {
  final profile = AirProfile(
    exampleDive(
      'a',
      samples: [
        for (var t = 0; t < samples; t++)
          DiveSample(
            timeS: t,
            depthM: 10,
            pressures: [
              TankPressure(tankIndex: 0, pressureBar: 200 - t / samples * 150),
            ],
          ),
      ],
    ),
  );
  var best = 1 << 40;
  for (var run = 0; run < 5; run++) {
    final watch = Stopwatch()..start();
    for (var t = 0; t < samples; t++) {
      profile.at(t);
    }
    if (watch.elapsedMicroseconds < best) best = watch.elapsedMicroseconds;
  }
  return best;
}

void main() {
  group('T56.1 the minute table breaks no value and no heading', () {
    for (final (width, scale) in [(375.0, 1.0), (375.0, 2.0), (320.0, 2.0)]) {
      testWidgets('${width.round()} dp, text ×${scale.round()}', (
        tester,
      ) async {
        await _loadManrope();
        await _open(tester, _dive, size: Size(width, 3000), textScale: scale);
        await _openTable(tester);

        expect(tester.takeException(), isNull);
        for (final text in [
          'Temperatur',
          'Flaschendruck',
          '10:00',
          '200 bar',
          '101 /min',
        ]) {
          expect(
            tester.getSize(_inTable(text).first).height,
            lessThan(30 * scale),
            reason: '„$text“ on one line',
          );
        }
        if (scale == 1) {
          // Everything in view without moving the table sideways.
          for (final text in ['Flaschendruck', 'Puls', '101 /min']) {
            expect(
              tester.getRect(_inTable(text).first).right,
              lessThanOrEqualTo(width - 16),
              reason: text,
            );
          }
        }
        // The last column can be reached.
        await tester.ensureVisible(_inTable('Puls'));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(_inTable('Puls')).right,
          lessThanOrEqualTo(width),
        );
      });
    }
  });

  testWidgets('T56.1 four columns are in view on 320 dp', (tester) async {
    await _loadManrope();
    await _open(
      tester,
      (id) => _dive(id, pulse: false),
      size: const Size(320, 3000),
    );
    await _openTable(tester);

    expect(
      tester.getRect(_inTable('Flaschendruck')).right,
      lessThanOrEqualTo(320 - 16),
    );
  });

  testWidgets('T56.2 a row is read as one, with the headings', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester, (id) => _dive(id, pulse: false));
    await _openTable(tester);

    expect(
      find.bySemanticsLabel(
        'Zeit 1:00, Tiefe 10,0 m, Temperatur 21 °C, Flaschendruck 197 bar',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  test('T56.3 the air at a moment does not search from the start', () {
    _airTime(3600); // warm up
    // Four times the samples: about 4 to 5 times the work, 16 times if
    // every moment searches from the start.
    expect(_airTime(14400) / _airTime(3600), lessThan(10));
  });

  testWidgets('T56.4 pressure rising above the start stays in the plot', (
    tester,
  ) async {
    await _open(
      tester,
      (id) => _dive(
        id,
        pulse: false,
        pressure: (t) => t <= 600 ? 150 + t / 12 : 200 - (t - 600) / 20,
      ),
    );
    final pressure = const Color(0xFFB9412A);
    final curves = [
      for (final i in _painted(tester))
        if (i.invocation.memberName == #drawPath &&
            _is(i.invocation.positionalArguments[1], pressure))
          (i.invocation.positionalArguments[0] as Path).getBounds(),
    ];
    expect(curves, hasLength(1));
    expect(curves.single.top, greaterThanOrEqualTo(8 - 0.01));
    expect(
      rightAxisLabels(height: 182, pressureMax: 200).first.text,
      '200 bar',
    );
  });

  testWidgets('T56.5 zoomed: events outside the visible part are not '
      'painted', (tester) async {
    await _open(
      tester,
      (id) => _dive(id, pulse: false).copyWith(
        events: const [
          // The pinch leaves 12:29 to 33:02 visible.
          DiveEvent(timeS: 730, type: 'safetystop'),
          DiveEvent(timeS: 1200, type: 'safetystop'),
          DiveEvent(timeS: 2000, type: 'ascent'),
        ],
      ),
      size: const Size(400, 2000),
    );
    await tester.ensureVisible(find.text('Vollbild'));
    await tester.tap(find.text('Vollbild'));
    await tester.pumpAndSettle();
    final c = tester.getCenter(_plot);
    final a = await tester.startGesture(c - const Offset(20, 0), pointer: 1);
    final b = await tester.startGesture(c + const Offset(20, 0), pointer: 2);
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-10, 0));
      await b.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-range')), findsOneWidget);

    final scheme = Theme.of(tester.element(_plot)).colorScheme;
    final calls = _painted(tester);
    expect(
      calls.where(
        (i) =>
            i.invocation.memberName == #drawCircle &&
            _is(i.invocation.positionalArguments[2], scheme.primary),
      ),
      hasLength(1),
      reason: 'only the safety stop at 20:00',
    );
    expect(
      calls.where(
        (i) =>
            i.invocation.memberName == #drawPath &&
            _is(i.invocation.positionalArguments[1], scheme.error),
      ),
      isEmpty,
    );
  });

  test('T56.6 a consumption of 100 l/min and more fits with room', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadManrope();
    for (final sac in [100.5, 123.4, 200.0]) {
      final painter = TextPainter(
        text: TextSpan(
          text: rightAxisLabels(height: 182, sacMax: sac).first.text,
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
        painter.width + 4 + 2,
        lessThanOrEqualTo(profileRightAxis),
        reason: '$sac',
      );
    }
  });

  testWidgets('T56.7 a very long name of deleted equipment ends with „…“', (
    tester,
  ) async {
    final name = List.filled(12, 'Halbtrockenanzug').join(' ');
    final db = newTestDatabase();
    addTearDown(db.close);
    final anna = (await seedActiveDiver(db)).id!;
    final repo = DriftEquipmentRepository(db);
    final gone = await repo.save(
      Equipment(diverId: anna, kind: EquipmentKind.suit, name: name),
    );
    final dive = await seedDive(
      db,
      exampleDive(anna).copyWith(equipmentIds: [gone.id!]),
    );
    await repo.delete(gone.id!);
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(320, 6000),
      textScale: 2,
      location: DiveDetailScreen.pathFor(dive.id!),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(find.text(name)).overflow,
      TextOverflow.ellipsis,
    );
    expect(find.text('(gelöscht)'), findsOneWidget);
  });
}
