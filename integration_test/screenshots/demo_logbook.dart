// Invented dives for the App Store screenshots (T45). No real people, no real
// logbook. Used by app_store.dart and checked by test/tool/screenshots_test.dart.
import 'dart:math' as math;

import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/domain/settings/app_settings.dart';
import 'package:drift/drift.dart' show Value;

/// What [seedDemoLogbook] wrote.
class DemoLogbook {
  const DemoLogbook({required this.newestDiveId, this.rejected = const []});

  final String newestDiveId;

  /// Dives the plausibility check refused; empty when all is well.
  final List<Object> rejected;
}

class _Demo {
  const _Demo(
    this.site,
    this.start,
    this.depth,
    this.minutes,
    this.temperature, {
    this.water = WaterType.salt,
    this.endBar = 60,
    this.visibility = WaterVisibility.good,
    this.current = WaterCurrent.light,
    this.kinds = const {DiveKind.reef},
    this.weight = 6,
    this.rating = 4,
  });

  final String site;
  final DateTime start;
  final double depth;
  final int minutes;
  final double temperature;
  final WaterType water;
  final double endBar;
  final WaterVisibility visibility;
  final WaterCurrent current;
  final Set<DiveKind> kinds;
  final double weight;
  final int rating;
}

DateTime _at(int y, int m, int d, int h, int min) =>
    DateTime.utc(y, m, d, h, min);

const _good = WaterVisibility.good;
const _excellent = WaterVisibility.excellent;
const _moderate = WaterVisibility.moderate;

final _dives = [
  _Demo(
    'Walensee',
    _at(2025, 6, 14, 10, 5),
    24.6,
    42,
    9,
    water: WaterType.fresh,
    visibility: _moderate,
    current: WaterCurrent.none,
    kinds: {DiveKind.lake, DiveKind.wall},
    weight: 10,
    rating: 4,
  ),
  _Demo(
    'Walensee',
    _at(2025, 6, 15, 9, 40),
    18.2,
    46,
    10,
    water: WaterType.fresh,
    visibility: _moderate,
    current: WaterCurrent.none,
    kinds: {DiveKind.lake},
    weight: 10,
    rating: 3,
  ),
  _Demo(
    'Attersee',
    _at(2025, 8, 2, 18, 30),
    15.4,
    38,
    12,
    water: WaterType.fresh,
    visibility: WaterVisibility.poor,
    current: WaterCurrent.none,
    kinds: {DiveKind.lake, DiveKind.night},
    weight: 10,
    rating: 3,
  ),
  _Demo(
    'Elphinstone',
    _at(2025, 10, 11, 8, 15),
    29.8,
    52,
    27,
    visibility: _excellent,
    current: WaterCurrent.moderate,
    kinds: {DiveKind.reef, DiveKind.wall},
    rating: 5,
  ),
  _Demo(
    'Daedalus',
    _at(2025, 10, 13, 7, 50),
    32.1,
    48,
    27,
    visibility: _excellent,
    current: WaterCurrent.strong,
    kinds: {DiveKind.reef, DiveKind.drift},
    endBar: 50,
    rating: 5,
  ),
  _Demo(
    'Brother Islands',
    _at(2025, 10, 15, 9, 10),
    27.4,
    55,
    28,
    visibility: _excellent,
    current: WaterCurrent.moderate,
    kinds: {DiveKind.wall, DiveKind.drift},
    rating: 5,
  ),
  _Demo(
    'SS Thistlegorm',
    _at(2025, 10, 17, 8, 0),
    30.5,
    47,
    26,
    visibility: _good,
    current: WaterCurrent.moderate,
    kinds: {DiveKind.wreck},
    endBar: 55,
    rating: 5,
  ),
  _Demo(
    'Ras Mohammed',
    _at(2025, 10, 18, 10, 20),
    22.3,
    58,
    27,
    visibility: _excellent,
    current: WaterCurrent.light,
    rating: 4,
  ),
  _Demo(
    'Walensee',
    _at(2026, 5, 24, 10, 0),
    21.0,
    44,
    8,
    water: WaterType.fresh,
    visibility: _moderate,
    current: WaterCurrent.none,
    kinds: {DiveKind.lake},
    weight: 10,
    rating: 4,
  ),
  _Demo(
    'Elphinstone',
    _at(2026, 9, 5, 8, 30),
    26.7,
    54,
    28,
    visibility: _excellent,
    current: WaterCurrent.light,
    kinds: {DiveKind.reef},
    rating: 5,
  ),
  _Demo(
    'SS Thistlegorm',
    _at(2026, 9, 7, 7, 45),
    29.9,
    49,
    27,
    visibility: _good,
    current: WaterCurrent.moderate,
    kinds: {DiveKind.wreck},
    endBar: 55,
    rating: 5,
  ),
  _Demo(
    'Abu Nuhas',
    _at(2026, 9, 8, 14, 10),
    24.2,
    51,
    28,
    visibility: _good,
    current: WaterCurrent.light,
    kinds: {DiveKind.wreck},
    rating: 4,
  ),
  _Demo(
    'Ras Mohammed',
    _at(2026, 9, 9, 9, 0),
    18.4,
    61,
    28,
    visibility: _excellent,
    current: WaterCurrent.light,
    kinds: {DiveKind.reef},
    endBar: 70,
    rating: 5,
  ),
  _Demo(
    'Elphinstone',
    _at(2026, 9, 11, 8, 20),
    31.6,
    50,
    27,
    visibility: _excellent,
    current: WaterCurrent.moderate,
    kinds: {DiveKind.reef, DiveKind.wall},
    rating: 5,
  ),
];

/// Invented catalogue entries for the demo sites (T51.1): the screenshot
/// target skips the app start, which loads the real catalogue, so the demo
/// brings its own. Places and countries are real, ids are made up.
const _sites = {
  'Walensee': ('CH', 'St. Gallen', 47.12, 9.21),
  'Attersee': ('AT', 'Oberösterreich', 47.87, 13.54),
  'Elphinstone': ('EG', 'Rotes Meer', 25.31, 34.86),
  'Daedalus': ('EG', 'Rotes Meer', 24.92, 35.87),
  'Brother Islands': ('EG', 'Rotes Meer', 26.31, 34.85),
  'SS Thistlegorm': ('EG', 'Rotes Meer', 27.81, 33.92),
  'Ras Mohammed': ('EG', 'Rotes Meer', 27.73, 34.25),
  'Abu Nuhas': ('EG', 'Rotes Meer', 27.58, 33.93),
};

String _siteId(String name) =>
    'demo-${name.toLowerCase().replaceAll(' ', '-')}';

Future<void> _seedSites(AppDatabase db) => db.batch((b) {
  b.insertAll(db.catalogueSites, [
    for (final MapEntry(key: name, value: (country, region, lat, lon))
        in _sites.entries)
      CatalogueSitesCompanion.insert(
        id: _siteId(name),
        name: name,
        region: Value(region),
        countryCode: Value(country),
        lat: lat,
        lon: lon,
      ),
  ]);
});

/// A square-ish dive profile: down in 3 min, slowly up, a safety stop at
/// 5 m for 3 min, every 20 s, with water temperature and tank pressure.
List<DiveSample> _profile(_Demo d) {
  final total = d.minutes * 60;
  const startBar = 200.0;
  final samples = <DiveSample>[];
  for (var t = 0; t <= total; t += 20) {
    final f = t / total;
    final double depth;
    if (t < 180) {
      depth = d.depth * t / 180;
    } else if (f < 0.85) {
      // Gentle multilevel profile with a little wave.
      final up = (f - 180 / total) / (0.85 - 180 / total);
      depth = d.depth - (d.depth - 8) * up * 0.85 + math.sin(t / 90) * 0.8;
    } else if (t < total - 60) {
      depth = 5;
    } else {
      depth = 5 * (total - t) / 60;
    }
    final clamped = depth.clamp(0.0, d.depth);
    samples.add(
      DiveSample(
        timeS: t,
        depthM: double.parse(clamped.toStringAsFixed(1)),
        temperatureC: d.temperature + (1 - clamped / d.depth) * 1.5,
        pressures: [
          TankPressure(
            tankIndex: 0,
            pressureBar: double.parse(
              (startBar - (startBar - d.endBar) * f).toStringAsFixed(0),
            ),
          ),
        ],
      ),
    );
  }
  return samples;
}

/// The demo equipment as the diver would name it in each store language
/// (T75). Site names come from the catalogue and stay the same.
const _equipment = {
  AppLanguage.de: [
    (EquipmentKind.suit, 'Halbtrocken 7 mm', true),
    (EquipmentKind.bcd, 'Jacket M', true),
    (EquipmentKind.regulator, 'Atemregler Kaltwasser', true),
    (EquipmentKind.computer, 'Tauchcomputer', true),
    (EquipmentKind.light, 'Lampe 1000 lm', false),
  ],
  AppLanguage.en: [
    (EquipmentKind.suit, 'Semidry 7 mm', true),
    (EquipmentKind.bcd, 'BCD M', true),
    (EquipmentKind.regulator, 'Cold-water regulator', true),
    (EquipmentKind.computer, 'Dive computer', true),
    (EquipmentKind.light, 'Light 1000 lm', false),
  ],
  AppLanguage.es: [
    (EquipmentKind.suit, 'Semiseco 7 mm', true),
    (EquipmentKind.bcd, 'Chaleco M', true),
    (EquipmentKind.regulator, 'Regulador agua fría', true),
    (EquipmentKind.computer, 'Ordenador de buceo', true),
    (EquipmentKind.light, 'Linterna 1000 lm', false),
  ],
};

/// Writes diver „Lena“ with dives, conditions and equipment into [db], and
/// sets the app to [language] (German, English or Spanish, T75).
Future<DemoLogbook> seedDemoLogbook(
  AppDatabase db, {
  AppLanguage language = AppLanguage.de,
}) async {
  final diver = await DriftDiverRepository(db)
      .create(const Diver(name: 'Lena', firstDiveNumber: 1));
  final diverId = diver.id!;
  final settings = DriftAppSettings(db);
  await settings.setActiveDiverId(diverId);
  await settings.setAppLanguage(language);
  await _seedSites(db);

  final equipment = DriftEquipmentRepository(db);
  for (final (kind, name, isDefault)
      in _equipment[language] ?? _equipment[AppLanguage.de]!) {
    await equipment.save(
      Equipment(diverId: diverId, kind: kind, name: name, isDefault: isDefault),
    );
  }

  final imported = [
    for (final (i, d) in _dives.indexed)
      ImportedDive(
        source: DiveSource.diveComputer,
        sourceId: 'demo-${i + 1}',
        start: d.start,
        durationS: d.minutes * 60,
        maxDepthM: d.depth,
        minTemperatureC: d.temperature,
        maxTemperatureC: d.temperature + 1.5,
        samples: _profile(d),
        tanks: [
          DiveTank(
            index: 0,
            volumeL: 12,
            startPressureBar: 200,
            endPressureBar: d.endBar,
            gas: d.water == WaterType.salt ? const GasMix(o2: 0.32) : null,
          ),
        ],
      ),
  ];
  final results = await ImportService(DriftDiveRepository(db))
      .importDives(diverId, imported);

  final repo = DriftDiveRepository(db);
  final rejected = <Object>[];
  String? newestId;
  DateTime? newestStart;
  for (final (i, r) in results.indexed) {
    if (r is! Saved) {
      rejected.add(r);
      continue;
    }
    final d = _dives[i];
    final (_, _, lat, lon) = _sites[d.site]!;
    final saved = (await repo.findById(r.saved.id!))!;
    await repo.save(
      saved.copyWith(
        siteName: d.site,
        siteCatalogueId: _siteId(d.site),
        siteLat: lat,
        siteLon: lon,
        waterType: d.water,
        visibility: d.visibility,
        current: d.current,
        kinds: d.kinds,
        weightKg: d.weight,
        rating: d.rating,
      ),
    );
    if (newestStart == null || d.start.isAfter(newestStart)) {
      newestStart = d.start;
      newestId = saved.id;
    }
  }
  return DemoLogbook(newestDiveId: newestId ?? '', rejected: rejected);
}
