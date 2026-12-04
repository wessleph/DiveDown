// T74.5, T74.6: decimal separator and gas name from the app language
// (ADR 0009, ui-spec §3).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const en = UnitFormatter.metric(decimalSeparator: '.', airName: 'Air');
  const es = UnitFormatter.metric(decimalSeparator: ',', airName: 'Aire');
  const de = UnitFormatter.metric();

  test('T74.5 English uses a point', () {
    expect(en.depth(18.4), '18.4 m');
    expect(en.sac(18), '18.0 l/min');
    expect(en.volume(11.1), '11.1 l');
    expect(UnitFormatter.trimmed(18.4, 1, decimalSeparator: '.'), '18.4');
  });

  test('T74.5 Spanish and German keep the comma', () {
    expect(es.depth(18.4), '18,4 m');
    expect(de.depth(18.4), '18,4 m');
    expect(UnitFormatter.trimmed(18.4, 1), '18,4');
  });

  test('T74.6 gas names', () {
    expect(en.gas(const GasMix(o2: 0.21)), 'Air');
    expect(es.gas(const GasMix(o2: 0.21)), 'Aire');
    expect(de.gas(const GasMix(o2: 0.21)), 'Luft');
    expect(en.gas(const GasMix(o2: 0.32)), 'EAN32');
    expect(es.gas(const GasMix(o2: 0.21, he: 0.35)), 'Tx 21/35');
  });
}
