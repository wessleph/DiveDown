// T74.7: country names of the site suggestions in the app language
// (ADR 0009, ui-spec §5.4).
import 'package:divedown/domain/sites/country_names_de.dart';
import 'package:divedown/domain/sites/country_names_en.dart';
import 'package:divedown/domain/sites/country_names_es.dart';
import 'package:divedown/domain/sites/site_suggestions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const site = CatalogueSite(
    id: 'x',
    name: 'SS Thistlegorm',
    region: 'South Sinai',
    countryCode: 'EG',
    lat: 27.8,
    lon: 33.9,
  );

  test('T74.7 place in English, Spanish, German', () {
    const s = CatalogueSiteSuggestion(site);
    expect(s.placeIn('en'), 'South Sinai, Egypt');
    expect(s.placeIn('es'), 'South Sinai, Egipto');
    expect(s.placeIn('de'), 'South Sinai, Ägypten');
  });

  test('T74.7 every country has an English and a Spanish name', () {
    expect(countryNamesEn.keys.toSet(), countryNamesDe.keys.toSet());
    expect(countryNamesEs.keys.toSet(), countryNamesDe.keys.toSet());
    expect(countryName('DE', 'en'), 'Germany');
    expect(countryName('DE', 'es'), 'Alemania');
    expect(countryName('ES', 'es'), 'España');
    expect(countryName('xx', 'en'), 'xx');
  });
}
