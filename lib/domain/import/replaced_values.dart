import '../dive/dive.dart';

/// What stays of a stored dive when an import replaces it (T79, ui-spec
/// §5.9). The app does not know who entered a stored value, so its kind
/// decides: the tank itself (size, working pressure, gas) stays like site and
/// notes, measured values come from the import and only fill up from [old].

/// The tanks to store. Only the first one is merged, the form edits no other.
List<DiveTank> mergeTanks(List<DiveTank> old, List<DiveTank> fresh) {
  if (fresh.isEmpty) return old;
  final oldFirst = _first(old);
  if (oldFirst == null) return fresh;
  final freshFirst = _first(fresh);
  return [
    freshFirst == null ? oldFirst : _mergeTank(oldFirst, freshFirst),
    ...fresh.where((t) => t.index != 0),
  ];
}

DiveTank? _first(List<DiveTank> tanks) =>
    tanks.where((t) => t.index == 0).firstOrNull;

DiveTank _mergeTank(DiveTank old, DiveTank fresh) {
  // The working pressure belongs to the size.
  final size = old.volumeL != null ? old : fresh;
  final (start, end) = mergeRange(
    oldHigh: old.startPressureBar,
    oldLow: old.endPressureBar,
    high: fresh.startPressureBar,
    low: fresh.endPressureBar,
    // The form refuses equal pressures too.
    equalFits: false,
  );
  return DiveTank(
    index: fresh.index,
    volumeL: size.volumeL,
    workingPressureBar: size.workingPressureBar,
    startPressureBar: start,
    endPressureBar: end,
    gas: old.gas ?? fresh.gas,
  );
}

/// [high] and [low] of the import, filled up from the old values. An old
/// value that does not fit the new one is left out.
(double? high, double? low) mergeRange({
  required double? oldHigh,
  required double? oldLow,
  required double? high,
  required double? low,
  bool equalFits = true,
}) {
  if (high == null && low == null) return (oldHigh, oldLow);
  bool fits(double? high, double? low) =>
      high == null || low == null || low < high || (equalFits && low == high);
  return (
    high ?? (fits(oldHigh, low) ? oldHigh : null),
    low ?? (fits(high, oldLow) ? oldLow : null),
  );
}

/// The mean depth of the import, else the old one if it fits [maxDepthM].
double? mergeAvgDepth(
  double? old,
  double? fresh, {
  required double maxDepthM,
}) => fresh ?? (old != null && old <= maxDepthM ? old : null);
