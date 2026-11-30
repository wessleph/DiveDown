// T50.6-T50.8: provenance and layers (constitution §3, design.md §2,
// review W18).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Iterable<File> _dart(String dir) =>
    Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

void main() {
  test('T50.6 every FIT file taken from Submersion says so in line 1', () {
    // The list in THIRD_PARTY.md; shared_file_reader.dart is DiveDown's own.
    for (final name in [
      'fit_constants',
      'fit_message_access',
      'fit_profile_extractor',
      'fit_gas_extractor',
      'fit_tank_extractor',
      'fit_time_resolver',
      'fit_dive_parser',
    ]) {
      final f = File('lib/data/import/fit/$name.dart');
      expect(
        f.readAsLinesSync().first,
        startsWith('// Derived from Submersion'),
        reason: f.path,
      );
    }
  });

  test('T50.7 no message asks to update Submersion', () {
    final kotlin = Directory('packages/libdivecomputer_plugin/android/src/main')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.kt'));
    for (final f in kotlin) {
      expect(
        f.readAsStringSync(),
        isNot(contains('update Submersion')),
        reason: f.path,
      );
    }
  });

  test('T50.8 features talk to providers and the domain, not to data/', () {
    // Known, documented exceptions (tasks.md T50): backup result types and
    // the photo loader live with their implementation.
    const allowed = {
      'lib/features/settings/backup_flows.dart':
          "import '../../data/backup/logbook_backup.dart';",
      'lib/features/logbook/share_dive_screen.dart':
          "import '../../data/platform/share_photo.dart';",
    };
    for (final f in _dart('lib/features')) {
      final path = f.path.replaceAll(r'\', '/');
      for (final line in f.readAsLinesSync()) {
        if (!line.startsWith("import '") || !line.contains('/data/')) continue;
        expect(allowed[path], line, reason: path);
      }
    }
  });
}
