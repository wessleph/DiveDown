// T74.2: the app language from the phone's languages and the setting
// (ADR 0009, ui-spec §5.11).
import 'package:divedown/app/app_locale.dart';
import 'package:divedown/domain/settings/app_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Locale device(List<Locale> locales) =>
      resolveAppLocale(locales, AppLanguage.system);

  test('T74.2 the region does not matter', () {
    expect(device(const [Locale('es', 'MX')]), const Locale('es'));
    expect(device(const [Locale('en', 'GB')]), const Locale('en'));
    expect(device(const [Locale('de', 'AT')]), const Locale('de'));
  });

  test('T74.2 other languages: English', () {
    expect(device(const [Locale('fr', 'FR')]), const Locale('en'));
    expect(device(const []), const Locale('en'));
  });

  test('T74.2 the first supported language in the phone list wins', () {
    expect(
      device(const [Locale('fr', 'FR'), Locale('es', 'ES'), Locale('de')]),
      const Locale('es'),
    );
  });

  test('T74.2 the setting wins over the phone', () {
    const phone = [Locale('de', 'DE')];
    expect(resolveAppLocale(phone, AppLanguage.en), const Locale('en'));
    expect(resolveAppLocale(phone, AppLanguage.es), const Locale('es'));
    expect(
      resolveAppLocale(const [Locale('fr')], AppLanguage.de),
      const Locale('de'),
    );
  });
}
