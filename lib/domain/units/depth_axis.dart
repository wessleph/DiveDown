import 'unit_formatter.dart';

/// The depth axis of the profile and the share card (ui-spec §6): its
/// lowest point in metres and the marks with their labels.
typedef DepthAxis = ({
  double scaleM,
  List<({double depthM, String label})> ticks,
});

/// The axis for a dive to [maxDepthM] in the units of [units] (T76.11).
DepthAxis depthAxis(double maxDepthM, UnitFormatter units) =>
    throw UnimplementedError('T76.11');
