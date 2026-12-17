import '../../domain/units/unit_formatter.dart';

/// Which curve a label on the right of the profile belongs to.
enum AxisCurve { temperature, pressure, sac, pulse }

/// A label on the right of the profile; [y] from the top of the plot.
typedef AxisLabel = ({AxisCurve curve, String text, double y});

/// Room for the labels on the right of the plot, in dp: metric, and
/// imperial for „0.86 cuft/min“ (T76.13).
const profileRightAxis = 66.0;
const profileRightAxisImperial = 76.0;

/// Centres of two labels are at least this far apart.
const _labelGap = 12.0;

/// The labels on the right of a plot [height] dp high: lowest and highest
/// value of every curve that is on, with the unit (ui-spec §6, T55.1).
/// Labels that would overlap are moved apart (T55.2).
List<AxisLabel> rightAxisLabels({
  required double height,
  ({double lo, double hi})? temperature,
  double? pressureMax,
  double? sacMax,
  ({int lo, int hi})? pulse,
  UnitFormatter units = const UnitFormatter.metric(),
}) {
  String degrees(double celsius) =>
      '${units.fromSi(Quantity.temperature, celsius).round()}°';
  final labels = <AxisLabel>[
    if (temperature case (:final lo, :final hi)) ...[
      (curve: AxisCurve.temperature, text: degrees(hi), y: 0),
      (curve: AxisCurve.temperature, text: degrees(lo), y: height * 0.5),
    ],
    if (pressureMax != null) ...[
      (curve: AxisCurve.pressure, text: units.pressure(pressureMax), y: 0),
      (curve: AxisCurve.pressure, text: units.pressure(0), y: height),
    ],
    if (sacMax != null) ...[
      (curve: AxisCurve.sac, text: units.sac(sacMax), y: height * 0.4),
      (curve: AxisCurve.sac, text: '0 ${units.sacUnit}', y: height),
    ],
    if (pulse case (:final lo, :final hi)) ...[
      (curve: AxisCurve.pulse, text: '$hi /min', y: height * 0.5),
      (curve: AxisCurve.pulse, text: '$lo /min', y: height),
    ],
  ];

  // From the top down, then from the bottom up, so all stay inside.
  final order = [for (var i = 0; i < labels.length; i++) i]
    ..sort((a, b) {
      final byY = labels[a].y.compareTo(labels[b].y);
      return byY != 0 ? byY : a.compareTo(b);
    });
  final ys = [for (final l in labels) l.y];
  var next = _labelGap / 2;
  for (final i in order) {
    if (ys[i] < next) ys[i] = next;
    next = ys[i] + _labelGap;
  }
  var last = height - _labelGap / 2;
  for (final i in order.reversed) {
    if (ys[i] > last) ys[i] = last;
    last = ys[i] - _labelGap;
  }
  return [
    for (final (i, l) in labels.indexed)
      (curve: l.curve, text: l.text, y: ys[i]),
  ];
}
