// T76.14: the share card in imperial units (ui-spec §5.16, §6).
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/share/share_card.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dive = Dive(
    diverId: 'd',
    number: 42,
    siteName: 'Elphinstone',
    source: DiveSource.manual,
    start: DateTime.utc(2026, 11, 14, 12, 42),
    durationS: 2820,
    maxDepthM: 18.4,
    minTemperatureC: 21,
  );

  test('T76.14 figures and depth axis in feet, the same fields', () {
    final metric = shareCardContent(dive);
    final c = shareCardContent(dive, units: const UnitFormatter.imperial());

    expect([for (final f in c.figures) f.value], ['60 ft', '47 min', '70 °F']);
    expect(
      [for (final f in c.figures) f.kind],
      [for (final f in metric.figures) f.kind],
    );
    expect(
      [for (final t in c.depthTicks) t.label],
      ['0 ft', '20', '40', '60', '80'],
    );
    expect(c.depthScaleM, closeTo(80 * 0.3048, 1e-9));
    expect(c.depthTicks.last.position, closeTo(80 * 0.3048, 1e-9));
    expect(
      [for (final t in c.timeTicks) t.label],
      [for (final t in metric.timeTicks) t.label],
    );
  });
}
