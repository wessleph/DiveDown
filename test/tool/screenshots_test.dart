// T45.1-T45.4, T51.1, T51.2: App Store screenshots from the iOS simulator.
import 'dart:io';

import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/data/local/drift_site_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import '../../integration_test/screenshots/demo_logbook.dart';
import '../support/test_app.dart';

void main() {
  test('T45.1 the demo logbook: invented, full and plausible', () async {
    final db = newTestDatabase();
    addTearDown(db.close);

    final demo = await seedDemoLogbook(db);

    expect(demo.rejected, isEmpty, reason: 'every dive passes T1');
    final divers = await DriftDiverRepository(db).list();
    expect(divers.single.name, 'Lena');
    final repo = DriftDiveRepository(db);
    final dives = await repo.listForDiver(divers.single.id!);
    expect(dives.length, greaterThanOrEqualTo(12));
    expect({for (final d in dives) d.start.year}, containsAll([2025, 2026]));
    expect({for (final d in dives) d.siteName}.length, greaterThanOrEqualTo(5));
    final newest = (await repo.findById(dives.first.id!))!;
    expect(newest.samples.length, greaterThan(20));
    expect(newest.samples.any((s) => s.pressures.isNotEmpty), isTrue);
    expect(newest.samples.any((s) => s.temperatureC != null), isTrue);
    expect(newest.visibility, isNotNull);
    expect(newest.kinds, isNotEmpty);
    expect(
      await DriftEquipmentRepository(db).list(divers.single.id!),
      isNotEmpty,
    );
    expect(demo.newestDiveId, newest.id);
    expect(newest.source, DiveSource.diveComputer);
  });

  test(
    'T51.1 the demo dives are at catalogue sites in several countries',
    () async {
      final db = newTestDatabase();
      addTearDown(db.close);

      await seedDemoLogbook(db);

      final diver = (await DriftDiverRepository(db).list()).single;
      final countries = await DriftSiteRepository(db)
          .visitedCountries(diver.id!);
      expect(countries, containsAll(['EG', 'CH']));
      expect(countries.length, greaterThanOrEqualTo(3));
    },
  );

  test('T51.2 the screenshots show no DEBUG banner', () {
    final target = File('integration_test/screenshots/app_store.dart')
        .readAsStringSync();
    expect(target, contains('WidgetsApp.debugAllowBannerOverride = false'));
  });

  group('T45.2 workflow screenshots.yml', () {
    late YamlMap wf;
    late String text;

    setUpAll(() {
      text = File('.github/workflows/screenshots.yml').readAsStringSync();
      wf = loadYaml(text) as YamlMap;
    });

    test('only by hand', () {
      final on = wf['on'];
      final triggers = on is YamlMap ? on.keys.toSet() : {on};
      expect(triggers, {'workflow_dispatch'});
    });

    test('on xcode-27 with the shared scripts, drive, check, upload', () {
      final jobs = wf['jobs'] as YamlMap;
      final job = jobs.values.single as YamlMap;
      expect(job['runs-on'], 'xcode-27');
      expect(job['timeout-minutes'], isNotNull);
      final runs = [
        for (final s in job['steps'] as YamlList)
          if ((s as YamlMap)['run'] case final String r) r,
      ].join('\n');
      expect(runs, contains('tool/ci/select_xcode.sh'));
      expect(runs, contains('tool/ci/install_flutter.sh'));
      expect(runs, contains('tool/ci/boot_simulator.sh "Pro Max"'));
      expect(runs, contains('flutter drive'));
      expect(runs, contains('--driver=test_driver/screenshots.dart'));
      expect(
        runs,
        contains('--target=integration_test/screenshots/app_store.dart'),
      );
      expect(runs, contains('tool/ci/check_screenshots.sh build/screenshots'));
      final upload = [
        for (final s in job['steps'] as YamlList)
          if (((s as YamlMap)['uses'] as String?)?.startsWith(
                'actions/upload-artifact@',
              ) ??
              false)
            s,
      ].single;
      expect((upload['with'] as YamlMap)['name'], 'app-store-screenshots');
      expect((upload['with'] as YamlMap)['path'], 'build/screenshots');
    });
  });

  test('T45.3 the simulator can be chosen by name; sizes are checked', () {
    final boot = File('tool/ci/boot_simulator.sh').readAsStringSync();
    expect(boot, contains(r'${1:-}'), reason: 'optional name filter');
    final check = File('tool/ci/check_screenshots.sh');
    expect(check.existsSync(), isTrue);
    final script = check.readAsStringSync();
    expect(script, contains('1320x2868'));
    expect(script, contains('1290x2796'));
    expect(script, contains('expected=5'));
  });

  test('T45.4 five shots, written by the driver to build/screenshots', () {
    final target = File('integration_test/screenshots/app_store.dart')
        .readAsStringSync();
    for (final name in [
      '01-logbuch',
      '02-tauchgang',
      '03-statistik',
      '04-eintragen',
      '05-importieren',
    ]) {
      expect(target, contains("'$name'"), reason: name);
    }
    final driver = File('test_driver/screenshots.dart').readAsStringSync();
    expect(driver, contains('integrationDriver'));
    expect(driver, contains('onScreenshot'));
    expect(driver, contains('build/screenshots'));
  });
}
