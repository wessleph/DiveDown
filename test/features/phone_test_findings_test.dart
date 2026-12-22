// T65.1-T65.5: found on the S25 (Android 17) with 200 % text, 2.12.2026.
import 'dart:math' as math;

import 'package:divedown/app/providers.dart';
import 'package:divedown/app/theme.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/profile/profile_screen.dart';
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// Like Android 14 and later at 200 %: small text doubles, large text grows
/// less. Not linear, so `scale(52)` is far less than twice 52.
class _AndroidScaler extends TextScaler {
  const _AndroidScaler();

  static const _sizes = [8.0, 10.0, 12.0, 14.0, 18.0, 20.0, 24.0, 30.0, 100.0];
  static const _scaled = [
    16.0,
    20.0,
    24.0,
    26.0,
    30.0,
    34.0,
    36.0,
    38.0,
    100.0,
  ];

  @override
  double scale(double fontSize) {
    if (fontSize <= _sizes.first) return fontSize * 2;
    for (var i = 1; i < _sizes.length; i++) {
      if (fontSize > _sizes[i]) continue;
      final f = (fontSize - _sizes[i - 1]) / (_sizes[i] - _sizes[i - 1]);
      return _scaled[i - 1] + f * (_scaled[i] - _scaled[i - 1]);
    }
    return fontSize;
  }

  @override
  double get textScaleFactor => 2;
}

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

/// [page] alone on a phone 360 dp wide, text as on Android at 200 %.
Future<void> _openAndroid(
  WidgetTester tester,
  AppDatabase db,
  Widget page,
) async {
  await _loadManrope();
  tester.view.physicalSize = const Size(360, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        diagnosticLogProvider.overrideWithValue(MemoryDiagnosticLog()),
        appInfoProvider.overrideWith(
          (ref) async =>
              const AppInfo(version: '1', build: '1', libdivecomputer: '0'),
        ),
      ],
      child: MaterialApp(
        theme: buildLightTheme(),
        locale: const Locale('de'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const _AndroidScaler()),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Whether [finder]'s text needs no second line and is not cut off.
void _expectOneLine(WidgetTester tester, Finder finder) {
  final text = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText)),
  );
  expect(text.didExceedMaxLines, isFalse, reason: 'cut off');
  final line = text.getMaxIntrinsicWidth(double.infinity);
  expect(
    text.size.width,
    greaterThanOrEqualTo(line.floorToDouble()),
    reason: 'needs $line, has ${text.size.width}',
  );
}

void main() {
  late AppDatabase db;
  late String anna;

  Future<void> seed() async {
    db = newTestDatabase();
    addTearDown(db.close);
    anna = (await seedActiveDiver(db)).id!;
  }

  testWidgets('T65.1 statistics: the year on one line', (tester) async {
    await seed();
    await seedDive(db, exampleDive(anna));
    await _openAndroid(tester, db, const StatisticsScreen());

    expect(tester.takeException(), isNull);
    _expectOneLine(tester, find.text('2026'));
  });

  testWidgets('T65.2 settings: the kind of equipment is not broken', (
    tester,
  ) async {
    await seed();
    await DriftEquipmentRepository(db).save(
      Equipment(
        diverId: anna,
        kind: EquipmentKind.fins,
        name: 'Mares',
        isDefault: true,
      ),
    );
    await _openAndroid(tester, db, const ProfileScreen());

    expect(tester.takeException(), isNull);
    _expectOneLine(tester, find.text('Flossen'));
    expect(find.text('Standard'), findsOneWidget);
  });

  testWidgets('T65.3 form: the whole title can be read', (tester) async {
    await seed();
    await _loadManrope();
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(360, 800),
      textScale: 2,
      location: ManualDiveScreen.newPath,
    );

    expect(tester.takeException(), isNull);
    final title = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.text('Tauchgang eintragen'),
        matching: find.byType(RichText),
      ),
    );
    expect(title.didExceedMaxLines, isFalse);
    expect(
      tester.getRect(find.text('Tauchgang eintragen')).right,
      lessThanOrEqualTo(360),
    );
  });

  // In the logbook until T80.
  group('figures of the statistics', () {
    Future<void> open(
      WidgetTester tester, {
      int dives = 1,
      double textScale = 2,
    }) async {
      await seed();
      for (var n = 1; n <= dives; n++) {
        await seedDive(
          db,
          exampleDive(
            anna,
            number: n,
            start: DateTime.utc(2026, 11, n, 10),
            siteName: 'Platz',
          ),
        );
      }
      await _loadManrope();
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(360, 1600),
        textScale: textScale,
        location: StatisticsScreen.path,
      );
    }

    Rect tile(WidgetTester tester, String label) => tester.getRect(
      find
          .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
          .first,
    );

    testWidgets('T65.4 one dive: „Tauchgang“', (tester) async {
      await open(tester);

      expect(find.text('Tauchgang'), findsOneWidget);
      expect(find.text('Tauchgänge'), findsNothing);
    });

    testWidgets('T65.4 two dives: „Tauchgänge“', (tester) async {
      await open(tester, dives: 2);

      expect(find.text('Tauchgänge'), findsOneWidget);
    });

    testWidgets('T65.5 both tiles have the same height', (tester) async {
      await open(tester, dives: 2, textScale: 1.3);

      final a = tile(tester, 'Tauchgänge');
      final b = tile(tester, 'unter Wasser');
      expect(math.max((a.top - b.top).abs(), (a.bottom - b.bottom).abs()), 0);
    });
  });
}
