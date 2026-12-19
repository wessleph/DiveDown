import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/metrics/surface_interval.dart';
import 'package:flutter_test/flutter_test.dart';

Dive _dive(
  String id,
  DateTime start, {
  int durationS = 2400,
  int? utcOffsetS,
}) => Dive(
  id: id,
  diverId: 'd1',
  number: 1,
  source: DiveSource.manual,
  start: start,
  utcOffsetS: utcOffsetS,
  durationS: durationS,
  maxDepthM: 18,
);

void main() {
  group('surfaceIntervalFor', () {
    test('returns gap between consecutive dives on the same day', () {
      final first = _dive(
        '1',
        DateTime.utc(2026, 7, 10, 9, 0),
        durationS: 2700,
      );
      final second = _dive('2', DateTime.utc(2026, 7, 10, 11, 20));
      expect(
        surfaceIntervalFor(second, [second, first]),
        const Duration(hours: 1, minutes: 35),
      );
      expect(surfaceIntervalFor(first, [second, first]), isNull);
    });

    test('returns null when gap is 24 hours or longer', () {
      final first = _dive('1', DateTime.utc(2026, 7, 9, 9, 0), durationS: 2400);
      final second = _dive('2', DateTime.utc(2026, 7, 10, 10, 0));
      expect(surfaceIntervalFor(second, [second, first]), isNull);
    });

    test('respects UTC offsets when both dives have one', () {
      final first = _dive(
        '1',
        DateTime.utc(2026, 7, 10, 9, 0),
        durationS: 3600,
        utcOffsetS: 7200,
      );
      final second = _dive(
        '2',
        DateTime.utc(2026, 7, 10, 12, 0),
        utcOffsetS: 3600,
      );
      // 10:00 UTC+2 -> 08:00 UTC; 12:00 UTC+1 -> 11:00 UTC => 3 h gap.
      expect(
        surfaceIntervalFor(second, [second, first]),
        const Duration(hours: 3),
      );
    });
  });

  test('formatSurfaceInterval formats minutes and hours cleanly', () {
    expect(formatSurfaceInterval(const Duration(seconds: 30)), '< 1 min');
    expect(formatSurfaceInterval(const Duration(minutes: 45)), '45 min');
    expect(formatSurfaceInterval(const Duration(hours: 2)), '2 h');
    expect(
      formatSurfaceInterval(const Duration(hours: 1, minutes: 35)),
      '1 h 35 min',
    );
  });

  test('adjacentDiveIds returns older (previous) and newer (next) ids', () {
    final newest = _dive('3', DateTime.utc(2026, 7, 12, 10, 0));
    final middle = _dive('2', DateTime.utc(2026, 7, 11, 10, 0));
    final oldest = _dive('1', DateTime.utc(2026, 7, 10, 10, 0));
    final list = [newest, middle, oldest];

    expect(adjacentDiveIds('3', list), (previousId: '2', nextId: null));
    expect(adjacentDiveIds('2', list), (previousId: '1', nextId: '3'));
    expect(adjacentDiveIds('1', list), (previousId: null, nextId: '2'));
    expect(adjacentDiveIds('missing', list), (previousId: null, nextId: null));
  });

  test('mapsUriFor builds HTTPS URLs for Apple Maps and Google Maps', () {
    final apple = mapsUriFor(
      27.257895,
      33.811607,
      label: 'Elphinstone',
      isApplePlatform: true,
    );
    expect(apple.scheme, 'https');
    expect(apple.host, 'maps.apple.com');
    expect(apple.queryParameters['ll'], '27.257895,33.811607');
    expect(apple.queryParameters['q'], 'Elphinstone');

    final android = mapsUriFor(
      27.257895,
      33.811607,
      label: 'Elphinstone',
      isApplePlatform: false,
    );
    expect(android.scheme, 'https');
    expect(android.host, 'www.google.com');
    expect(android.queryParameters['query'], '27.257895,33.811607');
  });
}
