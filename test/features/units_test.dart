// T76.2-T76.5, T76.8-T76.10, T76.12, T76.13, T76.15, T76.16: the app in
// imperial units (ADR 0010, ui-spec §3, §5.1, §5.4, §5.11, §6).
import 'dart:ui' as ui;

import 'package:divedown/app/app.dart';
import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/profile_axes.dart';
import 'package:divedown/features/logbook/share_card_painter.dart';
import 'package:divedown/features/logbook/share_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_file_import.dart';
import '../support/test_app.dart';

const _tall = Size(400, 3000);

/// A number with a metric unit, but not „47 min“. The tank size in litres
/// is allowed: without working pressure it stays so (T77).
final _metric = find.textContaining(
  RegExp(r'\d ?(m|bar|°C|kg|l/min)(?![A-Za-zäöü])'),
);

void _phone(WidgetTester tester, Locale locale) {
  tester.platformDispatcher.localesTestValue = [locale];
  tester.platformDispatcher.localeTestValue = locale;
}

/// Writes the setting directly, so a test fails for what the screen shows.
Future<void> _storeImperial(AppDatabase db) => db
    .into(db.appMeta)
    .insertOnConflictUpdate(
      AppMetaCompanion.insert(key: unitSystemKey, value: 'imperial'),
    );

Future<String?> _storedUnits(AppDatabase db) async => (await (db.select(
  db.appMeta,
)..where((t) => t.key.equals(unitSystemKey))).getSingleOrNull())?.value;

/// 18,4 m, 21 °C, 200 → 60 bar, 12 l, 6 kg, measured pressure.
Dive _dive(String diverId) => Dive(
  diverId: diverId,
  number: 42,
  siteName: 'Elphinstone',
  source: DiveSource.diveComputer,
  sourceId: 'eon-3F7A-42',
  start: DateTime.utc(2026, 11, 14, 10, 42),
  durationS: 2820,
  maxDepthM: 18.4,
  avgDepthM: 10,
  minTemperatureC: 21,
  waterType: WaterType.salt,
  weightKg: 6,
  visibility: WaterVisibility.good,
  tanks: const [
    DiveTank(
      index: 0,
      volumeL: 12,
      startPressureBar: 200,
      endPressureBar: 60,
      gas: GasMix(o2: 0.32),
    ),
  ],
  samples: [
    for (var t = 0; t <= 2820; t += 60)
      DiveSample(
        timeS: t,
        depthM: t < 1410 ? t / 1410 * 18.4 : 10,
        temperatureC: 21,
        pressures: [
          TankPressure(tankIndex: 0, pressureBar: 200 - t / 2820 * 140),
        ],
      ),
  ],
);

Future<(AppDatabase, Dive)> _db({bool imperial = true}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db, firstDiveNumber: 42);
  final dive = await seedDive(db, _dive(anna.id!));
  if (imperial) await _storeImperial(db);
  return (db, dive);
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

String _textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label)).controller!.text;

Future<void> _enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

/// Changes „Einheiten“ in the settings tab, from wherever the app is.
Future<void> _choose(WidgetTester tester, String units) async {
  await _tap(tester, _tab('Einstellungen'));
  expect(find.text('Einheiten'), findsOneWidget);
  await _tap(tester, find.text('Einheiten'));
  await _tap(
    tester,
    find.descendant(of: find.byType(Dialog), matching: find.text(units)),
  );
}

final _profile = find.byWidgetPredicate(
  (w) =>
      w is CustomPaint && w.painter.runtimeType.toString() == '_ProfilePainter',
);

/// Records where every text is painted.
class _TextCanvas extends TestRecordingCanvas {
  final texts = <Rect>[];

  @override
  void drawParagraph(ui.Paragraph paragraph, Offset offset) =>
      texts.add(offset & Size(paragraph.longestLine, paragraph.height));
}

/// Settings whose units cannot be written, or not even read.
class _BrokenUnits extends DriftAppSettings {
  _BrokenUnits(super.db, {this.readFails = false});

  final bool readFails;

  @override
  Future<UnitSystem> unitSystem() =>
      readFails ? Future.error(Exception('read')) : super.unitSystem();

  @override
  Future<void> setUnitSystem(UnitSystem system) =>
      Future.error(Exception('write'));
}

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

void main() {
  // Guard: green before T76, too.
  testWidgets('T76.2 an existing logbook stays metric on a US phone', (
    tester,
  ) async {
    _phone(tester, const Locale('en', 'US'));
    final (db, dive) = await _db(imperial: false);
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: DiveDetailScreen.pathFor(dive.id!),
    );
    expect(find.text('18.4 m'), findsWidgets);
    expect(find.textContaining(' ft'), findsNothing);
  });

  group('T76.3 first start', () {
    final units = find.byType(SegmentedButton<UnitSystem>);
    Set<UnitSystem> selected(WidgetTester tester) =>
        tester.widget<SegmentedButton<UnitSystem>>(units).selected;

    for (final (phone, expected) in [
      (const Locale('en', 'US'), UnitSystem.imperial),
      (const Locale('en', 'GB'), UnitSystem.metric),
      (const Locale('de', 'CH'), UnitSystem.metric),
      (const Locale('en'), UnitSystem.metric),
    ]) {
      testWidgets('$phone suggests ${expected.name}, nothing stored yet', (
        tester,
      ) async {
        _phone(tester, phone);
        final db = newTestDatabase();
        addTearDown(db.close);
        await pumpTestApp(tester, db: db);
        expect(units, findsOneWidget);
        expect(selected(tester), {expected});
        expect(await _storedUnits(db), isNull);
      });
    }

    testWidgets('the other choice is stored with „Los geht’s“', (tester) async {
      _phone(tester, const Locale('de', 'CH'));
      final db = newTestDatabase();
      addTearDown(db.close);
      await pumpTestApp(tester, db: db);
      expect(find.text('Einheiten'), findsOneWidget);

      await _tap(tester, find.text('Imperial'));
      expect(selected(tester), {UnitSystem.imperial});
      expect(await _storedUnits(db), isNull);

      await tester.enterText(find.byType(TextField), 'Anna');
      await tester.pump();
      await _tap(tester, find.text('Los geht’s'));
      expect(await _storedUnits(db), 'imperial');
    });

    testWidgets('the suggestion is stored too', (tester) async {
      final db = newTestDatabase();
      addTearDown(db.close);
      await pumpTestApp(tester, db: db);
      await tester.enterText(find.byType(TextField), 'Anna');
      await tester.pump();
      await _tap(tester, find.text('Los geht’s'));
      expect(await _storedUnits(db), 'metric');
    });
  });

  group('T76.4 setting', () {
    testWidgets('the row is under „Sprache“ and explains both', (tester) async {
      final (db, _) = await _db(imperial: false);
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: SettingsScreen.path,
      );
      expect(find.text('Metrisch'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Einheiten')).dy,
        greaterThan(tester.getTopLeft(find.text('Sprache')).dy),
      );
      await _tap(tester, find.text('Einheiten'));
      expect(find.text('m, bar, °C, kg'), findsOneWidget);
      expect(find.text('ft, psi, °F, lb'), findsOneWidget);
    });

    testWidgets('works at once on every screen', (tester) async {
      final (db, dive) = await _db(imperial: false);
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: LogbookScreen.path,
      );
      expect(_metric, findsWidgets);

      await _choose(tester, 'Imperial');
      expect(find.text('Imperial'), findsOneWidget);
      await _tap(tester, _tab('Logbuch'));
      expect(find.textContaining('60 ft'), findsOneWidget);
      expect(_metric, findsNothing);

      router(tester).go(StatisticsScreen.path);
      await tester.pumpAndSettle();
      expect(find.textContaining('60 ft'), findsWidgets);
      expect(find.textContaining('70 °F'), findsWidgets);
      expect(_metric, findsNothing);

      router(tester).go(DiveDetailScreen.pathFor(dive.id!));
      await tester.pumpAndSettle();
      expect(find.text('60 ft'), findsWidgets);
      expect(find.text('33 ft'), findsWidgets);
      expect(find.text('70 °F'), findsWidgets);
      expect(find.textContaining('2901 → 870 psi'), findsWidgets);
      expect(find.textContaining('cuft/min'), findsWidgets);
      expect(find.textContaining(' ata'), findsOneWidget);
      expect(find.textContaining('13,2 lb'), findsOneWidget);
      expect(find.textContaining('30–65 ft'), findsOneWidget);
      expect(_metric, findsNothing);
    });

    testWidgets('after a restart no metres, not even for one frame', (
      tester,
    ) async {
      final (db, _) = await _db();
      tester.view.physicalSize = _tall;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            diagnosticLogProvider.overrideWithValue(MemoryDiagnosticLog()),
            diagnosticHeaderProvider.overrideWith((ref) async => testHeader),
          ],
          child: const DiveDownApp(),
        ),
      );
      for (var i = 0; i < 40; i++) {
        expect(_metric, findsNothing, reason: 'frame $i');
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(find.textContaining('60 ft'), findsOneWidget);
    });
  });

  testWidgets('T76.5 there and back changes no stored value', (tester) async {
    final (db, _) = await _db(imperial: false);
    Future<List<Map<String, Object?>>> dump() async => [
      for (final table in [
        'dives',
        'dive_tanks',
        'dive_samples',
        'dive_tank_pressures',
      ])
        for (final row in await db.customSelect('SELECT * FROM $table').get())
          row.data,
    ];
    final before = await dump();
    await pumpTestApp(tester, db: db, size: _tall);

    await _choose(tester, 'Imperial');
    expect(await _storedUnits(db), 'imperial');
    await _choose(tester, 'Metrisch');
    expect(await _storedUnits(db), 'metric');

    expect(await dump(), before);
  });

  group('T76.8 form', () {
    for (final (language, labels, depthError) in [
      (
        'de',
        ['Max. Tiefe (ft)', 'Ø-Tiefe (ft)', 'Wassertemp. (°F)'],
        'Tiefe muss zwischen 0 und 1.148 ft liegen.',
      ),
      (
        'en',
        ['Max. depth (ft)', 'Avg. depth (ft)', 'Water temp. (°F)'],
        'Depth must be between 0 and 1,148 ft.',
      ),
      ('es', ['(ft)', '(°F)'], '1.148 ft'),
    ]) {
      testWidgets('$language: labels, visibility and limit', (tester) async {
        _phone(tester, Locale(language));
        final (db, _) = await _db();
        await pumpTestApp(
          tester,
          db: db,
          size: _tall,
          location: ManualDiveScreen.newPath,
        );
        Finder label(String text) => find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              (w.decoration?.labelText?.contains(text) ?? false),
          description: 'TextField with „$text“',
        );
        for (final l in [...labels, '(psi)', '(lb)']) {
          expect(label(l), findsWidgets, reason: l);
        }
        for (final l in ['(m)', '(bar)', '(°C)', '(kg)']) {
          expect(label(l), findsNothing, reason: l);
        }
        for (final v in ['< 15 ft', '15–30 ft', '30–65 ft', '> 65 ft']) {
          expect(find.textContaining(v), findsOneWidget, reason: v);
        }
        expect(_metric, findsNothing);

        await tester.enterText(label('(ft)').first, '1149');
        await tester.pump();
        final l10nSave = {
          'de': 'Speichern',
          'en': 'Save',
          'es': 'Guardar',
        }[language]!;
        await _tap(tester, find.text(l10nSave));
        expect(find.textContaining(depthError), findsOneWidget);
      });
    }
  });

  testWidgets('T76.9 an open form keeps its units when the setting changes', (
    tester,
  ) async {
    final (db, dive) = await _db(imperial: false);
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: '${DiveDetailScreen.pathFor(dive.id!)}/edit',
    );
    expect(_textOf(tester, 'Max. Tiefe (m)'), '18,4');
    await _enter(tester, 'Ø-Tiefe', '12');

    await _choose(tester, 'Imperial');
    await _tap(tester, _tab('Logbuch'));
    expect(_textOf(tester, 'Max. Tiefe (m)'), '18,4');
    expect(_textOf(tester, 'Ø-Tiefe (m)'), '12');
    await _tap(tester, find.text('Speichern'));

    final saved = (await DriftDiveRepository(db).findById(dive.id!))!;
    expect(saved.maxDepthM, 18.4);
    expect(saved.avgDepthM, 12);
    expect(saved.weightKg, 6);
    expect(saved.tanks.single.startPressureBar, 200);

    // The next form is in feet.
    router(tester).go('${DiveDetailScreen.pathFor(dive.id!)}/edit');
    await tester.pumpAndSettle();
    expect(_textOf(tester, 'Max. Tiefe (ft)'), '60,4');
  });

  testWidgets('T76.10 „Zuletzt bei …“ in pounds', (tester) async {
    final (db, _) = await _db();
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: ManualDiveScreen.newPath,
    );
    await _enter(tester, 'Tauchplatz', 'Elphinstone');
    final hint = find.text('Zuletzt bei Elphinstone: 13,2 lb');
    expect(hint, findsOneWidget);

    // The first one belongs to the lead, the second to the conditions.
    await _tap(tester, find.text('Übernehmen').first);
    expect(_textOf(tester, 'Blei (lb)'), '13,2');
    expect(hint, findsNothing);
  });

  testWidgets('T76.12 the profile is painted anew', (tester) async {
    final (db, dive) = await _db(imperial: false);
    await pumpTestApp(
      tester,
      db: db,
      size: _tall,
      location: DiveDetailScreen.pathFor(dive.id!),
    );
    final before = tester.widget<CustomPaint>(_profile).painter!;
    await _choose(tester, 'Imperial');
    await _tap(tester, _tab('Logbuch'));
    final after = tester.widget<CustomPaint>(_profile).painter!;
    expect(after.shouldRepaint(before), isTrue);
  });

  group('T76.13 axes', () {
    test('labels on the right in °F, psi and cuft/min', () {
      List<String> texts({
        ({double lo, double hi})? temperature,
        double? pressureMax,
        double? sacMax,
      }) => [
        for (final l in rightAxisLabels(
          height: 182,
          temperature: temperature,
          pressureMax: pressureMax,
          sacMax: sacMax,
          units: const UnitFormatter.imperial(decimalSeparator: '.'),
        ))
          l.text,
      ];
      expect(texts(temperature: (lo: 20, hi: 30)), ['86°', '68°']);
      expect(texts(pressureMax: 200), ['2901 psi', '0 psi']);
      expect(texts(sacMax: 24.3), ['0.86 cuft/min', '0 cuft/min']);
    });

    testWidgets('every label fits on 320 dp', (tester) async {
      await _loadManrope();
      final (db, dive) = await _db();
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(320, 3000),
        location: DiveDetailScreen.pathFor(dive.id!),
      );
      // So the test does not pass with the metric labels.
      expect(find.textContaining('psi'), findsWidgets);

      void check(String layers) {
        final size = tester.getSize(_profile);
        final canvas = _TextCanvas();
        tester.widget<CustomPaint>(_profile).painter!.paint(canvas, size);
        expect(canvas.texts, isNotEmpty);
        for (final r in canvas.texts) {
          expect(r.left, greaterThanOrEqualTo(0), reason: '$layers $r');
          expect(r.right, lessThanOrEqualTo(size.width), reason: '$layers $r');
        }
      }

      check('temperature, pressure');
      await _tap(tester, find.widgetWithText(FilterChip, 'Luftverbrauch'));
      check('with consumption');
    });
  });

  group('T76.15 import and minute table', () {
    testWidgets('preview, similar dive and comparison', (tester) async {
      final (db, dive) = await _db();
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: ImportScreen.path,
        overrides: [
          importFilePickerProvider.overrideWithValue(FakeFilePicker()),
          sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
          fileDiveSourceProvider.overrideWithValue(
            FakeFileDiveSource()
              ..result = FileDives([
                ImportedDive(
                  source: DiveSource.fit,
                  sourceId: 'fit-1',
                  start: dive.start.add(const Duration(minutes: 1)),
                  durationS: 2700,
                  maxDepthM: 18.7,
                  avgDepthM: 11,
                  minTemperatureC: 22,
                  samples: const [
                    DiveSample(timeS: 0, depthM: 0),
                    DiveSample(timeS: 1410, depthM: 18.7),
                    DiveSample(timeS: 2700, depthM: 0),
                  ],
                ),
              ]),
          ),
        ],
      );
      await _tap(tester, find.text('FIT-Datei'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.textContaining('61 ft'), findsWidgets);
      expect(
        find.textContaining('Ähnlicher Tauchgang vorhanden (14.11., 60 ft'),
        findsOneWidget,
      );
      expect(_metric, findsNothing);

      await _tap(tester, find.text('Vergleichen'));
      expect(find.text('61 ft'), findsWidgets);
      expect(find.text('36 ft'), findsOneWidget);
      expect(find.text('72 °F'), findsOneWidget);
      expect(_metric, findsNothing);
    });

    testWidgets('minute table', (tester) async {
      final (db, dive) = await _db();
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        location: DiveDetailScreen.pathFor(dive.id!),
      );
      await _tap(tester, find.text('Als Tabelle anzeigen'));
      Finder inSheet(String text) => find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text(text),
      );
      expect(inSheet('0 ft'), findsWidgets);
      expect(inSheet('70 °F'), findsWidgets);
      expect(inSheet('2901 psi'), findsOneWidget);
      expect(_metric, findsNothing);
    });
  });

  group('T76.16 read out', () {
    for (final (language, spoken) in [
      ('de', '60 Fuß'),
      ('en', '60 feet'),
      ('es', '60 pies'),
    ]) {
      testWidgets(language, (tester) async {
        _phone(tester, Locale(language));
        final handle = tester.ensureSemantics();
        final (db, _) = await _db();
        await pumpTestApp(tester, db: db, location: LogbookScreen.path);
        expect(
          find.bySemanticsLabel(RegExp('42, Elphinstone, .*, $spoken, ')),
          findsOneWidget,
        );
        handle.dispose();
      });
    }
  });

  group('T76 review', () {
    testWidgets('N1: a read error of the setting shows metric soon', (
      tester,
    ) async {
      final (db, _) = await _db();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            appSettingsProvider.overrideWithValue(
              _BrokenUnits(db, readFails: true),
            ),
            diagnosticLogProvider.overrideWithValue(MemoryDiagnosticLog()),
            diagnosticHeaderProvider.overrideWith((ref) async => testHeader),
          ],
          child: const DiveDownApp(),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.textContaining('18,4'), findsOneWidget);
      // Let the retries run out.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });

    testWidgets('N5: the choice cannot be stored: dialog, units stay', (
      tester,
    ) async {
      final (db, _) = await _db(imperial: false);
      await pumpTestApp(
        tester,
        db: db,
        size: _tall,
        overrides: [appSettingsProvider.overrideWithValue(_BrokenUnits(db))],
      );
      await _choose(tester, 'Imperial');
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Metrisch'), findsOneWidget);
    });

    testWidgets('N4: „200 ft“ on the left fits on 320 dp', (tester) async {
      await _loadManrope();
      final db = newTestDatabase();
      addTearDown(db.close);
      final anna = await seedActiveDiver(db);
      final dive = await seedDive(
        db,
        Dive(
          diverId: anna.id!,
          source: DiveSource.manual,
          start: DateTime.utc(2026, 11, 14, 10, 42),
          durationS: 2820,
          maxDepthM: 60,
        ),
      );
      await _storeImperial(db);
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(320, 3000),
        location: DiveDetailScreen.pathFor(dive.id!),
      );
      final canvas = _TextCanvas();
      tester
          .widget<CustomPaint>(_profile)
          .painter!
          .paint(canvas, tester.getSize(_profile));
      expect(canvas.texts, isNotEmpty);
      for (final r in canvas.texts) {
        expect(r.left, greaterThanOrEqualTo(0), reason: '$r');
      }
    });

    testWidgets('N7: the share screen hands on the units', (tester) async {
      final (db, dive) = await _db();
      await pumpTestApp(
        tester,
        db: db,
        location: ShareDiveScreen.pathFor(dive.id!),
      );
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<ShareCardPainter>()
          .single;
      expect(painter.content.figures.first.value, '60 ft');
    });
  });
}
