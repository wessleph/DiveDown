// App Store screenshots on the iOS simulator (T45). Not a test: the file
// name is outside `*_test.dart`, so the normal integration tests skip it.
//
//   flutter drive --driver=test_driver/screenshots.dart \
//     --target=integration_test/screenshots/app_store.dart -d <simulator>
//
// Runs in the workflow screenshots.yml on an iPhone „Pro Max“ simulator; the
// driver writes the PNGs to build/screenshots/<de|en|es>/ (T75): one build,
// the same five pictures in each store language.
import 'package:clock/clock.dart';
import 'package:divedown/app/app.dart';
import 'package:divedown/app/providers.dart';
import 'package:divedown/app/router.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/domain/diagnostics/diagnostic_log.dart';
import 'package:divedown/domain/settings/app_settings.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/logbook/statistics_screen.dart';
import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'demo_logbook.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('App Store screenshots', (tester) async {
    // flutter drive builds in debug mode; no „DEBUG“ band in the store (T51.2).
    WidgetsApp.debugAllowBannerOverride = false;
    // A fixed evening after the last demo dive, so dates read naturally.
    await withClock(Clock.fixed(DateTime(2026, 12, 2, 19, 30)), () async {
      for (final language in [AppLanguage.de, AppLanguage.en, AppLanguage.es]) {
        // A new app with its own database per language; the demo sets the
        // setting „Sprache“, so the app shows that language from the start.
        final db = AppDatabase(
          DatabaseConnection(
            NativeDatabase.memory(),
            closeStreamsSynchronously: true,
          ),
        );
        final demo = await seedDemoLogbook(db, language: language);
        expect(demo.rejected, isEmpty);

        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(language),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              diagnosticLogProvider.overrideWithValue(
                const DiscardingDiagnosticLog(),
              ),
            ],
            child: const DiveDownApp(),
          ),
        );
        await tester.pumpAndSettle();
        final router = ProviderScope.containerOf(
          tester.element(find.byType(MaterialApp)),
        ).read(routerProvider);

        Future<void> shot(String name, [String? location]) async {
          if (location != null) {
            router.go(location);
            await tester.pumpAndSettle();
          }
          // Let images and fonts settle before the picture.
          await tester.pump(const Duration(milliseconds: 500));
          await binding.takeScreenshot('${language.name}/$name');
        }

        await shot('01-logbuch');
        await shot('02-tauchgang', DiveDetailScreen.pathFor(demo.newestDiveId));
        await shot('03-statistik', StatisticsScreen.path);
        await shot('04-eintragen', ManualDiveScreen.newPath);
        await shot('05-importieren', ImportScreen.path);
        // Take the app down before its database closes.
        await tester.pumpWidget(const SizedBox());
        await db.close();
      }
    });
  });
}
