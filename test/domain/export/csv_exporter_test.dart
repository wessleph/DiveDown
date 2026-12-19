import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/export/csv_exporter.dart';
import 'package:divedown/domain/partner/partner.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final sampleDive = Dive(
    id: 'dive-1',
    diverId: 'diver-1',
    number: 42,
    source: DiveSource.diveComputer,
    start: DateTime.utc(2026, 8, 15, 9, 30),
    durationS: 2700,
    maxDepthM: 25.0,
    avgDepthM: 15.0,
    minTemperatureC: 24.0,
    maxTemperatureC: 27.0,
    waterType: WaterType.salt,
    weightKg: 6.0,
    visibility: WaterVisibility.excellent,
    current: WaterCurrent.light,
    kinds: const {DiveKind.reef, DiveKind.drift},
    siteName: 'Elphinstone, North',
    siteLat: 25.323,
    siteLon: 34.861,
    rating: 5,
    notes: '=SUM(A1:A2) "great"',
    tanks: const [
      DiveTank(
        index: 0,
        volumeL: 12,
        startPressureBar: 200,
        endPressureBar: 60,
        gas: GasMix(o2: 0.32),
      ),
    ],
    partners: const [
      Partner(name: 'Anna'),
      Partner(name: 'Marco'),
    ],
  );

  test('exports metric CSV with UTF-8 BOM, quoting and formula guard', () {
    final csv = exportDivesToCsv(
      [sampleDive],
      equipmentByDive: const {
        'dive-1': ['Wing', '5mm Suit'],
      },
    );
    expect(csv.startsWith('\uFEFF'), isTrue);
    final lines = csv.trim().split('\n');
    expect(lines, hasLength(2));
    expect(lines[0], contains('Max Depth (m)'));
    expect(lines[0], contains('Start Pressure (bar)'));
    expect(lines[1], contains('42,2026-08-15,09:30,"Elphinstone, North"'));
    // Leading '=' neutralized against spreadsheet formula injection.
    expect(lines[1], contains('"\'=SUM(A1:A2) ""great"""'));
    expect(lines[1], contains('Anna; Marco'));
    expect(lines[1], contains('Wing; 5mm Suit'));
  });

  test('converts values when imperial units are selected', () {
    final csv = exportDivesToCsv([sampleDive], units: UnitSystem.imperial);
    final lines = csv.trim().split('\n');
    expect(lines[0], contains('Max Depth (ft)'));
    expect(lines[0], contains('Min Temp (F)'));
    expect(lines[0], contains('Start Pressure (psi)'));
    // 25.0 m ≈ 82.0 ft, 24.0 C = 75.2 F, 200 bar ≈ 2901 psi
    expect(lines[1], contains(',82.0,'));
    expect(lines[1], contains(',75.2,'));
    expect(lines[1], contains(',2901,'));
  });
}
