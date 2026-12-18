import '../dive/dive.dart';
import 'profile_stats.dart';

/// Why no SAC value can be given (design.md §6).
enum SacMissing { pressure, volume, duration, depth }

/// SAC over one fixed minute of the dive (T7.3); the last one can be shorter.
class SacSegment {
  const SacSegment(this.startS, this.endS, this.litresPerMinute);

  final int startS;
  final int endS;

  /// l/min at surface pressure, never negative.
  final double litresPerMinute;
}

class SacResult {
  const SacResult.value(double this.litresPerMinute) : missing = null;
  const SacResult.missing(SacMissing this.missing) : litresPerMinute = null;

  /// Surface air consumption in l/min, null when [missing] is set.
  final double? litresPerMinute;
  final SacMissing? missing;
}

/// Surface air consumption (SAC), never stored (ADR 0004).
///
/// SAC = (Δp × V) / (duration × mean ambient pressure), with 1,0 bar at the
/// surface and 10,05 kPa/m in salt water or 9,81 kPa/m in fresh water.
class SacCalculator {
  const SacCalculator();

  /// Average SAC of one tank from its start and end pressure.
  /// The mean depth is [Dive.avgDepthM], else the mean of the samples.
  SacResult average(Dive dive, {int tankIndex = 0}) {
    final tank = dive.tanks.where((t) => t.index == tankIndex).firstOrNull;
    final start = tank?.startPressureBar;
    final end = tank?.endPressureBar;
    if (tank == null ||
        start == null ||
        end == null ||
        !start.isFinite ||
        !end.isFinite ||
        start <= end) {
      return const SacResult.missing(SacMissing.pressure);
    }
    final volume = tank.volumeL;
    if (volume == null || !volume.isFinite || volume <= 0) {
      return const SacResult.missing(SacMissing.volume);
    }
    if (dive.durationS <= 0) {
      return const SacResult.missing(SacMissing.duration);
    }
    final meanDepth = dive.avgDepthM ?? meanDepthFromSamples(dive.samples);
    if (meanDepth == null || !meanDepth.isFinite || meanDepth < 0) {
      return const SacResult.missing(SacMissing.depth);
    }

    final ambient = ambientPressureBar(meanDepth, dive.waterType);
    if (!ambient.isFinite || ambient <= 0) {
      return const SacResult.missing(SacMissing.depth);
    }
    final minutes = dive.durationS / 60;
    return SacResult.value((start - end) * volume / (minutes * ambient));
  }

  /// The SAC curve of one tank from its pressure samples, in fixed
  /// one-minute segments (ui-spec §6: step line). Empty without pressure
  /// samples or tank size.
  List<SacSegment> segments(Dive dive, {int tankIndex = 0}) {
    final volume = dive.tanks
        .where((t) => t.index == tankIndex)
        .firstOrNull
        ?.volumeL;
    if (volume == null || !volume.isFinite || volume <= 0) return const [];
    final times = <int>[];
    final pressures = <double>[];
    for (final s in dive.samples) {
      for (final p in s.pressures) {
        if (p.tankIndex == tankIndex && p.pressureBar.isFinite) {
          times.add(s.timeS);
          pressures.add(p.pressureBar);
        }
      }
    }
    if (times.length < 2 || dive.samples.isEmpty) return const [];

    /// Pressure at [t], linear between readings, clamped at the ends.
    double pressureAt(int t) {
      if (t <= times.first) return pressures.first;
      if (t >= times.last) return pressures.last;
      var i = 1;
      while (times[i] < t) {
        i++;
      }
      final span = times[i] - times[i - 1];
      final f = span > 0 ? (t - times[i - 1]) / span : 1.0;
      return pressures[i - 1] + (pressures[i] - pressures[i - 1]) * f;
    }

    /// Depth at [t], linear between samples, clamped at the ends.
    double depthAt(int t) {
      final samples = dive.samples;
      if (t <= samples.first.timeS) return samples.first.depthM;
      if (t >= samples.last.timeS) return samples.last.depthM;
      var i = 1;
      while (samples[i].timeS < t) {
        i++;
      }
      final a = samples[i - 1];
      final b = samples[i];
      final span = b.timeS - a.timeS;
      final f = span > 0 ? (t - a.timeS) / span : 1.0;
      return a.depthM + (b.depthM - a.depthM) * f;
    }

    /// Time-weighted mean depth over the full interval [from, to],
    /// linearly interpolated at both boundaries (trapezoidal integration).
    double depthIn(int from, int to) {
      if (to <= from) return depthAt(from);
      var prevT = from;
      var prevD = depthAt(from);
      var area = 0.0;
      for (final s in dive.samples) {
        if (s.timeS <= from) continue;
        if (s.timeS >= to) break;
        area += (prevD + s.depthM) / 2 * (s.timeS - prevT);
        prevT = s.timeS;
        prevD = s.depthM;
      }
      final endD = depthAt(to);
      area += (prevD + endD) / 2 * (to - prevT);
      return area / (to - from);
    }

    const minTailSegmentS = 15;
    final out = <SacSegment>[];
    final start = times.first;
    final end = times.last;
    for (var from = start; from < end; from += 60) {
      var to = from + 60 < end ? from + 60 : end;
      // Merge a tiny trailing tail (< 15 s) into this segment so transmitter
      // 1-bar quantisation does not create extreme spikes on the Y axis.
      if (to < end && end - to < minTailSegmentS) {
        to = end;
      }
      final drop = pressureAt(from) - pressureAt(to);
      final minutes = (to - from) / 60;
      final ambient = ambientPressureBar(depthIn(from, to), dive.waterType);
      out.add(
        SacSegment(
          from,
          to,
          drop <= 0 || ambient <= 0 ? 0 : drop * volume / (minutes * ambient),
        ),
      );
      if (to == end) break;
    }
    return out;
  }
}

/// Ambient pressure at [depthM]: 1,0 bar at the surface plus 10,05 kPa/m in
/// salt water (also when unknown) or 9,81 kPa/m in fresh water.
double ambientPressureBar(double depthM, WaterType? water) =>
    1.0 + depthM * (water == WaterType.fresh ? 0.0981 : 0.1005);
