import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/dive_filter.dart';
import 'package:flutter_test/flutter_test.dart';

Dive _dive(
  String id, {
  required int number,
  required DateTime start,
  String? siteName,
  String? notes,
  int? rating,
  Set<DiveKind> kinds = const {},
}) => Dive(
  id: id,
  diverId: 'd1',
  number: number,
  source: DiveSource.manual,
  start: start,
  durationS: 2400,
  maxDepthM: 18,
  siteName: siteName,
  notes: notes,
  rating: rating,
  kinds: kinds,
);

void main() {
  final dives = [
    _dive(
      '1',
      number: 12,
      start: DateTime.utc(2026, 7, 10, 10, 0),
      siteName: 'Elphinstone Reef',
      notes: 'Saw two mantas!',
      rating: 5,
      kinds: {DiveKind.reef, DiveKind.drift},
    ),
    _dive(
      '2',
      number: 11,
      start: DateTime.utc(2026, 5, 2, 21, 0),
      siteName: 'Walensee',
      notes: 'Cold night dive',
      rating: 3,
      kinds: {DiveKind.lake, DiveKind.night},
    ),
    _dive(
      '3',
      number: 10,
      start: DateTime.utc(2025, 11, 20, 9, 0),
      siteName: 'SS Thistlegorm',
      rating: 4,
      kinds: {DiveKind.wreck},
    ),
  ];

  final partnerNames = {
    '1': ['Anna', 'Marco'],
    '2': ['Lukas'],
  };

  test('matches query across site, notes, dive number and partner names', () {
    expect(
      filterDives(dives, const DiveFilter(query: 'manta')).map((d) => d.id),
      ['1'],
    );
    expect(
      filterDives(dives, const DiveFilter(query: 'thistle')).map((d) => d.id),
      ['3'],
    );
    expect(
      filterDives(dives, const DiveFilter(query: '#11')).map((d) => d.id),
      ['2'],
    );
    expect(
      filterDives(
        dives,
        const DiveFilter(query: 'lukas'),
        partnerNamesByDive: partnerNames,
      ).map((d) => d.id),
      ['2'],
    );
  });

  test('filters by year, kind, and minimum rating', () {
    expect(filterDives(dives, const DiveFilter(year: 2025)).map((d) => d.id), [
      '3',
    ]);
    expect(
      filterDives(
        dives,
        const DiveFilter(kind: DiveKind.night),
      ).map((d) => d.id),
      ['2'],
    );
    expect(
      filterDives(dives, const DiveFilter(minRating: 4)).map((d) => d.id),
      ['1', '3'],
    );
  });

  test('computes distinct years descending and kinds in enum order', () {
    expect(availableDiveYears(dives), [2026, 2025]);
    expect(availableDiveKinds(dives), [
      DiveKind.reef,
      DiveKind.wreck,
      DiveKind.night,
      DiveKind.lake,
      DiveKind.drift,
    ]);
  });
}
