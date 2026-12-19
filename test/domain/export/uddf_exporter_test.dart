import 'package:divedown/domain/certification/certification.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/export/uddf_exporter.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

void main() {
  test('exports valid UDDF 3.2.1 XML with profiles, tanks, sites and certs', () {
    final dive = Dive(
      id: 'dive-1',
      diverId: 'diver-1',
      number: 7,
      source: DiveSource.diveComputer,
      start: DateTime.utc(2026, 8, 15, 9, 30),
      utcOffsetS: 7200,
      durationS: 2400,
      maxDepthM: 22.5,
      avgDepthM: 14.0,
      minTemperatureC: 20.0,
      maxTemperatureC: 24.0,
      siteName: 'Ras & Reef <North>',
      siteLat: 27.721,
      siteLon: 34.254,
      rating: 4,
      notes: 'Clear water & turtles',
      partners: const [Partner(name: 'Anna')],
      tanks: const [
        DiveTank(
          index: 0,
          volumeL: 12,
          startPressureBar: 200,
          endPressureBar: 70,
          gas: GasMix(o2: 0.32),
        ),
      ],
      samples: const [
        DiveSample(
          timeS: 0,
          depthM: 0.5,
          temperatureC: 24.0,
          pressures: [TankPressure(tankIndex: 0, pressureBar: 200)],
          heartRate: 80,
          ndlS: 5940,
        ),
        DiveSample(
          timeS: 1200,
          depthM: 22.5,
          temperatureC: 20.0,
          pressures: [TankPressure(tankIndex: 0, pressureBar: 130)],
        ),
      ],
    );

    final raw = exportDivesToUddf(
      diver: const Diver(id: 'diver-1', name: 'Philipp', firstDiveNumber: 1),
      dives: [dive],
      equipment: const [
        Equipment(
          id: 'eq-1',
          diverId: 'diver-1',
          kind: EquipmentKind.bcd,
          name: 'XDeep Zen',
        ),
      ],
      certifications: [
        Certification(
          id: 'c-1',
          organization: 'PADI',
          name: 'AOWD',
          number: '12345',
          issuedOn: DateTime.utc(2023, 5, 10),
        ),
      ],
      equipmentIdsByDive: const {
        'dive-1': ['eq-1'],
      },
      appVersion: '1.3.0',
      generatedAt: DateTime.utc(2026, 12, 19, 12, 0),
    );

    // Must parse as strictly valid XML.
    final doc = XmlDocument.parse(raw);
    expect(doc.rootElement.name.local, 'uddf');
    expect(doc.rootElement.getAttribute('version'), '3.2.1');
    expect(doc.findAllElements('firstname').first.innerText, 'Philipp');
    expect(
      doc.findAllElements('site').single.getElement('name')?.innerText,
      'Ras & Reef <North>',
    );
    expect(
      doc
          .findAllElements('certification')
          .single
          .getElement('level')
          ?.innerText,
      'AOWD',
    );
    expect(doc.findAllElements('waypoint'), hasLength(2));
    // SI unit checks: 12 L = 0.0120 m³, 200 bar = 20000000 Pa, 20 °C = 293.15 K
    expect(doc.findAllElements('tankvolume').single.innerText, '0.0120');
    expect(
      doc.findAllElements('tankpressurebegin').single.innerText,
      '20000000',
    );
    expect(doc.findAllElements('lowesttemperature').single.innerText, '293.15');
    expect(
      doc.findAllElements('datetime').map((e) => e.innerText),
      contains('2026-08-15T09:30:00+02:00'),
    );
  });
}
