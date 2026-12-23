// T69.1-T69.21, T70.1-T70.6: the tour after the first start (ui-spec §5.17).
import 'dart:convert';
import 'dart:io';

import 'package:divedown/app/app.dart';
import 'package:divedown/app/providers.dart';
import 'package:divedown/app/theme.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/domain/import/health_import.dart';
import 'package:divedown/domain/settings/app_settings.dart';
import 'package:divedown/features/import/fit_import_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_file_import.dart';
import '../../support/test_app.dart';

const _tourPath = '/tour';

typedef _Page = ({String title, List<(String, String)> points});

/// The approved texts (ui-spec §5.17), without Apple Health.
const List<_Page> _pages = [
  (
    title: 'Tauchgänge eintragen',
    points: [
      (
        'Tauchcomputer',
        'Tippe im Logbuch oben rechts auf das Plus und übertrage deine '
            'Tauchgänge per Bluetooth.',
      ),
      ('FIT-Datei', 'Importiere Dateien aus der Suunto-App oder von Garmin.'),
      (
        'Von Hand',
        'Tippe im Logbuch oben rechts auf das Plus und dann auf ‚Manuell '
            'eintragen‘.',
      ),
    ],
  ),
  (
    title: 'Logbuch und Statistik',
    points: [
      (
        'Logbuch',
        'Hier stehen alle deine Tauchgänge, der neueste oben. Tippe auf einen '
            'Tauchgang, um alle Angaben zu sehen und vor oder zurück zu '
            'blättern.',
      ),
      (
        'Suche und Filter',
        'Suche nach Tauchplatz, Notizen oder Tauchpartner und filtere nach '
            'Jahr, Tauchgangsart oder Bewertung.',
      ),
      (
        'Statistik und Weltkarte',
        'Unter ‚Statistik‘ siehst du deine Offline-Weltkarte, Rekorde, Jahre '
            'und Tauchplätze.',
      ),
    ],
  ),
  (
    title: 'Dein Tauchprofil',
    points: [
      (
        'Werte',
        'Tippe auf die Kurve, um Tiefe und andere Werte zu diesem Zeitpunkt '
            'zu sehen.',
      ),
      (
        'Ebenen',
        'Blende Temperatur, Flaschendruck, Luftverbrauch oder Puls ein, wenn '
            'es diese Werte gibt.',
      ),
      (
        'Vollbild',
        'Tippe auf ‚Vollbild‘. Mit zwei Fingern vergrößerst du die Kurve.',
      ),
    ],
  ),
  (
    title: 'Tauchgang teilen',
    points: [
      (
        'Bild erstellen',
        'Öffne einen Tauchgang und tippe oben auf das Teilen-Symbol.',
      ),
      (
        'Eigenes Foto',
        'Wähle ein Foto als Hintergrund und schiebe die Karte mit den '
            'Tauchangaben an die richtige Stelle.',
      ),
      ('Teilen', 'Du entscheidest, mit welcher App du das Bild verschickst.'),
    ],
  ),
  (
    title: 'Profil, Ausrüstung und Scheine',
    points: [
      ('Ausrüstung', 'Trage deine Ausrüstung unter ‚Profil‘ ein.'),
      (
        'Standard',
        'Teile mit ‚Standard‘ kommen automatisch in neue Tauchgänge.',
      ),
      (
        'Blei',
        'Trage dein Blei beim Tauchgang ein. Beim nächsten Mal am selben '
            'Platz siehst du, wie viel es war.',
      ),
      (
        'Tauchpartner',
        'Trage beim Tauchgang ein, wer dabei war. Neue Personen legst du '
            'dort als Buddy oder Guide an.',
      ),
      (
        'Tauchscheine',
        'Speichere deine Brevets samt Kartenbild (z. B. aus der PADI-App) und '
            'Nummer offline unter ‚Profil‘ bei TAUCHSCHEINE.',
      ),
    ],
  ),
  (
    title: 'Sichern, Export und Hilfe',
    points: [
      (
        'Sichern',
        'Deine Daten liegen nur auf diesem Gerät. Tippe in den Einstellungen '
            '(Zahnrad unter ‚Profil‘) regelmäßig auf ‚Logbuch sichern‘.',
      ),
      (
        'Wiederherstellen',
        'Mit ‚Logbuch wiederherstellen‘ holst du eine Sicherung zurück, auch '
            'auf einem neuen Handy.',
      ),
      (
        'Exportieren',
        'Mit ‚Logbuch exportieren‘ teilst du dein Logbuch als CSV-Tabelle '
            'oder im offenen UDDF-Format inkl. Tiefenprofilen.',
      ),
      (
        'Hilfe',
        'In den Einstellungen unter HILFE kannst du einen Fehler melden, eine '
            'Verbesserung vorschlagen oder diesen Rundgang noch einmal '
            'ansehen.',
      ),
    ],
  ),
];

const _healthText =
    'Importiere Tauchgänge deiner Apple Watch. Benötigt iOS 17 oder neuer.';
const _profileIntro =
    'Bei Tauchgängen mit aufgezeichneten Messwerten kannst du mehr sehen:';
const _profileNote = 'Alle Werte sind nur zur Anzeige.';

/// Like Android 14 and later at 200 %: large text grows less.
class _AndroidScaler extends TextScaler {
  const _AndroidScaler();

  @override
  double scale(double fontSize) =>
      fontSize <= 12 ? fontSize * 2 : 24 + (fontSize - 12) * 0.8;

  @override
  double get textScaleFactor => 2;
}

/// Takes a while to say who the diver is.
class _SlowSettings extends DriftAppSettings {
  _SlowSettings(super.db);

  @override
  Future<String?> activeDiverId() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return super.activeDiverId();
  }
}

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _next(WidgetTester tester) => _tap(tester, 'Weiter');

Future<void> _createDiver(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), 'Anna');
  await tester.pump();
  await _tap(tester, 'Los geht’s');
}

/// First start up to the tour.
Future<AppDatabase> _firstStart(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  await pumpTestApp(tester, db: db, overrides: overrides);
  await _createDiver(tester);
  _expectPage(tester, 1);
  return db;
}

/// The tour from the settings, with one dive in the logbook.
Future<AppDatabase> _fromSettings(WidgetTester tester) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  await seedDive(db, exampleDive(anna.id!));
  await pumpTestApp(tester, db: db, location: SettingsScreen.path);
  await _openAgain(tester);
  return db;
}

Future<void> _openAgain(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Fehler melden'),
    100,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  expect(find.text('Rundgang ansehen'), findsOneWidget);
  await tester.ensureVisible(find.text('Rundgang ansehen'));
  await tester.pumpAndSettle();
  await _tap(tester, 'Rundgang ansehen');
  _expectPage(tester, 1);
}

/// Exactly page [n] (from 1) is on screen.
void _expectPage(WidgetTester tester, int n) {
  // Not [currentLocation]: from the settings the tour is pushed, and the uri
  // stays that of the page below.
  expect(
    router(tester).routerDelegate.currentConfiguration.last.matchedLocation,
    _tourPath,
  );
  for (final (i, page) in _pages.indexed) {
    expect(
      find.text(page.title).hitTestable(),
      i == n - 1 ? findsOneWidget : findsNothing,
      reason: 'page $n, title „${page.title}“',
    );
  }
  expect(find.text('$n von 6'), findsOneWidget);
}

/// Back in the settings, with the tour gone.
void _expectSettings(WidgetTester tester) {
  expect(currentLocation(tester), SettingsScreen.path);
  expect(find.textContaining('von 6'), findsNothing);
  expect(find.byType(NavigationBar), findsOneWidget);
}

void _expectLogbook(WidgetTester tester) {
  expect(find.textContaining('von 6'), findsNothing);
  expect(currentLocation(tester), LogbookScreen.path);
  expect(find.byType(NavigationBar), findsOneWidget);
}

Finder _button(String text) => find
    .ancestor(
      of: find.text(text),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    )
    .first;

void main() {
  testWidgets('T69.1 „Los geht’s“ opens the tour, the diver is saved', (
    tester,
  ) async {
    final db = await _firstStart(tester);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Überspringen'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);
    final diver = (await DriftDiverRepository(db).list()).single;
    expect(diver.name, 'Anna');
    expect(await DriftAppSettings(db).activeDiverId(), diver.id);
  });

  testWidgets('T69.2 six pages in order, then the empty logbook', (
    tester,
  ) async {
    await _firstStart(tester);

    for (final (i, page) in _pages.indexed) {
      _expectPage(tester, i + 1);
      var y = tester.getTopLeft(find.text(page.title)).dy;
      for (final (keyword, sentence) in page.points) {
        expect(find.text(keyword), findsOneWidget);
        expect(find.text(sentence), findsOneWidget);
        final top = tester.getTopLeft(find.text(sentence)).dy;
        expect(top, greaterThan(y), reason: 'order');
        y = top;
      }
      expect(find.text(_profileIntro), i == 2 ? findsOneWidget : findsNothing);
      expect(find.text(_profileNote), i == 2 ? findsOneWidget : findsNothing);
      final last = i == 5;
      expect(find.text('Weiter'), last ? findsNothing : findsOneWidget);
      await _tap(tester, last ? 'Fertig' : 'Weiter');
    }
    _expectLogbook(tester);
    expect(find.text('Noch keine Tauchgänge'), findsOneWidget);
  });

  for (var n = 1; n <= 5; n++) {
    testWidgets('T69.3 „Überspringen“ on page $n', (tester) async {
      await _firstStart(tester);
      for (var i = 1; i < n; i++) {
        await _next(tester);
      }
      _expectPage(tester, n);
      await _tap(tester, 'Überspringen');
      _expectLogbook(tester);
    });
  }

  testWidgets('T69.3 nothing to skip on page 6', (tester) async {
    await _firstStart(tester);
    for (var i = 1; i < 6; i++) {
      await _next(tester);
    }
    _expectPage(tester, 6);
    expect(find.text('Überspringen'), findsNothing);
    expect(find.text('Schließen'), findsNothing);
  });

  testWidgets('T69.4 swiping and „Zurück“', (tester) async {
    await _firstStart(tester);
    expect(find.byTooltip('Zurück'), findsNothing);

    Future<void> swipe(double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1000);
      await tester.pumpAndSettle();
    }

    await swipe(-300);
    _expectPage(tester, 2);
    await swipe(-300);
    _expectPage(tester, 3);
    await swipe(300);
    _expectPage(tester, 2);
    await tester.tap(find.byTooltip('Zurück'));
    await tester.pumpAndSettle();
    _expectPage(tester, 1);
    expect(find.byTooltip('Zurück'), findsNothing);
  });

  testWidgets('T69.5 the back key of Android', (tester) async {
    await _firstStart(tester);
    await _next(tester);
    await _next(tester);
    _expectPage(tester, 3);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectPage(tester, 2);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectPage(tester, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectLogbook(tester);
  });

  for (final skip in [true, false]) {
    testWidgets('T69.6 not again after the next start '
        '(${skip ? 'skipped' : 'app closed'} on page 2)', (tester) async {
      final db = await _firstStart(tester);
      await _next(tester);
      if (skip) await _tap(tester, 'Überspringen');
      await tester.pumpWidget(const SizedBox());
      await pumpTestApp(tester, db: db);

      _expectLogbook(tester);
    });
  }

  testWidgets('T69.7 no tour for those who already have a logbook', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    final anna = await seedActiveDiver(db, firstDiveNumber: 42);
    await seedDive(db, exampleDive(anna.id!));
    await pumpTestApp(tester, db: db);

    _expectLogbook(tester);
    expect(find.text('#42'), findsOneWidget);
  });

  testWidgets('T69.8 settings: first line of HILFE, with „Schließen“', (
    tester,
  ) async {
    await _fromSettings(tester);
    expect(find.text('Schließen'), findsOneWidget);
    expect(find.text('Überspringen'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);

    await _tap(tester, 'Schließen');
    expect(
      tester.getTopLeft(find.text('Rundgang ansehen')).dy,
      lessThan(tester.getTopLeft(find.text('Fehler melden')).dy),
    );
  });

  testWidgets('T69.9 settings: every way out leads back', (tester) async {
    final db = await _fromSettings(tester);
    await _tap(tester, 'Schließen');
    _expectSettings(tester);

    await _openAgain(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectSettings(tester);

    await _openAgain(tester);
    for (var i = 1; i < 6; i++) {
      await _next(tester);
    }
    await _tap(tester, 'Fertig');
    _expectSettings(tester);

    expect((await DriftDiverRepository(db).list()).single.name, 'Anna');
    expect(await db.select(db.dives).get(), hasLength(1));
  });

  for (final (platform, availability, shown) in [
    (TargetPlatform.android, HealthAvailability.available, false),
    (TargetPlatform.iOS, HealthAvailability.available, true),
    (TargetPlatform.iOS, HealthAvailability.needsNewerIos, true),
    (TargetPlatform.iOS, HealthAvailability.unavailable, false),
  ]) {
    testWidgets('T69.10 Apple Health: ${platform.name}, ${availability.name}', (
      tester,
    ) async {
      await _firstStart(
        tester,
        overrides: [
          healthAvailabilityProvider.overrideWith((ref) async => availability),
        ],
      );
      final found = shown ? findsOneWidget : findsNothing;
      expect(find.text('Apple Health'), found);
      expect(find.text(_healthText), found);
      // T82.1: by hand comes last, as in the sheet behind the plus.
      final manual = tester.getTopLeft(find.text('Von Hand')).dy;
      for (final other in [
        'Tauchcomputer',
        'FIT-Datei',
        if (shown) 'Apple Health',
      ]) {
        expect(tester.getTopLeft(find.text(other)).dy, lessThan(manual));
      }
    }, variant: TargetPlatformVariant.only(platform));
  }

  for (final (String name, Size size, TextScaler scaler) in [
    ('320 dp, 200 %', const Size(320, 568), const TextScaler.linear(2)),
    ('360 dp, Android 14', const Size(360, 640), const _AndroidScaler()),
    ('640 x 320 dp', const Size(640, 320), TextScaler.noScaling),
  ]) {
    for (final again in [false, true]) {
      testWidgets(
        'T69.11 $name, ${again ? 'settings' : 'first start'}: nothing cut off',
        (tester) async {
          await _loadManrope();
          final scale = ValueNotifier<TextScaler>(TextScaler.noScaling);
          addTearDown(scale.dispose);
          final db = newTestDatabase();
          addTearDown(db.close);
          if (again) await seedActiveDiver(db);
          tester.view.physicalSize = const Size(400, 800);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                appDatabaseProvider.overrideWithValue(db),
                diagnosticLogProvider.overrideWithValue(MemoryDiagnosticLog()),
                diagnosticHeaderProvider.overrideWith(
                  (ref) async => testHeader,
                ),
                // Page 1 with all its points.
                healthAvailabilityProvider.overrideWith(
                  (ref) async => HealthAvailability.available,
                ),
              ],
              child: ValueListenableBuilder(
                valueListenable: scale,
                builder: (context, scaler, child) => MediaQuery(
                  data: MediaQueryData.fromView(View.of(context))
                      .copyWith(textScaler: scaler),
                  child: child!,
                ),
                child: const DiveDownApp(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (again) {
            router(tester).go(SettingsScreen.path);
            await tester.pumpAndSettle();
            await _openAgain(tester);
          } else {
            await _createDiver(tester);
            _expectPage(tester, 1);
          }
          tester.view.physicalSize = size;
          scale.value = scaler;
          await tester.pumpAndSettle();

          final screen = Offset.zero & size;
          for (final (i, page) in _pages.indexed) {
            expect(tester.takeException(), isNull, reason: page.title);
            final bottom = i == 5 ? 'Fertig' : 'Weiter';
            for (final f in [
              _button(bottom),
              find.text(bottom),
              find.text('${i + 1} von 6'),
              if (i < 5) find.text(again ? 'Schließen' : 'Überspringen'),
            ]) {
              final rect = tester.getRect(f);
              expect(screen.expandToInclude(rect), screen, reason: '$f');
            }
            for (final p in tester.renderObjectList<RenderParagraph>(
              find.byType(RichText),
            )) {
              expect(
                p.didExceedMaxLines,
                isFalse,
                reason: p.text.toPlainText(),
              );
            }
            for (final text in [
              page.title,
              for (final (keyword, sentence) in page.points) ...[
                keyword,
                sentence,
              ],
              if (i == 0) ...['Apple Health', _healthText],
              if (i == 2) ...[_profileIntro, _profileNote],
            ]) {
              // Its end can be scrolled to above the button.
              await Scrollable.ensureVisible(
                tester.element(find.text(text)),
                alignment: 1,
              );
              await tester.pumpAndSettle();
              final rect = tester.getRect(find.text(text));
              expect(rect.left, greaterThanOrEqualTo(0), reason: text);
              expect(rect.right, lessThanOrEqualTo(size.width), reason: text);
              expect(
                rect.bottom,
                lessThanOrEqualTo(tester.getRect(_button(bottom)).top),
                reason: text,
              );
            }
            expect(tester.takeException(), isNull, reason: page.title);
            if (i < 5) await _next(tester);
          }
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );
    }
  }

  testWidgets('T69.12 size and distance of the buttons', (tester) async {
    await _loadManrope();
    await _firstStart(tester);
    await _next(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    final rects = [
      tester.getRect(find.widgetWithIcon(IconButton, Icons.arrow_back)),
      tester.getRect(_button('Überspringen')),
      tester.getRect(_button('Weiter')),
    ];
    for (final (i, a) in rects.indexed) {
      expect(a.width, greaterThanOrEqualTo(48));
      expect(a.height, greaterThanOrEqualTo(48));
      for (final b in rects.skip(i + 1)) {
        expect(a.inflate(7.9).overlaps(b), isFalse, reason: '$a and $b');
      }
    }
    expect(rects.last.height, greaterThanOrEqualTo(56));
  });

  testWidgets('T69.13 what a screen reader says', (tester) async {
    final semantics = tester.ensureSemantics();
    await _firstStart(tester);

    for (final (i, page) in _pages.indexed) {
      expect(
        tester.getSemantics(find.text(page.title)),
        isSemantics(label: page.title, isHeader: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Seite ${i + 1} von 6')),
        isSemantics(isLiveRegion: true),
      );
      for (final (keyword, sentence) in page.points) {
        final label = tester.getSemantics(find.text(sentence)).label;
        expect(label, allOf(startsWith(keyword), contains(sentence)));
        for (final (_, other) in page.points.where((p) => p.$2 != sentence)) {
          expect(label, isNot(contains(other)), reason: 'one element each');
        }
      }
      for (final other in _pages.where((p) => p != page)) {
        expect(find.bySemanticsLabel(other.title), findsNothing);
      }
      // Nothing but the texts: icons stay silent.
      final known = [
        page.title,
        'Seite ${i + 1} von 6',
        'Überspringen',
        'Weiter',
        'Fertig',
        for (final (_, sentence) in page.points) sentence,
        _profileIntro,
        _profileNote,
      ];
      for (final node in find.semantics.byLabel(RegExp('.+')).evaluate()) {
        expect(
          known.any(node.label.contains),
          isTrue,
          reason: 'unexpected „${node.label}“',
        );
      }
      if (i < 5) await _next(tester);
    }
    semantics.dispose();
  });

  test('T69.14 buttons are called as in the app', () {
    final arb = jsonDecode(
      File('lib/l10n/app_de.arb').readAsStringSync(),
    ) as Map<String, dynamic>;
    final tour = {
      for (final MapEntry(:key, :value) in arb.entries)
        if (key.startsWith('tour') && value is String) value,
    };
    final named = {
      for (final text in tour)
        for (final m in RegExp('‚([^‘]+)‘').allMatches(text)) m[1]!,
    };
    expect(named, {
      for (final key in [
        'logbookManualEntry',
        'statsTitle',
        'navProfile',
        'profileFullscreen',
        'equipmentDefault',
        'backupEntry',
        'restoreEntry',
        'exportEntry',
      ])
        arb[key] as String,
    });
    expect(tour.join(' '), contains(arb['settingsSectionHelp'] as String));
    expect(tour.join(' '), contains(arb['sectionCertifications'] as String));
  });

  testWidgets('T69.15 reduced motion: the next page is there at once', (
    tester,
  ) async {
    await _firstStart(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Weiter'));
    await tester.pump();
    await tester.pump();
    _expectPage(tester, 2);
  });

  testWidgets('T69.16 a shared FIT file ends the tour', (tester) async {
    final shared = FakeSharedFiles();
    await _firstStart(
      tester,
      overrides: [
        sharedFilesProvider.overrideWithValue(shared),
        fileDiveSourceProvider.overrideWithValue(FakeFileDiveSource()),
      ],
    );
    shared.share(Picked(fitFile()));
    await tester.pumpAndSettle();
    expect(currentLocation(tester), FitImportScreen.path);

    router(tester).go(LogbookScreen.path);
    await tester.pumpAndSettle();
    _expectLogbook(tester);
  });

  testWidgets('T69.17 every page begins at the top', (tester) async {
    await _loadManrope();
    await _firstStart(tester);
    await _next(tester);
    await _next(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text(_pages[2].title)).dy;
    await tester.ensureVisible(find.text(_profileNote));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text(_pages[2].title)).dy,
      lessThan(top),
      reason: 'page 3 is scrolled',
    );

    await _next(tester);
    expect(
      tester.getTopLeft(find.text(_pages[3].title)).dy,
      moreOrLessEquals(top, epsilon: 1),
    );
  });

  testWidgets('T69.18 „Los geht’s“ twice: one diver, one tour', (tester) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await pumpTestApp(tester, db: db);
    await tester.enterText(find.byType(TextField), 'Anna');
    await tester.pump();
    await tester.tap(find.text('Los geht’s'));
    await tester.tap(find.text('Los geht’s'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(await DriftDiverRepository(db).list(), hasLength(1));
    _expectPage(tester, 1);
    await _tap(tester, 'Überspringen');
    _expectLogbook(tester);
  });

  // T70: findings of the review (review.md, 2026-12-03).
  for (final reduced in [false, true]) {
    for (final ms in [120, 200, 300]) {
      for (final from in [1, 5]) {
        testWidgets('T70.1 double tap on „Weiter“ after $ms ms from page $from'
            '${reduced ? ', reduced motion' : ''}: one page on', (
          tester,
        ) async {
          await _firstStart(tester);
          for (var i = 1; i < from; i++) {
            await _next(tester);
          }
          if (reduced) {
            tester.platformDispatcher.accessibilityFeaturesTestValue =
                const FakeAccessibilityFeatures(disableAnimations: true);
            addTearDown(
              tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
            );
            await tester.pumpAndSettle();
          }
          final spot = tester.getCenter(_button('Weiter'));
          await tester.tapAt(spot);
          await tester.pump();
          await tester.pump(Duration(milliseconds: ms));
          await tester.tapAt(spot);
          await tester.pumpAndSettle();
          _expectPage(tester, from + 1);

          // The next tap counts again.
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tapAt(spot);
          await tester.pumpAndSettle();
          from == 5 ? _expectLogbook(tester) : _expectPage(tester, 3);
        });
      }
    }
  }

  for (final ms in [120, 200]) {
    testWidgets('T70.2 back key twice on page 2, $ms ms apart: page 1', (
      tester,
    ) async {
      await _firstStart(tester);
      await _next(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(Duration(milliseconds: ms));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      _expectPage(tester, 1);
    });
  }

  testWidgets('T70.2 settings: back key twice on page 2 stays on page 1', (
    tester,
  ) async {
    await _fromSettings(tester);
    await _next(tester);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectPage(tester, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectSettings(tester);
  });

  testWidgets('T70.3 settings: the back key pages back', (tester) async {
    await _fromSettings(tester);
    await _next(tester);
    await _next(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    _expectPage(tester, 2);
  });

  testWidgets('T70.4 settings on the iPhone: swipe from the edge', (
    tester,
  ) async {
    await _fromSettings(tester);
    Future<void> swipe() async {
      await tester.timedDragFrom(
        const Offset(5, 400),
        const Offset(350, 0),
        const Duration(milliseconds: 300),
      );
      await tester.pumpAndSettle();
    }

    await _next(tester);
    await swipe();
    _expectPage(tester, 1);
    await swipe();
    _expectSettings(tester);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (var n = 2; n <= 5; n++) {
    testWidgets('T70.5 settings: „Schließen“ on page $n', (tester) async {
      await _fromSettings(tester);
      for (var i = 1; i < n; i++) {
        await _next(tester);
      }
      await _tap(tester, 'Schließen');
      _expectSettings(tester);
    });
  }

  testWidgets('T70.6 wide display and notch', (tester) async {
    await _firstStart(tester);
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.padding = const FakeViewPadding(top: 50, bottom: 30);
    await tester.pumpAndSettle();

    for (final (_, sentence) in _pages.first.points) {
      final rect = tester.getRect(find.text(sentence));
      expect(rect.left, greaterThanOrEqualTo(320));
      expect(rect.right, lessThanOrEqualTo(880));
    }
    expect(
      tester.getRect(_button('Überspringen')).top,
      greaterThanOrEqualTo(50),
    );
    expect(tester.getRect(_button('Weiter')).bottom, lessThanOrEqualTo(770));
  });

  testWidgets('T69.21 a slow database: the tour follows all the same', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await pumpTestApp(
      tester,
      db: db,
      overrides: [appSettingsProvider.overrideWithValue(_SlowSettings(db))],
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await _createDiver(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    _expectPage(tester, 1);
  });

  testWidgets('T69.18 „Weiter“ twice ends on a whole page', (tester) async {
    await _firstStart(tester);
    await tester.tap(find.text('Weiter'));
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    _expectPage(tester, find.text('2 von 6').evaluate().isNotEmpty ? 2 : 3);
  });

  for (final again in [false, true]) {
    testWidgets(
      'T69.18 „Fertig“ twice, ${again ? 'settings' : 'first start'}',
      (tester) async {
        if (again) {
          await _fromSettings(tester);
        } else {
          await _firstStart(tester);
        }
        for (var i = 1; i < 6; i++) {
          await _next(tester);
        }
        // Called directly: the navigator ignores touches right after a pop, a
        // screen reader does not touch.
        final done = tester.widget<ButtonStyleButton>(_button('Fertig'));
        done.onPressed!();
        done.onPressed!();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        again ? _expectSettings(tester) : _expectLogbook(tester);
      },
    );
  }

  for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
    testWidgets('T69.20 contrast, ${mode.name}', (tester) async {
      await _firstStart(tester);
      await ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
          .read(themeModeProvider.notifier)
          .set(mode);
      await tester.pumpAndSettle();

      double ratio(Color a, Color b) {
        final (x, y) = (a.computeLuminance(), b.computeLuminance());
        final (hi, lo) = x > y ? (x, y) : (y, x);
        return (hi + 0.05) / (lo + 0.05);
      }

      for (var i = 0; i < 6; i++) {
        _expectPage(tester, i + 1);
        final theme = Theme.of(tester.element(find.text(_pages[i].title)));
        expect(theme.brightness.name, mode.name);
        // Its own background, checked by T50.11.
        final inAction = find
            .descendant(
              of: _button(i == 5 ? 'Fertig' : 'Weiter'),
              matching: find.byType(RichText),
            )
            .evaluate()
            .toSet();
        var checked = 0;
        for (final e in find.byType(RichText).evaluate()) {
          if (inAction.contains(e)) continue;
          final text = (e.widget as RichText).text;
          final icon = e.findAncestorWidgetOfExactType<Icon>() != null;
          for (final bg in [
            theme.colorScheme.surface,
            theme.extension<DiveColors>()!.surfaceTint,
          ]) {
            expect(
              ratio(Color.alphaBlend(text.style!.color!, bg), bg),
              greaterThanOrEqualTo(icon ? 3 : 4.5),
              reason: '${text.toPlainText()} on $bg',
            );
          }
          checked++;
        }
        expect(checked, greaterThan(5));
        if (i < 5) await _next(tester);
      }
    });
  }
}
