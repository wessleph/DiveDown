/// Which curve a label on the right of the profile belongs to.
enum AxisCurve { temperature, pressure, sac, pulse }

/// A label on the right of the profile; [y] from the top of the plot.
typedef AxisLabel = ({AxisCurve curve, String text, double y});

/// Room for the labels on the right of the plot, in dp.
const profileRightAxis = 34.0;

/// The labels on the right of a plot [height] dp high: lowest and highest
/// value of every curve that is on, with the unit (ui-spec §6, T55.1).
/// Labels that would overlap are moved apart (T55.2).
List<AxisLabel> rightAxisLabels({
  required double height,
  ({double lo, double hi})? temperature,
  double? pressureMax,
  double? sacMax,
  ({int lo, int hi})? pulse,
}) => throw UnimplementedError();
