import 'package:divedown/app/theme.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/features/logbook/world_map_card.dart';
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'mappedDiveSites groups nearby dives and ignores invalid coordinates',
    () {
      Dive make(String id, double? lat, double? lon) => Dive(
        id: id,
        diverId: 'd1',
        number: 1,
        source: DiveSource.manual,
        start: DateTime.utc(2026, 7, 10, 9, 0),
        durationS: 2400,
        maxDepthM: 18,
        siteLat: lat,
        siteLon: lon,
      );

      final sites = mappedDiveSites([
        make('1', 27.251, 33.811),
        make('2', 27.252, 33.812), // same ~1 km bucket
        make('3', 47.12, 9.21), // Walensee
        make('4', null, null),
        make('5', 99.0, 10.0), // invalid latitude
        make('6', double.nan, 10.0),
      ]);

      expect(sites, hasLength(2));
      expect(sites.map((s) => s.count).toList()..sort(), [1, 2]);
    },
  );

  testWidgets('WorldMapCard renders offline map with accessibility label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildLightTheme(),
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: WorldMapCard(
            sites: [
              MappedDiveSite(lat: 27.25, lon: 33.81, count: 3),
              MappedDiveSite(lat: 47.12, lon: 9.21, count: 1),
            ],
          ),
        ),
      ),
    );
    expect(find.text('2 Orte auf der Karte'), findsOneWidget);
  });
}
