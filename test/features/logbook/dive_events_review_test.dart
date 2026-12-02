// T54.1-T54.3, T54.5, T54.6: review findings of T52 (review.md, „Review
// T51–T53“): large text, visible markers, several events, zoom.
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

final _plot = find.byKey(const ValueKey('profile-plot'));
final _values = find.byKey(const ValueKey('profile-values'));
final _range = find.byKey(const ValueKey('profile-range'));
final _painter = find.byWidgetPredicate(
  (w) =>
      w is CustomPaint && w.painter.runtimeType.toString() == '_ProfilePainter',
);

Finder _inValues(String text) =>
    find.descendant(of: _values, matching: find.text(text));

/// 47 min, a sample every minute, deepest at 23:00.
Dive _dive(String diverId, List<DiveEvent> events) => exampleDive(
  diverId,
  samples: [
    for (var t = 0; t <= 2820; t += 60)
      DiveSample(timeS: t, depthM: t < 1410 ? t / 1410 * 18.4 : 10),
  ],
).copyWith(events: events);

Future<void> _open(
  WidgetTester tester,
  List<DiveEvent> events, {
  Size size = const Size(400, 2400),
  double textScale = 1,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  final saved = await seedDive(db, _dive(anna.id!, events));
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: DiveDetailScreen.pathFor(saved.id!),
  );
}

/// One drawing call of the profile painter.
typedef _Call = ({Symbol method, List<dynamic> args});

List<_Call> _painted(WidgetTester tester) {
  final canvas = TestRecordingCanvas();
  tester
      .widget<CustomPaint>(_painter)
      .painter!
      .paint(canvas, tester.getSize(_painter));
  return [
    for (final i in canvas.invocations)
      (method: i.invocation.memberName, args: i.invocation.positionalArguments),
  ];
}

bool _is(dynamic paint, Color color) =>
    paint is Paint && paint.color.toARGB32() == color.toARGB32();

/// Where [timeS] lies in the painter's own coordinates.
double _x(WidgetTester tester, int timeS) {
  final plot = tester.getRect(_plot);
  return plot.left - tester.getRect(_painter).left + plot.width * timeS / 2820;
}

void main() {
  group('T54.1 „(gelöscht)“ with 200 % text on 320 dp', () {
    for (final name in ['Hydros Pro', 'Halbtrockenanzug sieben Millimeter']) {
      for (final page in ['', '/edit']) {
        testWidgets('$name, ${page.isEmpty ? 'detail' : 'form'}', (
          tester,
        ) async {
          final db = newTestDatabase();
          addTearDown(db.close);
          final anna = (await seedActiveDiver(db)).id!;
          final repo = DriftEquipmentRepository(db);
          final gone = await repo.save(
            Equipment(diverId: anna, kind: EquipmentKind.bcd, name: name),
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
            location: '${DiveDetailScreen.pathFor(dive.id!)}$page',
          );
          await tester.ensureVisible(find.text('(gelöscht)'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            tester.getRect(find.text('(gelöscht)')).right,
            lessThanOrEqualTo(320),
          );
        });
      }
    }
  });

  testWidgets('T54.2 event list: the time stays on one line at 200 %', (
    tester,
  ) async {
    await _open(
      tester,
      const [DiveEvent(timeS: 2400, type: 'ascent')],
      size: const Size(320, 6000),
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    // One line at 200 % is about 40 dp high.
    expect(tester.getSize(find.text('40:00')).height, lessThan(60));
  });

  group('T54.3 event markers stand out from the curve', () {
    const events = [
      DiveEvent(timeS: 2400, type: 'ascent'),
      DiveEvent(timeS: 2700, type: 'safetystop'),
    ];
    for (final brightness in Brightness.values) {
      testWidgets('a dot has a ring in the background colour, '
          '${brightness.name}', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _open(tester, events);
        final scheme = Theme.of(tester.element(_plot)).colorScheme;
        expect(scheme.brightness, brightness);
        final calls = _painted(tester);

        final x = _x(tester, 2700);
        final dot = calls.indexWhere(
          (c) =>
              c.method == #drawCircle &&
              _is(c.args[2], scheme.primary) &&
              ((c.args[0] as Offset).dx - x).abs() < 1,
        );
        expect(dot, greaterThan(0), reason: 'a dot at the safety stop');
        final before = calls[dot - 1];
        expect(before.method, #drawCircle, reason: 'a ring under the dot');
        expect(before.args[0], calls[dot].args[0]);
        expect(before.args[1], greaterThan(calls[dot].args[1] as num));
        expect(_is(before.args[2], scheme.surface), isTrue);
      });
    }

    testWidgets('one triangle, at the time of the warning', (tester) async {
      await _open(tester, events);
      final scheme = Theme.of(tester.element(_plot)).colorScheme;

      final triangles = [
        for (final c in _painted(tester))
          if (c.method == #drawPath && _is(c.args[1], scheme.error))
            (c.args[0] as Path).getBounds(),
      ];
      expect(triangles, hasLength(1));
      expect(triangles.single.center.dx, closeTo(_x(tester, 2400), 1));
    });
  });

  testWidgets('T54.5 events at the same sample are all shown, a kind only '
      'once', (tester) async {
    await _open(tester, const [
      DiveEvent(timeS: 2400, type: 'ascent'),
      DiveEvent(timeS: 2400, type: 'gaschange'),
      DiveEvent(timeS: 2410, type: 'ascent'),
      DiveEvent(timeS: 2700, type: 'safetystop'),
    ]);
    final plot = tester.getRect(_plot);
    await tester.tapAt(
      Offset(plot.left + plot.width * 2400 / 2820, plot.center.dy),
    );
    await tester.pumpAndSettle();

    expect(_inValues('40:00'), findsOneWidget);
    expect(_inValues('Aufstieg zu schnell'), findsOneWidget);
    expect(_inValues('Gaswechsel'), findsOneWidget);
    expect(_inValues('Sicherheitsstopp'), findsNothing);
  });

  testWidgets('T54.6 zoomed: an event outside the visible part is not '
      'picked', (tester) async {
    // Just left of the part that the pinch below leaves visible.
    const eventS = 730;
    await _open(tester, const [DiveEvent(timeS: eventS, type: 'safetystop')]);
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

    final range = [
      for (final m in RegExp(
        r'(\d+):(\d\d)',
      ).allMatches(tester.widget<Text>(_range).data!))
        int.parse(m[1]!) * 60 + int.parse(m[2]!),
    ];
    final plot = tester.getRect(_plot);
    final reachS = 16 / plot.width * (range[1] - range[0]);
    expect(
      eventS,
      inExclusiveRange(range[0] - reachS + 5, range[0] - 1),
      reason: 'outside the visible part, but within reach: $range $reachS',
    );

    await tester.tapAt(Offset(plot.left + 1, plot.center.dy));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    expect(_inValues('Sicherheitsstopp'), findsNothing);
  });
}
