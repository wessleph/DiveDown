// T76.11: the depth axis in round metres or round feet (ui-spec §6).
import 'package:divedown/domain/units/depth_axis.dart';
import 'package:divedown/domain/units/unit_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const ft = UnitFormatter.imperial();
  const m = UnitFormatter.metric();

  List<int> range(int end, int step) => [
    for (var i = 0; i <= end; i += step) i,
  ];

  for (final (depth, end, step) in [
    (3.0, 20, 10),
    (12.0, 40, 10),
    (18.4, 80, 20),
    (40.0, 140, 20),
    (60.0, 200, 50),
  ]) {
    test('T76.11 imperial, $depth m: 0 to $end ft every $step ft', () {
      final axis = depthAxis(depth, ft);
      final feet = range(end, step);
      expect(
        [for (final t in axis.ticks) t.label],
        [for (final f in feet) '$f ft'],
      );
      // The lines lie on the feet, not on rounded metres.
      for (final (i, f) in feet.indexed) {
        expect(axis.ticks[i].depthM, closeTo(f * 0.3048, 1e-9));
      }
      expect(axis.scaleM, closeTo(end * 0.3048, 1e-9));
    });
  }

  for (final (depth, end, step) in [
    (3.0, 5, 5),
    (12.0, 15, 5),
    (18.4, 20, 10),
    (40.0, 40, 10),
  ]) {
    test('T76.11 metric as before, $depth m: 0 to $end m every $step m', () {
      final axis = depthAxis(depth, m);
      expect(
        [for (final t in axis.ticks) t.label],
        [for (final d in range(end, step)) '$d m'],
      );
      expect(axis.scaleM, end);
    });
  }

  test('T76.11 the deepest point is never below the axis', () {
    for (final units in [ft, m]) {
      for (var d = 1.0; d <= 350; d += 0.7) {
        expect(depthAxis(d, units).scaleM, greaterThanOrEqualTo(d));
      }
    }
  });
}
