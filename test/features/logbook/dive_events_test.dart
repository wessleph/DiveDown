// T52.1-T52.4: events and deleted equipment not by colour alone
// (review W13.1, W15.2; ui-spec §5.3, §6, §7).
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

final _plot = find.byKey(const ValueKey('profile-plot'));
final _values = find.byKey(const ValueKey('profile-values'));
final _painter = find.byWidgetPredicate(
  (w) =>
      w is CustomPaint && w.painter.runtimeType.toString() == '_ProfilePainter',
);

Finder _inValues(Finder f) => find.descendant(of: _values, matching: f);

const _warningIcon = Icons.warning_amber_rounded;

/// The example dive (47 min, a sample every minute, deepest at 23:00) with a
/// warning at 40:00 and a safety stop at 45:00.
Dive _withEvents(String diverId, {List<DiveEvent>? events}) =>
    exampleDive(
      diverId,
      samples: [
        for (var t = 0; t <= 2820; t += 60)
          DiveSample(timeS: t, depthM: t < 1410 ? t / 1410 * 18.4 : 10),
      ],
    ).copyWith(
      events:
          events ??
          const [
            DiveEvent(timeS: 2400, type: 'ascent'),
            DiveEvent(timeS: 2700, type: 'safetystop'),
          ],
    );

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

/// Taps the plot at [timeS] of the 2820 s dive.
Future<void> _tapAtTime(WidgetTester tester, int timeS) async {
  final rect = tester.getRect(_plot);
  await tester.tapAt(
    Offset(rect.left + rect.width * timeS / 2820, rect.center.dy),
  );
  await tester.pumpAndSettle();
}

/// A draw call of [method] whose paint has [color].
PaintPattern _drawn(Symbol method, Color color) => paints
  ..something((m, args) {
    if (m != method) return false;
    final paint = args.whereType<Paint>().firstOrNull;
    return paint != null && paint.color.toARGB32() == color.toARGB32();
  });

void main() {
  testWidgets('T52.1 on the curve: warnings a triangle in error, others a '
      'dot in primary', (tester) async {
    await _open(tester, _withEvents);
    final scheme = Theme.of(tester.element(_plot)).colorScheme;
    final chart = tester.renderObject(_painter);

    expect(chart, _drawn(#drawPath, scheme.error));
    expect(chart, _drawn(#drawCircle, scheme.primary));
  });

  testWidgets('T52.1 information only: no error colour on the curve', (
    tester,
  ) async {
    await _open(
      tester,
      (id) => _withEvents(
        id,
        events: const [DiveEvent(timeS: 2700, type: 'safetystop')],
      ),
    );
    final scheme = Theme.of(tester.element(_plot)).colorScheme;

    expect(
      tester.renderObject(_painter),
      isNot(_drawn(#drawPath, scheme.error)),
    );
  });

  testWidgets('T52.2 tapping next to an event shows its text', (tester) async {
    await _open(tester, _withEvents);

    // Starts at the deepest point, no event there.
    expect(_inValues(find.text('23:00')), findsOneWidget);
    expect(_inValues(find.text('Sicherheitsstopp')), findsNothing);

    // 60 s after the safety stop is a few dp: jumps onto it.
    await _tapAtTime(tester, 2760);
    expect(_inValues(find.text('45:00')), findsOneWidget);
    expect(_inValues(find.text('Sicherheitsstopp')), findsOneWidget);
    expect(_inValues(find.byIcon(_warningIcon)), findsNothing);

    await _tapAtTime(tester, 2430);
    expect(_inValues(find.text('40:00')), findsOneWidget);
    expect(_inValues(find.text('Aufstieg zu schnell')), findsOneWidget);
    expect(_inValues(find.byIcon(_warningIcon)), findsOneWidget);

    // Far from any event: no event line.
    await _tapAtTime(tester, 705);
    expect(_inValues(find.text('12:00')), findsOneWidget);
    expect(_inValues(find.text('Aufstieg zu schnell')), findsNothing);
    expect(_inValues(find.text('Sicherheitsstopp')), findsNothing);
  });

  testWidgets('T52.3 event list: warning triangle, read as „Warnung: …“', (
    tester,
  ) async {
    await _open(tester, _withEvents);
    final semantics = tester.ensureSemantics();

    final list = find.ancestor(
      of: find.text('Aufstieg zu schnell'),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: list.first, matching: find.byIcon(_warningIcon)),
      findsOneWidget,
    );
    final stop = find.ancestor(
      of: find.text('Sicherheitsstopp'),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: stop.first, matching: find.byIcon(_warningIcon)),
      findsNothing,
    );
    expect(
      find.bySemanticsLabel(RegExp('Warnung: Aufstieg zu schnell')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  group('T52.4 a deleted piece of equipment says so', () {
    Future<String> seed(WidgetTester tester, String location) async {
      final db = newTestDatabase();
      addTearDown(db.close);
      final anna = (await seedActiveDiver(db)).id!;
      final repo = DriftEquipmentRepository(db);
      final kept = await repo.save(
        Equipment(diverId: anna, kind: EquipmentKind.suit, name: 'Bare 5 mm'),
      );
      final gone = await repo.save(
        Equipment(diverId: anna, kind: EquipmentKind.bcd, name: 'Hydros Pro'),
      );
      final dive = await seedDive(
        db,
        exampleDive(anna).copyWith(equipmentIds: [kept.id!, gone.id!]),
      );
      await repo.delete(gone.id!);
      final path = DiveDetailScreen.pathFor(dive.id!);
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(400, 2400),
        location: location == 'edit' ? '$path/edit' : path,
      );
      return path;
    }

    testWidgets('in the detail', (tester) async {
      await seed(tester, 'detail');

      await tester.ensureVisible(find.text('Hydros Pro'));
      expect(find.text('(gelöscht)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.widgetWithText(Chip, 'Hydros Pro'),
          matching: find.text('(gelöscht)'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('in the form', (tester) async {
      await seed(tester, 'edit');

      await tester.ensureVisible(find.text('Hydros Pro'));
      expect(
        find.descendant(
          of: find.widgetWithText(FilterChip, 'Hydros Pro'),
          matching: find.text('(gelöscht)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.widgetWithText(FilterChip, 'Bare 5 mm'),
          matching: find.text('(gelöscht)'),
        ),
        findsNothing,
      );
    });
  });
}
