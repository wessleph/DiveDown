// T77.3-T77.5, T77.8, T77.9, T77.11: tank size in cubic feet on the screens
// (ui-spec §3, §5.4, ADR 0010).
import 'package:clock/clock.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

const _tall = Size(400, 3000);
final _now = DateTime(2026, 11, 20, 12, 30);

const _al80 = DiveTank(
  index: 0,
  volumeL: 10.9520612,
  workingPressureBar: 206.8427187,
  startPressureBar: 200,
  endPressureBar: 50,
);

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

String _text(WidgetTester tester, String label) {
  expect(_field(label), findsOneWidget);
  return tester.widget<TextField>(_field(label)).controller!.text;
}

Future<void> _enter(WidgetTester tester, String label, String text) async {
  expect(_field(label), findsOneWidget);
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.text('Speichern'));
  await tester.pumpAndSettle();
}

Future<(AppDatabase, String)> _db({bool imperial = true}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final eva = (await seedActiveDiver(db, name: 'Eva')).id!;
  if (imperial) {
    await db
        .into(db.appMeta)
        .insert(AppMetaCompanion.insert(key: unitSystemKey, value: 'imperial'));
  }
  return (db, eva);
}

Future<void> _open(WidgetTester tester, AppDatabase db, String location) =>
    pumpTestApp(tester, db: db, size: _tall, location: location);

void main() {
  testWidgets('T77.3 new dive: 80 cuft, 3000 psi is already there', (
    tester,
  ) async {
    await withClock(Clock.fixed(_now), () async {
      final (db, eva) = await _db();
      await _open(tester, db, ManualDiveScreen.newPath);
      expect(_field('Flasche (l)'), findsNothing);
      expect(_field('Arbeitsdruck (psi)'), findsOneWidget);
      expect(_text(tester, 'Arbeitsdruck (psi)'), '3000');

      await _enter(tester, 'Dauer', '47');
      await _enter(tester, 'Max. Tiefe', '60');
      await _enter(tester, 'Ø-Tiefe', '33');
      await _enter(tester, 'Flasche (cuft)', '80');
      await _enter(tester, 'Startdruck', '3000');
      await _enter(tester, 'Enddruck', '500');
      await _save(tester);

      final repo = DriftDiveRepository(db);
      final id = (await repo.listForDiver(eva)).single.id!;
      final tank = (await repo.findById(id))!.tanks.single;
      expect(tank.volumeL, closeTo(10.95206, 0.0001));
      router(tester).go(DiveDetailScreen.pathFor(id));
      await tester.pumpAndSettle();
      expect(find.text('80 cuft'), findsOneWidget);
    });
  });

  testWidgets('T77.4 imported without working pressure: litres everywhere', (
    tester,
  ) async {
    final (db, eva) = await _db();
    final dive = await seedDive(db, exampleDive(eva));
    await _open(tester, db, DiveDetailScreen.pathFor(dive.id!));
    expect(find.text('12 l'), findsOneWidget);

    router(tester).go(ManualDiveScreen.editPathFor(dive.id!));
    await tester.pumpAndSettle();
    expect(_text(tester, 'Flasche (l)'), '12');
    expect(_field('Flasche (cuft)'), findsNothing);
    expect(_field('Arbeitsdruck (psi)'), findsOneWidget);
    expect(_text(tester, 'Arbeitsdruck (psi)'), isEmpty);
    // T77.8: typed in, the dive shows cubic feet from then on.
    await _enter(tester, 'Arbeitsdruck (psi)', '3000');
    await _save(tester);
    expect(find.text('87.7 cuft'), findsNothing, reason: 'German: a comma');
    expect(find.text('87,7 cuft'), findsOneWidget);
  });

  testWidgets('T77.4 two tanks and the estimate note in cuft', (tester) async {
    final (db, eva) = await _db();
    final dive = await seedDive(
      db,
      exampleDive(eva, tanks: const [_al80, DiveTank(index: 1, volumeL: 7)]),
    );
    await _open(tester, db, DiveDetailScreen.pathFor(dive.id!));
    expect(find.textContaining('1 · 80 cuft'), findsOneWidget);
    expect(find.textContaining('2 · 7 l'), findsOneWidget);
    expect(find.textContaining('psi, 80 cuft)'), findsOneWidget);
  });

  testWidgets('T77.5 messages at the working pressure', (tester) async {
    await withClock(Clock.fixed(_now), () async {
      final (db, eva) = await _db();
      await _open(tester, db, ManualDiveScreen.newPath);
      await _enter(tester, 'Dauer', '47');
      await _enter(tester, 'Max. Tiefe', '60');
      await _enter(tester, 'Flasche (cuft)', '80');
      String? error(String label) =>
          tester.widget<TextField>(_field(label)).decoration!.errorText;

      await _enter(tester, 'Arbeitsdruck', '');
      await _save(tester);
      expect(error('Arbeitsdruck'), 'Bitte ausfüllen.');
      await _enter(tester, 'Arbeitsdruck', '0');
      expect(
        error('Arbeitsdruck'),
        'Arbeitsdruck muss zwischen 1 und 5.801 psi liegen.',
      );
      await _enter(tester, 'Arbeitsdruck', '300');
      expect(error('Arbeitsdruck'), isNull);
      expect(
        error('Flasche'),
        'Flaschengröße und Arbeitsdruck passen nicht zusammen.',
      );
      // Review N1.
      await _enter(tester, 'Flasche (cuft)', '0');
      expect(error('Flasche'), 'Die Flaschengröße muss größer als 0 sein.');
      expect(await DriftDiveRepository(db).listForDiver(eva), isEmpty);
    });
  });

  testWidgets('T77.6 metric: no field, the working pressure is kept', (
    tester,
  ) async {
    final (db, eva) = await _db(imperial: false);
    final dive = await seedDive(db, exampleDive(eva, tanks: const [_al80]));
    await _open(tester, db, ManualDiveScreen.editPathFor(dive.id!));
    expect(_field('Flasche (l)'), findsOneWidget);
    expect(_field('Arbeitsdruck'), findsNothing);
    await _enter(tester, 'Notizen', 'schön');
    await _save(tester);
    final saved = (await DriftDiveRepository(db).findById(dive.id!))!;
    expect(saved.notes, 'schön');
    expect(saved.tanks.single.workingPressureBar, 206.8427187);
  });

  testWidgets('T77.9 the suggested 3000 alone is no input', (tester) async {
    await withClock(Clock.fixed(_now), () async {
      final (db, eva) = await _db();
      await _open(tester, db, LogbookScreen.path);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(_text(tester, 'Arbeitsdruck'), '3000');
      // Review N2: changed without a size, it is not stored either.
      await _enter(tester, 'Arbeitsdruck', '3442');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await _enter(tester, 'Dauer', '47');
      await _enter(tester, 'Max. Tiefe', '60');
      await _save(tester);
      final repo = DriftDiveRepository(db);
      final id = (await repo.listForDiver(eva)).single.id!;
      expect((await repo.findById(id))!.tanks, isEmpty);
    });
  });

  group('T77.11 320 dp, 200 % text', () {
    for (final (language, size, working) in [
      ('de', 'Flasche (cuft)', 'Arbeitsdruck (psi)'),
      ('en', 'Tank (cuft)', 'Working pressure (psi)'),
      ('es', 'Botella (cuft)', 'Presión de trabajo (psi)'),
    ]) {
      testWidgets(language, (tester) async {
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        tester.platformDispatcher.localeTestValue = Locale(language);
        final loader = FontLoader('Manrope');
        for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
          loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
        }
        await loader.load();
        final (db, eva) = await _db();
        final dive = await seedDive(db, exampleDive(eva, tanks: const [_al80]));
        await pumpTestApp(
          tester,
          db: db,
          size: const Size(320, 6000),
          textScale: 2,
          location: ManualDiveScreen.editPathFor(dive.id!),
        );
        expect(tester.takeException(), isNull);
        for (final label in [size, working]) {
          expect(find.text(label), findsOneWidget);
          final text = tester.renderObject<RenderParagraph>(find.text(label));
          expect(text.didExceedMaxLines, isFalse, reason: '$label cut off');
          final right = text.localToGlobal(Offset(text.size.width, 0)).dx;
          expect(right, lessThanOrEqualTo(320), reason: label);
        }
      });
    }
  });
}
