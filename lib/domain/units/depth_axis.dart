import 'dart:math' as math;

import 'unit_formatter.dart';

/// The depth axis of the profile and the share card (ui-spec §6): its
/// lowest point in metres and the marks with their labels.
typedef DepthAxis = ({
  double scaleM,
  List<({double depthM, String label})> ticks,
});

/// The axis for a dive to [maxDepthM] in the units of [units] (T76.11).
/// The marks are round metres or round feet, never converted ones.
DepthAxis depthAxis(double maxDepthM, UnitFormatter units) {
  final imperial = units.system == UnitSystem.imperial;
  final max = math.max(
    imperial ? 20.0 : 5.0,
    units.fromSi(Quantity.depth, maxDepthM),
  );
  final step = switch (max) {
    _ when !imperial => max <= 15 ? 5 : 10,
    <= 50 => 10,
    <= 160 => 20,
    _ => 50,
  };
  // The tiny margin keeps 40 ft, stored as 12,192 m, on the 40 ft line.
  final steps = (max / step - 1e-9).ceil();
  double metres(int i) => units.toSi(Quantity.depth, (i * step).toDouble());
  return (
    scaleM: math.max(metres(steps), maxDepthM),
    ticks: [
      for (var i = 0; i <= steps; i++)
        (depthM: metres(i), label: '${i * step} ${units.depthUnit}'),
    ],
  );
}
