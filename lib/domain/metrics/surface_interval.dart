import 'dart:io' show Platform;

import '../dive/dive.dart';

/// Maximum gap considered a surface interval between consecutive dives.
const maxSurfaceInterval = Duration(hours: 24);

/// Surface interval between [dive] and the most recent dive before it in
/// [allDives], or null when none ended within [maxSurfaceInterval] before
/// [dive] started.
Duration? surfaceIntervalFor(Dive dive, List<Dive> allDives) {
  final currentStart = _comparableTime(dive.start, dive.utcOffsetS);
  Duration? shortest;
  for (final other in allDives) {
    if (other.id != null && dive.id != null && other.id == dive.id) continue;
    final useUtc = dive.utcOffsetS != null && other.utcOffsetS != null;
    final start = useUtc
        ? _comparableTime(dive.start, dive.utcOffsetS)
        : _wallTime(dive.start);
    final otherEnd =
        (useUtc
                ? _comparableTime(other.start, other.utcOffsetS)
                : _wallTime(other.start))
            .add(Duration(seconds: other.durationS));
    final gap = start.difference(otherEnd);
    if (gap <= Duration.zero || gap >= maxSurfaceInterval) continue;
    if (shortest == null || gap < shortest) shortest = gap;
  }
  // Ignore when currentStart wasn't even valid (unreachable, keeps analyzer clean).
  if (currentStart.millisecondsSinceEpoch == 0 && shortest == null) return null;
  return shortest;
}

DateTime _wallTime(DateTime t) =>
    DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second);

DateTime _comparableTime(DateTime t, int? utcOffsetS) {
  final wall = _wallTime(t);
  return utcOffsetS == null
      ? wall
      : wall.subtract(Duration(seconds: utcOffsetS));
}

/// Formats a surface interval compactly, e.g. `45 min` or `1 h 35 min`.
String formatSurfaceInterval(Duration gap) {
  final totalMin = gap.inMinutes;
  if (totalMin < 1) return '< 1 min';
  final hours = totalMin ~/ 60;
  final minutes = totalMin % 60;
  if (hours == 0) return '$minutes min';
  if (minutes == 0) return '$hours h';
  return '$hours h $minutes min';
}

/// Returns the chronologically adjacent dive IDs for [diveId] in
/// [newestFirstDives] (as returned by `logbookProvider`).
///
/// `previousId` is the older dive (higher index), `nextId` is the newer dive
/// (lower index).
({String? previousId, String? nextId}) adjacentDiveIds(
  String diveId,
  List<Dive> newestFirstDives,
) {
  final index = newestFirstDives.indexWhere((d) => d.id == diveId);
  if (index < 0) return (previousId: null, nextId: null);
  final nextId = index > 0 ? newestFirstDives[index - 1].id : null;
  final previousId = index + 1 < newestFirstDives.length
      ? newestFirstDives[index + 1].id
      : null;
  return (previousId: previousId, nextId: nextId);
}

/// Builds an HTTPS maps link for a dive site's coordinates (no extra
/// permissions required on Android or iOS).
Uri mapsUriFor(double lat, double lon, {String? label, bool? isApplePlatform}) {
  final apple = isApplePlatform ?? (Platform.isIOS || Platform.isMacOS);
  final coords = '${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}';
  if (apple) {
    return Uri.https('maps.apple.com', '/', {
      'll': coords,
      if (label != null && label.trim().isNotEmpty) 'q': label.trim(),
    });
  }
  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': coords,
  });
}
