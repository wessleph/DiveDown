// T80: three tabs, „+“ in the logbook with the sheet to add dives, settings
// behind the gear in the profile (ui-spec §2, §5.2, §5.5, §5.11).
import 'package:divedown/app/providers.dart';
import 'package:divedown/app/theme.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/features/import/dive_computer_screen.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/profile/profile_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

Future<AppDatabase> _open(
  WidgetTester tester, {
  bool dive = true,
  Size size = const Size(400, 800),
  double textScale = 1,
  String? location,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  if (dive) await seedDive(db, exampleDive(anna.id!));
  await pumpTestApp(
    tester,
    db: db,
    size: size,
    textScale: textScale,
    location: location,
  );
  return db;
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

final _add = find.byTooltip('Tauchgang hinzufügen');

void main() {
  testWidgets('T80.1 the tab bar has logbook, statistics and profile', (
    tester,
  ) async {
    await _open(tester);

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(
      [for (final d in bar.destinations.cast<NavigationDestination>()) d.label],
      ['Logbuch', 'Statistik', 'Profil'],
    );

    await _tap(tester, _tab('Statistik'));
    expect(currentLocation(tester), StatisticsScreen.path);
    expect(find.widgetWithText(AppBar, 'Statistik'), findsOneWidget);
  });

  testWidgets('T80.2 „+“ opens the sheet; nothing covers the list', (
    tester,
  ) async {
    await _open(tester);

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Manuell eintragen'), findsNothing);
    final accent = buildLightTheme().extension<DiveColors>()!.accent;
    final button = tester.widget<IconButton>(
      find.ancestor(of: find.byIcon(Icons.add), matching: _isIconButton),
    );
    expect(button.style!.backgroundColor!.resolve({}), accent);

    await _tap(tester, _add);
    expect(currentLocation(tester), ImportScreen.path);
    expect(find.text('Tauchgang hinzufügen'), findsOneWidget);
    expect(find.text('Tauchcomputer'), findsOneWidget);
    expect(find.text('FIT-Datei'), findsOneWidget);
    expect(find.text('Manuell eintragen'), findsOneWidget);
    // Below all sources.
    expect(
      tester.getTopLeft(find.text('Manuell eintragen')).dy,
      greaterThan(tester.getBottomLeft(find.text('FIT-Datei')).dy),
    );
  });

  testWidgets('T80.3 „Manuell eintragen“ opens the form, back the logbook', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, _add);
    await _tap(tester, find.text('Manuell eintragen'));
    expect(currentLocation(tester), ManualDiveScreen.newPath);

    await _tap(tester, find.byType(BackButton));
    expect(currentLocation(tester), LogbookScreen.path);
    expect(find.text('Tauchcomputer'), findsNothing);
  });

  testWidgets('T80.4 back from a source shows the sheet, a tap beside it '
      'closes it', (tester) async {
    await _open(tester);
    await _tap(tester, _add);
    router(tester).go(DiveComputerScreen.path);
    await tester.pumpAndSettle();
    expect(find.byType(DiveComputerScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await _tap(tester, find.byType(BackButton));
    expect(currentLocation(tester), ImportScreen.path);
    expect(find.text('Per Bluetooth übertragen'), findsOneWidget);

    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(currentLocation(tester), LogbookScreen.path);
    expect(find.text('Per Bluetooth übertragen'), findsNothing);

    // And it opens again; pulled down, it closes too.
    await _tap(tester, _add);
    expect(find.text('Per Bluetooth übertragen'), findsOneWidget);
    await tester.fling(
      find.text('Tauchgang hinzufügen'),
      const Offset(0, 500),
      2000,
    );
    await tester.pumpAndSettle();
    expect(currentLocation(tester), LogbookScreen.path);
  });

  testWidgets('T80.5 the gear in the profile opens the settings', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, _tab('Profil'));
    await _tap(tester, find.byTooltip('Einstellungen'));
    expect(currentLocation(tester), SettingsScreen.path);
    expect(find.widgetWithText(AppBar, 'Einstellungen'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    await _tap(tester, find.byType(BackButton));
    expect(currentLocation(tester), ProfileScreen.path);
  });

  testWidgets('T80.6 no device yet: „Tauchcomputer verbinden“, back to the '
      'settings', (tester) async {
    await _open(tester, location: SettingsScreen.path);
    expect(find.text('Noch kein Tauchcomputer verbunden.'), findsOneWidget);

    await _tap(tester, find.text('Tauchcomputer verbinden'));
    expect(find.byType(DiveComputerScreen), findsOneWidget);

    await _tap(tester, find.byType(BackButton));
    expect(currentLocation(tester), SettingsScreen.path);
    expect(find.text('Tauchcomputer verbinden'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 1.0),
    (const Size(320, 568), 2.0),
    (const Size(852, 393), 1.0),
  ]) {
    testWidgets('T80.7 sheet on ${size.width}×${size.height}, text $scale: '
        'all can be reached', (tester) async {
      await _open(tester, size: size, textScale: scale);
      await tester.tap(_add);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await _tap(tester, find.text('Manuell eintragen'));
      expect(currentLocation(tester), ManualDiveScreen.newPath);
    });
  }

  testWidgets('T80.8 the sheet meets tap targets and contrast', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await _tap(tester, _add);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });

  testWidgets('T80.9 statistics: figures, then the records on a card', (
    tester,
  ) async {
    await _open(
      tester,
      size: const Size(400, 2000),
      location: StatisticsScreen.path,
    );
    expect(find.text('Tauchgang'), findsOneWidget);
    expect(find.text('unter Wasser'), findsOneWidget);
    expect(find.text('REKORDE'), findsOneWidget);
    for (final record in [
      'Tiefster Tauchgang',
      'Längster Tauchgang',
      'Kältestes Wasser',
    ]) {
      expect(
        find.ancestor(of: find.text(record), matching: find.byType(Card)),
        findsOneWidget,
      );
    }
  });

  for (final (width, scale) in [
    (320.0, 1.0),
    (320.0, 1.3),
    (320.0, 2.0),
    (393.0, 1.0),
    (393.0, 1.3),
  ]) {
    testWidgets('T80.10 statistics on $width dp, text $scale: no word is '
        'broken', (tester) async {
      final font = FontLoader('Manrope');
      for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
        font.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
      }
      await font.load();
      for (final language in ['de', 'en', 'es']) {
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        final db = newTestDatabase();
        final anna = await seedActiveDiver(db);
        for (var i = 1; i <= 2; i++) {
          await seedDive(
            db,
            exampleDive(anna.id!, start: DateTime.utc(2026, 11, i, 10)),
          );
        }
        await pumpTestApp(
          tester,
          db: db,
          size: Size(width, 3000),
          textScale: scale,
          location: StatisticsScreen.path,
          overrides: [
            visitedCountriesProvider.overrideWith((ref) async => {'EG', 'CH'}),
          ],
        );
        final paragraphs = tester.renderObjectList<RenderParagraph>(
          find.descendant(
            of: find.byType(StatisticsScreen),
            matching: find.byType(RichText),
          ),
        );
        for (final p in paragraphs) {
          expect(
            p.getMinIntrinsicWidth(double.infinity),
            lessThanOrEqualTo(p.size.width + 0.5),
            reason: '$language: ${p.text.toPlainText()}',
          );
        }
        await tester.pumpWidget(const SizedBox());
        await db.close();
      }
    });
  }
}

final _isIconButton = find.byWidgetPredicate((w) => w is IconButton);
