// T74.12: English and Spanish texts fit on 320 dp with 200 % text
// (ADR 0009, ui-spec §7). Spanish texts are often the longest.
import 'package:divedown/data/local/database.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:divedown/features/onboarding/tour_screen.dart';
import 'package:divedown/features/onboarding/welcome_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The real font; the test font is much wider.
Future<void> _loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final f in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/Manrope-$f.ttf'));
  }
  await loader.load();
}

void main() {
  for (final language in ['en', 'es']) {
    group('T74.12 $language', () {
      late AppDatabase db;
      late String diveId;

      Future<void> open(WidgetTester tester, String location) async {
        tester.platformDispatcher.localesTestValue = [Locale(language)];
        tester.platformDispatcher.localeTestValue = Locale(language);
        await _loadManrope();
        db = newTestDatabase();
        addTearDown(db.close);
        if (location != WelcomeScreen.path) {
          final diver = await seedActiveDiver(db);
          diveId = (await seedDive(db, exampleDive(diver.id!))).id!;
        }
        await pumpTestApp(
          tester,
          db: db,
          size: const Size(320, 3000),
          textScale: 2,
          location: location == WelcomeScreen.path ? null : location,
        );
        expect(
          Localizations.localeOf(tester.element(find.byType(Scaffold).first)),
          Locale(language),
        );
      }

      testWidgets('all pages of the tour', (tester) async {
        await open(tester, TourScreen.path);
        final next = language == 'en' ? 'Next' : 'Siguiente';
        for (var page = 1; page <= 6; page++) {
          expect(tester.takeException(), isNull, reason: 'page $page');
          for (final e in find.byType(RichText).hitTestable().evaluate()) {
            final text = e.renderObject! as RenderParagraph;
            expect(text.didExceedMaxLines, isFalse);
            final right = text.localToGlobal(Offset(text.size.width, 0)).dx;
            expect(right, lessThanOrEqualTo(320), reason: 'page $page');
          }
          if (page == 5) {
            expect(
              find.textContaining(
                language == 'en' ? 'as a buddy or guide' : 'compañero o guía',
              ),
              findsOneWidget,
            );
          }
          if (page == 6) break;
          await tester.tap(find.text(next).hitTestable());
          await tester.pumpAndSettle();
        }
      });

      for (final location in [
        WelcomeScreen.path,
        TourScreen.path,
        LogbookScreen.path,
        StatisticsScreen.path,
        ImportScreen.path,
        SettingsScreen.path,
        'detail',
        'edit',
        '/logbook/new',
      ]) {
        testWidgets(location, (tester) async {
          if (location == 'detail' || location == 'edit') {
            await open(tester, LogbookScreen.path);
            router(tester).go(
              location == 'detail'
                  ? DiveDetailScreen.pathFor(diveId)
                  : '${DiveDetailScreen.pathFor(diveId)}/edit',
            );
            await tester.pumpAndSettle();
          } else {
            await open(tester, location);
          }
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
