// T9.20: ODbL notice of the site catalogue (ADR 0006, ui-spec §5.11).
import 'package:divedown/app/licenses.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

void main() {
  test('T9.20 the catalogue notice is on the licence page', () async {
    registerCatalogueLicence();

    final entries = await LicenseRegistry.licenses
        .where((e) => e.packages.contains(catalogueLicenceName))
        .toList();
    expect(entries, hasLength(1));
    final text = entries.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('OpenStreetMap'));
    expect(text, contains('Open Database License'));
    expect(text, contains('Wikidata'));
  });

  test('native and bundled third-party licences are registered', () async {
    registerCatalogueLicence();

    Future<String> textOf(String name) async {
      final entries = await LicenseRegistry.licenses
          .where((e) => e.packages.contains(name))
          .toList();
      expect(entries, hasLength(1), reason: name);
      return entries.single.paragraphs.map((p) => p.text).join('\n');
    }

    expect(
      await textOf(libdivecomputerLicenceName),
      contains('GNU Lesser General Public License'),
    );
    expect(
      await textOf(pluginLicenceName),
      contains('GNU General Public License'),
    );
    expect(
      await textOf(usbSerialLicenceName),
      contains('Copyright (c) 2013 Mike Wakerly'),
    );
    // T81.18: decompressor of the Suunto Ocean driver.
    expect(await textOf('heatshrink'), contains('Scott Vokes'));
  });

  testWidgets('T9.20 settings open the open source licences', (tester) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);
    await pumpTestApp(tester, db: db, location: SettingsScreen.path);

    // Since T11/T10 the entry sits below DATEN and HILFE, outside the
    // first screen; the list builds it only when scrolled there.
    await tester.scrollUntilVisible(find.text('Open-Source-Lizenzen'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open-Source-Lizenzen'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });
}
