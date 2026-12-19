// T74.1: English and Spanish have every German text, with the same
// placeholders (ADR 0009, ui-spec §9).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _arb(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync())
        as Map<String, dynamic>;

/// The texts without metadata (`@key`, `@@locale`).
Map<String, String> _texts(Map<String, dynamic> arb) => {
  for (final e in arb.entries)
    if (!e.key.startsWith('@')) e.key: e.value as String,
};

/// Placeholder names in an ICU message: `{count}`, `{count, plural, …}`,
/// not the branches `=1{…}` and `other{…}`.
Set<String> _placeholders(String text) => {
  for (final m in RegExp(r'(?<!\w)\{(\w+)\s*[,}]').allMatches(text))
    m.group(1)!,
};

/// Texts that may be the same as in German: names, units, symbols.
const _sameEverywhere = {
  'appTitle',
  'valueMissing',
  'shareCardBrand',
  'settingsLibdc',
  'tourAddHealth',
  'sourceAppleHealth',
  'importSourceHealth',
  'equipmentNameHint',
  // The same word in English.
  'settingsName',
  'welcomeName',
  'settingsThemeSystem',
  'settingsVersion',
  'pinField',
  'diveKindDrift',
  'sharePosition',
  'partnerRoleBuddy',
  'partnerRoleGuide',
  'partnerNameField',
  // The same word in all three languages (T76).
  'unitsImperial',
  'exportFilePrefix',
};

/// A text is a copy if, without its placeholders, it has a word of four or
/// more letters and is not one of [_sameEverywhere].
bool _mayBeSame(String key, String text) =>
    _sameEverywhere.contains(key) ||
    !RegExp(r'[A-Za-zÄÖÜäöüß]{4,}')
        .hasMatch(text.replaceAll(RegExp(r'\{\w+\}'), ''));

void main() {
  final de = _texts(_arb('de'));

  for (final language in ['en', 'es']) {
    group('app_$language.arb', () {
      late Map<String, dynamic> arb;
      late Map<String, String> texts;

      setUpAll(() {
        arb = _arb(language);
        texts = _texts(arb);
      });

      test('T74.1 locale is $language', () {
        expect(arb['@@locale'], language);
      });

      test('T74.1 same keys as German', () {
        expect(texts.keys.toSet().difference(de.keys.toSet()), isEmpty);
        expect(de.keys.toSet().difference(texts.keys.toSet()), isEmpty);
      });

      test('T74.1 same placeholders, nothing empty', () {
        for (final key in de.keys) {
          final text = texts[key];
          expect(text, isNotNull, reason: key);
          expect(text!.trim(), isNotEmpty, reason: key);
          expect(_placeholders(text), _placeholders(de[key]!), reason: key);
        }
      });

      test('T74.1 nothing just copied from German', () {
        final copied = [
          for (final key in de.keys)
            if (texts[key] == de[key] && !_mayBeSame(key, de[key]!)) key,
        ];
        expect(copied, isEmpty);
      });
    });
  }
}
