// T74.11: iOS knows German, English and Spanish, and the permission texts
// exist in all three (ADR 0009). Checked on the PC, there is no Mac.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _keys = [
  'NSBluetoothAlwaysUsageDescription',
  'NSHealthShareUsageDescription',
  'NSHealthUpdateUsageDescription',
];

/// `"KEY" = "text";` lines of an InfoPlist.strings file.
Map<String, String> _strings(String path) => {
  for (final m in RegExp(
    r'^"?(\w+)"?\s*=\s*"(.*)";\s*$',
    multiLine: true,
  ).allMatches(File(path).readAsStringSync()))
    m.group(1)!: m.group(2)!,
};

void main() {
  const words = {
    'de': ['Tauchcomputer', 'Apple Health'],
    'en': ['dive computer', 'Apple Health'],
    'es': ['ordenador de buceo', 'Apple Health'],
  };

  for (final MapEntry(key: language, value: expected) in words.entries) {
    test('T74.11 $language.lproj/InfoPlist.strings has every text', () {
      final path = 'ios/Runner/$language.lproj/InfoPlist.strings';
      expect(File(path).existsSync(), isTrue, reason: path);
      final texts = _strings(path);
      for (final key in _keys) {
        expect(texts[key], isNotNull, reason: '$language $key');
        expect(texts[key], isNot(contains('Submersion')));
      }
      expect(texts['NSBluetoothAlwaysUsageDescription'], contains(expected[0]));
      expect(texts['NSHealthShareUsageDescription'], contains(expected[1]));
    });
  }

  test('T74.11 Info.plist lists the three languages', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final m = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>(.*?)</array>',
      dotAll: true,
    ).firstMatch(plist);
    expect(m, isNotNull);
    final languages = RegExp(r'<string>(\w+)</string>')
        .allMatches(m!.group(1)!)
        .map((e) => e.group(1))
        .toList();
    expect(languages, ['de', 'en', 'es']);
  });

  test('T74.11 the Xcode project knows the languages and the files', () {
    final project = File('ios/Runner.xcodeproj/project.pbxproj')
        .readAsStringSync();
    final regions = RegExp(
      r'knownRegions = \((.*?)\);',
      dotAll: true,
    ).firstMatch(project)!.group(1)!;
    for (final language in ['de', 'en', 'es']) {
      expect(regions, contains(language));
      expect(
        project,
        contains('$language.lproj/InfoPlist.strings'),
        reason: language,
      );
    }
    expect(project, contains('InfoPlist.strings in Resources'));
  });
}
