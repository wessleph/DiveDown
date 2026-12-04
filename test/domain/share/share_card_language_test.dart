// T74.9: date and figures of the share card in the app language
// (ADR 0009, ui-spec §5.16).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/share/share_card.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

final _dive = Dive(
  diverId: 'd',
  number: 42,
  siteName: 'Elphinstone',
  source: DiveSource.manual,
  start: DateTime.utc(2026, 11, 14, 12, 42),
  durationS: 2820,
  maxDepthM: 18.4,
  minTemperatureC: 23,
);

void main() {
  test('T74.9 English: date and point', () {
    final c = shareCardContent(
      _dive,
      datePattern: 'd MMM yyyy',
      locale: 'en',
      units: const UnitFormatter.metric(decimalSeparator: '.'),
    );
    expect(c.date, '14 Nov 2026');
    expect(c.figures.first.value, '18.4 m');
  });

  test('T74.9 Spanish: date and comma', () {
    final c = shareCardContent(
      _dive,
      datePattern: 'dd/MM/yyyy',
      locale: 'es',
      units: const UnitFormatter.metric(airName: 'Aire'),
    );
    expect(c.date, '14/11/2026');
    expect(c.figures.first.value, '18,4 m');
  });
}
