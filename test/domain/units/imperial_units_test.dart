// T76.1, T76.3: imperial units (ui-spec §3, §5.1, ADR 0010).
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ft = UnitFormatter.imperial(decimalSeparator: '.', airName: 'Air');
  const ftDe = UnitFormatter.imperial();
  const m = UnitFormatter.metric();

  group('T76.1 imperial', () {
    test('depth in whole feet', () {
      expect(ft.depth(18.4), '60 ft');
      expect(ft.depth(0), '0 ft');
    });

    test('depth: number and unit apart', () {
      expect(ft.depthParts(18.4), (value: '60', unit: 'ft'));
    });

    test('temperature', () {
      expect(ft.temperature(21), '70 °F');
      expect(ft.temperature(-1), '30 °F');
    });

    test('temperature with one decimal', () {
      expect(ft.temperatureFine(21.4), '70.5 °F');
      expect(ftDe.temperatureFine(21.4), '70,5 °F');
    });

    test('pressure', () => expect(ft.pressure(200), '2901 psi'));

    test('start and end pressure', () {
      expect(ft.pressureRange(200, 60), '2901 → 870 psi');
    });

    test('ambient pressure', () {
      expect(ft.ambient(2.8), '2.8 ata');
      expect(ft.ambient(5), '4.9 ata');
    });

    test('air consumption', () {
      expect(ft.sac(17.6), '0.62 cuft/min');
      expect(ftDe.sac(17.6), '0,62 cuft/min');
    });

    test('gas used', () {
      expect(ft.usedGas(696), '24.6 cuft');
      expect(ftDe.usedGas(696), '24,6 cuft');
    });

    test('lead', () {
      expect(ft.weight(6), '13.2 lb');
      expect(ft.weight(0), '0 lb');
      expect(ftDe.weight(6), '13,2 lb');
    });

    // Guards: green before T76, too.
    test(
      'tank size without working pressure stays in litres, duration as before',
      () {
        expect(ft.volume(11.1), '11.1 l');
        expect(ft.duration(2820), '47 min');
        expect(ft.underwater(7 * 3600 + 40 * 60), '7 h 40 min');
      },
    );
  });

  group('T76.1 metric as before', () {
    // Guard: green before T76, too.
    test('the known texts', () {
      expect(m.depth(18.4), '18,4 m');
      expect(m.temperature(21), '21 °C');
      expect(m.pressure(200), '200 bar');
      expect(m.sac(17.6), '17,6 l/min');
      expect(m.volume(12), '12 l');
    });

    test('the texts that were put together on the screens', () {
      expect(m.depthParts(18.4), (value: '18,4', unit: 'm'));
      expect(m.temperatureFine(21.4), '21,4 °C');
      expect(m.pressureRange(200, 60), '200 → 60 bar');
      expect(m.ambient(2.84), '2,8 bar');
      expect(m.usedGas(696.4), '696 l');
      expect(m.usedGas(1696), '1.696 l');
      expect(
        const UnitFormatter.metric(decimalSeparator: '.').usedGas(1696),
        '1,696 l',
      );
      expect(m.weight(6), '6 kg');
      expect(m.weight(6.5), '6,5 kg');
    });
  });

  group('T76.1 conversion', () {
    test('to SI', () {
      expect(ft.toSi(Quantity.depth, 60), closeTo(18.288, 1e-9));
      expect(ft.toSi(Quantity.temperature, 75), closeTo(23.888889, 1e-6));
      expect(ft.toSi(Quantity.pressure, 3000), closeTo(206.8427, 1e-3));
      expect(ft.toSi(Quantity.weight, 13), closeTo(5.896701, 1e-6));
    });

    test('there and back', () {
      for (final q in Quantity.values) {
        expect(ft.fromSi(q, ft.toSi(q, 42)), closeTo(42, 1e-9), reason: '$q');
      }
    });

    test('metric numbers stay the same', () {
      for (final q in Quantity.values) {
        expect(m.toSi(q, 18.4), 18.4, reason: '$q');
        expect(m.fromSi(q, 18.4), 18.4, reason: '$q');
      }
    });
  });

  test('T76.3 suggestion by region', () {
    for (final r in ['US', 'LR', 'MM']) {
      expect(unitSystemForRegion(r), UnitSystem.imperial, reason: r);
    }
    for (final r in ['CH', 'GB', 'CA', 'MX', '', null]) {
      expect(unitSystemForRegion(r), UnitSystem.metric, reason: '$r');
    }
  });
}
