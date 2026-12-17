// T78.5-T78.14, T78.16-T78.21: dive partners on the screens (ui-spec §5.3,
// §5.4, §5.11, §5.15, ADR 0011).
import 'package:clock/clock.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:divedown/domain/share/share_card.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/settings/partner_edit_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

const _tall = Size(400, 3000);
final _now = DateTime(2026, 11, 20, 12, 30);

const _anna = Partner(name: 'Anna');
const _ben = Partner(name: 'Ben');
const _omar = Partner(name: 'Omar', role: PartnerRole.guide);

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

final _name = _field('Name hinzufügen');

/// A chosen partner in the form.
Finder _chip(String text) => find.widgetWithText(InputChip, text);

/// A suggestion below the field.
Finder _row(String text) => find.widgetWithText(ListTile, text);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  expect(field, findsOneWidget);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<(AppDatabase, String)> _db() async {
  final db = newTestDatabase();
  addTearDown(db.close);
  return (db, (await seedActiveDiver(db, name: 'Eva')).id!);
}

/// A dive on this day of November.
Future<Dive> _dive(
  AppDatabase db,
  String diver,
  int day,
  List<Partner>? partners,
) => seedDive(
  db,
  exampleDive(
    diver,
    number: day,
    start: DateTime.utc(2026, 11, day, 10),
  ).copyWith(partners: partners),
);

Future<List<String>> _people(AppDatabase db) async =>
    [for (final r in await db.select(db.partners).get()) '${r.name} ${r.role}']
      ..sort();

Future<void> _delete(AppDatabase db, String name) => db.customStatement(
  "UPDATE partners SET deleted_at = 1 WHERE name = '$name'",
);

Future<void> _openNew(WidgetTester tester, AppDatabase db) => pumpTestApp(
  tester,
  db: db,
  size: _tall,
  location: ManualDiveScreen.newPath,
);

Future<void> _openEdit(WidgetTester tester, AppDatabase db, Dive dive) =>
    pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: ManualDiveScreen.editPathFor(dive.id!),
    );

Future<void> _fillRequired(WidgetTester tester) async {
  await _type(tester, _field('Dauer'), '47');
  await _type(tester, _field('Max. Tiefe'), '18');
}

void main() {
  group('form', () {
    testWidgets('T78.6, T78.19 new buddy, new guide and a known one', (
      tester,
    ) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, eva) = await _db();
        await _dive(db, eva, 1, const [_ben]);
        await _openNew(tester, db);
        await _fillRequired(tester);

        await _type(tester, _name, 'Anna');
        await _tap(tester, _row('‚Anna‘ als Buddy anlegen'));
        expect(_chip('Anna'), findsOneWidget);
        expect(tester.widget<TextField>(_name).controller!.text, isEmpty);

        await _type(tester, _name, 'Omar');
        await _tap(tester, _row('‚Omar‘ als Guide anlegen'));
        expect(_chip('Omar · Guide'), findsOneWidget);

        await _tap(tester, _name);
        await _tap(tester, _row('Ben'));
        expect(await _people(db), ['Ben buddy'], reason: 'not yet stored');

        await _tap(tester, find.text('Speichern'));
        expect(await _people(db), ['Anna buddy', 'Ben buddy', 'Omar guide']);

        final repo = DriftDiveRepository(db);
        final id = (await repo.listForDiver(eva)).first.id!;
        router(tester).go(DiveDetailScreen.pathFor(id));
        await tester.pumpAndSettle();
        expect(find.text('TAUCHPARTNER'), findsOneWidget);
        // Guides first, then buddies by name.
        final order = [
          for (final t in ['Omar · Guide', 'Anna', 'Ben'])
            tester.getTopLeft(find.text(t)),
        ];
        bool before(Offset a, Offset b) =>
            a.dy < b.dy || (a.dy == b.dy && a.dx < b.dx);
        expect(before(order[0], order[1]), isTrue);
        expect(before(order[1], order[2]), isTrue);
      });
    });

    testWidgets('T78.7 discarded: nobody is stored', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, _) = await _db();
        await pumpTestApp(tester, db: db, size: _tall);
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        await _type(tester, _name, 'Anna');
        await _tap(tester, _row('‚Anna‘ als Buddy anlegen'));
        await _tap(tester, find.byType(BackButton));
        await _tap(tester, find.text('Verwerfen'));
        expect(await _people(db), isEmpty);
      });
    });

    testWidgets('T78.7, T78.14 a failed save keeps the input; the log does '
        'not name anyone; the second try stores Anna once', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, _) = await _db();
        final log = MemoryDiagnosticLog();
        await pumpTestApp(
          tester,
          db: db,
          size: _tall,
          location: ManualDiveScreen.newPath,
          diagnosticLog: log,
        );
        await _fillRequired(tester);
        await _type(tester, _name, 'Anna');
        await _tap(tester, _row('‚Anna‘ als Buddy anlegen'));
        await db.customStatement(
          // On the table with the names: they are in the error text then.
          'CREATE TRIGGER broken BEFORE INSERT ON partners '
          "BEGIN SELECT RAISE(ABORT, 'disk I/O error'); END",
        );
        await _tap(tester, find.text('Speichern'));
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(log.stored, isNotEmpty);
        expect(log.stored.join('\n'), isNot(contains('Anna')));
        await _tap(tester, find.text('OK'));
        expect(_chip('Anna'), findsOneWidget);

        await db.customStatement('DROP TRIGGER broken');
        await _tap(tester, find.text('Speichern'));
        expect(await _people(db), ['Anna buddy']);
      });
    });

    testWidgets('T78.8 a typed name is not lost on saving', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, eva) = await _db();
        await _dive(db, eva, 1, const [_omar]);
        await _openNew(tester, db);
        await _fillRequired(tester);
        await _type(tester, _name, 'Anna');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(_chip('Anna'), findsOneWidget);
        // Not confirmed at all; a known name keeps its role.
        await _type(tester, _name, 'omar');
        await _tap(tester, find.text('Speichern'));
        expect(await _people(db), ['Anna buddy', 'Omar guide']);
        final repo = DriftDiveRepository(db);
        final newest = (await repo.listForDiver(eva)).first;
        expect([
          for (final x in (await repo.findById(newest.id!))!.partners!) x.name,
        ], unorderedEquals(['Anna', 'Omar']));
      });
    });

    testWidgets('T78.9 the five most recent, then what matches', (
      tester,
    ) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, eva) = await _db();
        const all = ['Dana', 'Hanna', 'Cem', 'Finn', 'Ida', 'Jan', 'Kai'];
        for (final (i, n) in all.indexed) {
          await _dive(db, eva, i + 1, [Partner(name: n)]);
        }
        await _openNew(tester, db);
        expect(_name, findsOneWidget);
        expect(_row('Kai'), findsNothing);
        await _tap(tester, _name);
        for (final n in ['Kai', 'Jan', 'Ida', 'Finn', 'Cem']) {
          expect(_row(n), findsOneWidget, reason: n);
        }
        expect(_row('Hanna'), findsNothing);

        await _tap(tester, _row('Kai'));
        await _tap(tester, _name);
        expect(_row('Kai'), findsNothing, reason: 'already chosen');
        expect(_row('Hanna'), findsOneWidget);

        await _type(tester, _name, 'AN');
        for (final n in ['Dana', 'Hanna', 'Jan']) {
          expect(_row(n), findsOneWidget, reason: n);
        }
        expect(_row('Ida'), findsNothing);
      });
    });

    testWidgets('T78.10, T78.18 taking Anna off, with a spoken button', (
      tester,
    ) async {
      final (db, eva) = await _db();
      final dive = await _dive(db, eva, 1, const [_anna, _omar]);
      await _openEdit(tester, db, dive);
      expect(_chip('Omar · Guide'), findsOneWidget);
      expect(find.byTooltip('Omar, Guide, entfernen'), findsOneWidget);
      await _tap(tester, find.byTooltip('Anna, Buddy, entfernen'));
      expect(_chip('Anna'), findsNothing);
      await _tap(tester, find.text('Speichern'));
      final saved = (await DriftDiveRepository(db).findById(dive.id!))!;
      expect(saved.partners!.single.name, 'Omar');
    });

    testWidgets('T78.12 a deleted partner stays on the dive', (tester) async {
      final (db, eva) = await _db();
      final dive = await _dive(db, eva, 1, const [_ben]);
      await _delete(db, 'Ben');
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: DiveDetailScreen.pathFor(dive.id!),
      );
      expect(find.text('Ben'), findsOneWidget);
      expect(find.text('(gelöscht)'), findsOneWidget);

      router(tester).go(ManualDiveScreen.editPathFor(dive.id!));
      await tester.pumpAndSettle();
      expect(_chip('(gelöscht)'), findsOneWidget);
      await _tap(tester, find.byTooltip('Ben, Buddy, entfernen'));
      await _tap(tester, _name);
      expect(_row('Ben'), findsNothing, reason: 'not suggested');
    });

    testWidgets('T78.21 a known guide is not offered as new', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final (db, eva) = await _db();
        await _dive(db, eva, 1, const [_omar]);
        await _openNew(tester, db);
        await _type(tester, _name, 'omar');
        expect(_row('Omar · Guide'), findsOneWidget);
        expect(find.textContaining('‚omar‘'), findsNothing);
        // Only part of the name: both, the known one and new ones.
        await _type(tester, _name, 'oma');
        expect(_row('Omar · Guide'), findsOneWidget);
        expect(_row('‚oma‘ als Buddy anlegen'), findsOneWidget);
      });
    });
  });

  testWidgets('T78.18 each suggestion is a button of its own', (tester) async {
    final semantics = tester.ensureSemantics();
    final (db, eva) = await _db();
    await _dive(db, eva, 1, const [_anna, _omar]);
    await _openNew(tester, db);
    await _tap(tester, _name);
    for (final label in ['Anna', 'Omar · Guide']) {
      expect(
        tester.getSemantics(_row(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
    }
    semantics.dispose();
  });

  testWidgets('T78.9 the first suggestions are above the keyboard and stay '
      'when dragging hides it', (tester) async {
    final (db, eva) = await _db();
    await _dive(db, eva, 1, const [
      Partner(name: 'Anna'),
      Partner(name: 'Annika'),
      Partner(name: 'Hanna'),
      Partner(name: 'Joanna'),
    ]);
    const size = Size(360, 640);
    await pumpTestApp(
      tester,
      db: db,
      size: size,
      location: ManualDiveScreen.newPath,
    );
    await tester.scrollUntilVisible(
      _name,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.showKeyboard(_name);
    await tester.pumpAndSettle();
    expect(tester.getRect(_name).top, greaterThan(0));
    expect(tester.getRect(_row('Annika')).bottom, lessThan(640 - 280));

    await tester.enterText(_name, 'Ann');
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -120));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    // Tapped where it lies, without scrolling to it first.
    await tester.tap(_row('‚Ann‘ als Guide anlegen'));
    await tester.pumpAndSettle();
    expect(_chip('Ann · Guide'), findsOneWidget);
  });

  testWidgets('T78.9 the recent ones stay when dragging hides the keyboard, '
      'until another field is used', (tester) async {
    final (db, eva) = await _db();
    await _dive(db, eva, 1, const [_anna, _ben]);
    // Small enough to scroll.
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(360, 640),
      location: ManualDiveScreen.newPath,
    );
    await tester.scrollUntilVisible(
      _name,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, _name);
    await tester.drag(find.byType(ListView).first, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_name).focusNode!.hasFocus, isFalse);
    expect(_row('Ben'), findsOneWidget);
    final lead = _field('Blei');
    await tester.scrollUntilVisible(
      lead,
      -100,
      scrollable: find.byType(Scrollable).first,
    );
    await _tap(tester, lead);
    await tester.scrollUntilVisible(
      _name,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(_row('Ben'), findsNothing);
  });

  testWidgets('T78.10 the ✕ can be hit on 48 dp', (tester) async {
    final (db, eva) = await _db();
    final dive = await _dive(db, eva, 1, const [Partner(name: 'Annabella')]);
    await _openEdit(tester, db, dive);
    final chip = tester.getRect(_chip('Annabella'));
    await tester.tapAt(Offset(chip.right - 47, chip.center.dy));
    await tester.pumpAndSettle();
    expect(_chip('Annabella'), findsNothing);
  });

  testWidgets('T78.13 a deleted partner is marked in the statistics', (
    tester,
  ) async {
    final (db, eva) = await _db();
    await _dive(db, eva, 1, const [_omar]);
    await _delete(db, 'Omar');
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: StatisticsScreen.path,
    );
    expect(find.text('Omar · Guide (gelöscht)'), findsOneWidget);
  });

  testWidgets('T78.6 without partners the detail has no section', (
    tester,
  ) async {
    // Guard: green before T78, too.
    final (db, eva) = await _db();
    final dive = await _dive(db, eva, 1, const []);
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: DiveDetailScreen.pathFor(dive.id!),
    );
    expect(find.text('TAUCHPARTNER'), findsNothing);
  });

  group('T78.13 statistics', () {
    testWidgets('the most frequent, guides marked', (tester) async {
      final (db, eva) = await _db();
      for (var day = 1; day <= 3; day++) {
        await _dive(db, eva, day, [_anna, if (day > 1) _omar]);
      }
      await _dive(db, eva, 4, null);
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: StatisticsScreen.path,
      );
      expect(find.text('TAUCHPARTNER'), findsOneWidget);
      expect(find.text('Anna'), findsOneWidget);
      expect(find.text('3×'), findsOneWidget);
      expect(find.text('Omar · Guide'), findsOneWidget);
      expect(find.text('2×'), findsOneWidget);
    });

    testWidgets('no section without partners', (tester) async {
      // Guard: green before T78, too.
      final (db, eva) = await _db();
      await _dive(db, eva, 1, null);
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: StatisticsScreen.path,
      );
      expect(find.text('TAUCHPARTNER'), findsNothing);
    });
  });

  test('T78.14 nobody is on the share card', () {
    // Guard: green before T78, too.
    final card = shareCardContent(
      exampleDive('d').copyWith(partners: const [_anna, _omar]),
    );
    final texts = card.texts.join('\n');
    expect(texts, isNot(contains('Anna')));
    expect(texts, isNot(contains('Omar')));
  });

  group('T78.16 settings', () {
    Future<void> open(WidgetTester tester, AppDatabase db) =>
        pumpTestApp(tester, db: db, size: _tall, location: SettingsScreen.path);

    testWidgets('empty: where partners come from', (tester) async {
      final (db, _) = await _db();
      await open(tester, db);
      expect(find.text('TAUCHPARTNER'), findsOneWidget);
      expect(
        find.text('Noch keine Tauchpartner. Du legst sie beim Tauchgang an.'),
        findsOneWidget,
      );
    });

    testWidgets('name and role can be changed', (tester) async {
      final (db, eva) = await _db();
      await _dive(db, eva, 1, const [_omar]);
      await open(tester, db);
      expect(
        find.descendant(of: _row('Omar'), matching: find.text('Guide')),
        findsOneWidget,
      );
      await _tap(tester, _row('Omar'));
      expect(find.text('Tauchpartner bearbeiten'), findsOneWidget);
      await _type(tester, _field('Name'), 'Omar K.');
      await _tap(tester, find.text('Buddy'));
      await _tap(tester, find.text('Speichern'));
      expect(await _people(db), ['Omar K. buddy']);
      expect(
        find.descendant(of: _row('Omar K.'), matching: find.text('Buddy')),
        findsOneWidget,
      );
    });

    testWidgets('T78.5 empty and taken names are refused', (tester) async {
      final (db, eva) = await _db();
      await _dive(db, eva, 1, const [_anna, _ben]);
      await open(tester, db);
      await _tap(tester, _row('Ben'));
      await _type(tester, _field('Name'), '  ');
      await _tap(tester, find.text('Speichern'));
      expect(find.text('Bitte einen Namen eingeben.'), findsOneWidget);
      await _type(tester, _field('Name'), 'anna');
      await _tap(tester, find.text('Speichern'));
      expect(find.text('Diesen Tauchpartner gibt es schon.'), findsOneWidget);
      expect(await _people(db), ['Anna buddy', 'Ben buddy']);
    });

    testWidgets('deleting asks first', (tester) async {
      final (db, eva) = await _db();
      await _dive(db, eva, 1, const [_anna]);
      await open(tester, db);
      await _tap(tester, _row('Anna'));
      await _tap(tester, find.byType(PopupMenuButton<String>));
      await _tap(tester, find.text('Löschen'));
      expect(
        find.text(
          'Anna löschen? Bei bisherigen Tauchgängen bleibt der Name stehen.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.widgetWithText(FilledButton, 'Löschen'));
      expect(_row('Anna'), findsNothing);
      expect((await db.select(db.partners).getSingle()).deletedAt, isNotNull);
    });
  });

  group('T78.17 320 dp, 200 % text', () {
    const long = 'Maximiliane-Alexandra von Hohenstein-Waldburg zu Seeheim-Süd';
    for (final (language, guide) in [
      ('de', 'Guide'),
      ('en', 'Guide'),
      ('es', 'Guía'),
    ]) {
      for (final screen in [
        'form',
        'detail',
        'settings',
        'edit',
        'statistics',
      ]) {
        testWidgets('$language $screen', (tester) async {
          expect(long.length, Partner.maxNameLength);
          tester.platformDispatcher.localesTestValue = [Locale(language)];
          tester.platformDispatcher.localeTestValue = Locale(language);
          final loader = FontLoader('Manrope');
          for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
            loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
          }
          await loader.load();
          final (db, eva) = await _db();
          final dive = await _dive(db, eva, 1, const [
            Partner(name: long, role: PartnerRole.guide),
          ]);
          await pumpTestApp(
            tester,
            db: db,
            size: const Size(320, 6000),
            textScale: 2,
            location: switch (screen) {
              'form' => ManualDiveScreen.editPathFor(dive.id!),
              'detail' => DiveDetailScreen.pathFor(dive.id!),
              'settings' => SettingsScreen.path,
              'edit' => PartnerEditScreen.pathFor(
                (await db.select(db.partners).getSingle()).id,
              ),
              _ => StatisticsScreen.path,
            },
          );
          expect(tester.takeException(), isNull);
          // The name sits in a text field there, which scrolls.
          if (screen == 'edit') {
            expect(find.text(long), findsOneWidget);
            expect(find.text(guide), findsOneWidget);
            return;
          }
          final name = find.textContaining(long);
          expect(name, findsOneWidget);
          expect(find.textContaining(guide), findsWidgets);
          // The whole name, inside the display.
          final text = tester.renderObject<RenderBox>(
            find.descendant(
              of: name,
              matching: find.byType(RichText),
              matchRoot: true,
            ),
          );
          final right = text.localToGlobal(Offset(text.size.width, 0)).dx;
          expect(right, lessThanOrEqualTo(320));
          expect(
            (text as dynamic).didExceedMaxLines,
            isFalse,
            reason: 'cut off',
          );
        });
      }
    }
  });
}
