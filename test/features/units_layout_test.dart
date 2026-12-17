// T76.18: imperial units fit on 320 dp with 200 % text in all languages
// (ui-spec §4, §7).
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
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

final _inField = find.byWidgetPredicate(
  (w) => w is TextField && (w.decoration?.labelText?.contains('(ft)') ?? false),
  description: 'TextField in feet',
);

void main() {
  for (final language in ['de', 'en', 'es']) {
    group('T76.18 $language', () {
      // What each screen must show, so metric screens do not pass.
      for (final (screen, imperial) in [
        ('welcome', find.text('Imperial')),
        ('logbook', find.textContaining(' ft')),
        ('detail', find.textContaining(' psi')),
        ('edit', _inField),
        ('settings', find.text('Imperial')),
      ]) {
        testWidgets(screen, (tester) async {
          tester.platformDispatcher.localesTestValue = [Locale(language)];
          tester.platformDispatcher.localeTestValue = Locale(language);
          await _loadManrope();
          final db = newTestDatabase();
          addTearDown(db.close);
          String? location;
          if (screen != 'welcome') {
            final diver = await seedActiveDiver(db);
            final id = (await seedDive(db, exampleDive(diver.id!))).id!;
            await db
                .into(db.appMeta)
                .insert(
                  AppMetaCompanion.insert(
                    key: unitSystemKey,
                    value: 'imperial',
                  ),
                );
            location = switch (screen) {
              'detail' => DiveDetailScreen.pathFor(id),
              'edit' => '${DiveDetailScreen.pathFor(id)}/edit',
              'settings' => SettingsScreen.path,
              _ => LogbookScreen.path,
            };
          }
          await pumpTestApp(
            tester,
            db: db,
            size: const Size(320, 3000),
            textScale: 2,
            location: location,
          );
          expect(tester.takeException(), isNull);
          expect(imperial, findsWidgets);
        });
      }
    });
  }
}
