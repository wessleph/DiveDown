import 'package:clock/clock.dart';

import '../dive/dive.dart';
import 'imported_dive.dart';

// Plausibility limits for every import source (security.md G1/A1). All
// limits are inclusive (T1.10).
const maxDepthLimitM = 350.0;
const maxDurationS = 24 * 60 * 60;
const minTemperatureLimitC = -5.0;
const maxTemperatureLimitC = 45.0;
const maxPressureLimitBar = 400.0;
const maxSamplesPerDive = 100000;

/// Without a UTC instant the wall clock may be up to this far ahead of UTC
/// (largest time zone, UTC+14) before a dive counts as in the future.
const _maxClockAhead = Duration(hours: 14);

enum RejectReason {
  depthOutOfRange,
  durationOutOfRange,
  startInFuture,
  tooManySamples,
}

/// What was changed to make an accepted dive plausible.
class PlausibilityWarnings {
  const PlausibilityWarnings({
    this.samplesDropped = 0,
    this.pressuresDropped = 0,
    this.samplesReordered = false,
  });

  /// Samples removed for depth or temperature out of range, or duplicates.
  final int samplesDropped;

  /// Pressure values removed; their samples stay.
  final int pressuresDropped;

  /// Samples were not in rising time order and got sorted.
  final bool samplesReordered;

  bool get isEmpty =>
      samplesDropped == 0 && pressuresDropped == 0 && !samplesReordered;

  /// Samples or pressure values were taken out; sorting alone is not
  /// (ui-spec §5.9, T53.3).
  bool get removedValues => samplesDropped > 0 || pressuresDropped > 0;
}

sealed class PlausibilityResult {
  const PlausibilityResult();
}

class Plausible extends PlausibilityResult {
  const Plausible(this.dive, {this.warnings = const PlausibilityWarnings()});

  /// The dive with implausible samples and values removed.
  final ImportedDive dive;
  final PlausibilityWarnings warnings;
}

class Implausible extends PlausibilityResult {
  const Implausible(this.reason);

  final RejectReason reason;
}

/// Checks a dive against the limits; uses `clock` for „not in the future“.
PlausibilityResult checkPlausibility(ImportedDive dive) {
  if (!_depthOk(dive.maxDepthM)) {
    return const Implausible(RejectReason.depthOutOfRange);
  }
  if (dive.durationS < 0 || dive.durationS > maxDurationS) {
    return const Implausible(RejectReason.durationOutOfRange);
  }
  if (_inFuture(dive)) return const Implausible(RejectReason.startInFuture);
  if (dive.samples.length > maxSamplesPerDive) {
    return const Implausible(RejectReason.tooManySamples);
  }

  final original = dive.samples;
  var reordered = false;
  for (var i = 1; i < original.length; i++) {
    if (original[i].timeS < original[i - 1].timeS) reordered = true;
  }
  // Stable sort keeps the first of two samples with the same time.
  final sorted = [...original]..sort((a, b) => a.timeS.compareTo(b.timeS));

  var dropped = 0;
  var pressuresDropped = 0;
  final kept = <DiveSample>[];
  for (final s in sorted) {
    final duplicate = kept.isNotEmpty && kept.last.timeS == s.timeS;
    final temp = s.temperatureC;
    // Written as „not inside“, so NaN is caught too (K11, T47.6).
    final badTemp = temp != null && !_temperatureOk(temp);
    if (duplicate || s.timeS < 0 || !_depthOk(s.depthM) || badTemp) {
      dropped++;
      continue;
    }
    // One value per tank and time: the database allows no second (T47.6).
    final tanksSeen = <int>{};
    final pressures = [
      for (final p in s.pressures)
        if (_pressureOk(p.pressureBar) && tanksSeen.add(p.tankIndex)) p,
    ];
    pressuresDropped += s.pressures.length - pressures.length;
    kept.add(
      pressures.length == s.pressures.length
          ? s
          : DiveSample(
              timeS: s.timeS,
              depthM: s.depthM,
              temperatureC: s.temperatureC,
              pressures: pressures,
              heartRate: s.heartRate,
              ndlS: s.ndlS,
              decoCeilingM: s.decoCeilingM,
              decoTimeS: s.decoTimeS,
              gasIndex: s.gasIndex,
            ),
    );
  }

  return Plausible(
    _withCheckedHeader(dive, kept),
    warnings: PlausibilityWarnings(
      samplesDropped: dropped,
      pressuresDropped: pressuresDropped,
      samplesReordered: reordered,
    ),
  );
}

bool _depthOk(double m) => m >= 0 && m <= maxDepthLimitM;

bool _temperatureOk(double c) =>
    c >= minTemperatureLimitC && c <= maxTemperatureLimitC;

bool _pressureOk(double bar) => bar >= 0 && bar <= maxPressureLimitBar;

/// Largest tank volume taken as plausible (twin sets and sidemount stay).
const maxTankVolumeL = 50.0;

/// [dive] with [samples], and header and tank values that are out of range
/// replaced (K11, T47.6): temperatures from the kept samples, else none;
/// mean depth and tank values out of range are left empty.
ImportedDive _withCheckedHeader(ImportedDive dive, List<DiveSample> samples) {
  final temps = [for (final s in samples) ?s.temperatureC];
  double? temperature(double? header, bool min) {
    if (header != null && _temperatureOk(header)) return header;
    if (temps.isEmpty) return null;
    return temps.reduce((a, b) => min ? (a < b ? a : b) : (a > b ? a : b));
  }

  final avg = dive.avgDepthM;
  return dive.checked(
    samples: samples,
    avgDepthM: avg != null && _depthOk(avg) ? avg : null,
    minTemperatureC: temperature(dive.minTemperatureC, true),
    maxTemperatureC: temperature(dive.maxTemperatureC, false),
    tanks: [
      for (final t in dive.tanks)
        DiveTank(
          index: t.index,
          workingPressureBar: t.workingPressureBar,
          volumeL: switch (t.volumeL) {
            final v? when v > 0 && v <= maxTankVolumeL => v,
            _ => null,
          },
          startPressureBar: switch (t.startPressureBar) {
            final b? when _pressureOk(b) => b,
            _ => null,
          },
          endPressureBar: switch (t.endPressureBar) {
            final b? when _pressureOk(b) => b,
            _ => null,
          },
          gas: t.gas,
        ),
    ],
  );
}

bool _inFuture(ImportedDive dive) {
  final now = clock.now().toUtc();
  if (dive.startInstant case final instant?) return instant.isAfter(now);
  final s = dive.start;
  final wall = DateTime.utc(s.year, s.month, s.day, s.hour, s.minute, s.second);
  return wall.isAfter(now.add(_maxClockAhead));
}
