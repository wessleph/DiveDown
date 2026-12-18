import 'dart:typed_data';

import '../dive/dive.dart';
import '../sites/site_suggestions.dart';

/// One dive from an import source, before checks and saving (ADR 0003).
/// Values in SI units like [Dive].
class ImportedDive {
  const ImportedDive({
    required this.source,
    required this.sourceId,
    required this.start,
    this.startInstant,
    this.utcOffsetS,
    required this.durationS,
    required this.maxDepthM,
    this.avgDepthM,
    this.minTemperatureC,
    this.maxTemperatureC,
    this.samples = const [],
    this.tanks = const [],
    this.events = const [],
    this.fingerprint,
    double? siteLat,
    double? siteLon,
    this.site,
  }) : _deviceLat = siteLat,
       _deviceLon = siteLon;

  final DiveSource source;

  /// Unique per source: `<product>:<fingerprint>` for dive computers, the
  /// FIT file id or the HealthKit workout UUID.
  final String sourceId;

  /// Wall-clock start as shown on the device.
  final DateTime start;

  /// The same moment in UTC; null when the device does not know its time
  /// zone (T4.2).
  final DateTime? startInstant;
  final int? utcOffsetS;
  final int durationS;
  final double maxDepthM;
  final double? avgDepthM;
  final double? minTemperatureC;
  final double? maxTemperatureC;
  final List<DiveSample> samples;
  final List<DiveTank> tanks;
  final List<DiveEvent> events;

  /// Raw libdivecomputer fingerprint, dive computers only (T3).
  final Uint8List? fingerprint;

  /// Position the device recorded (FIT, Apple Health); kept apart, so
  /// removing a chosen site brings it back (T25.1).
  final double? _deviceLat;
  final double? _deviceLon;

  /// Set in the preview with „Tauchplatz für Ausgewählte setzen“ (T25);
  /// no import source delivers a site name.
  final ChosenSite? site;

  String? get siteName => site?.name;
  String? get siteCatalogueId => site?.catalogueId;

  /// The position of the chosen site, else the one from the device.
  double? get siteLat => site?.lat ?? _deviceLat;
  double? get siteLon => site?.lon ?? _deviceLon;

  /// This dive at [site]; null removes a site set before. A position from
  /// the device stays when [site] has none (T25.1).
  ImportedDive withSite(ChosenSite? site) => ImportedDive(
    source: source,
    sourceId: sourceId,
    start: start,
    startInstant: startInstant,
    utcOffsetS: utcOffsetS,
    durationS: durationS,
    maxDepthM: maxDepthM,
    avgDepthM: avgDepthM,
    minTemperatureC: minTemperatureC,
    maxTemperatureC: maxTemperatureC,
    samples: samples,
    tanks: tanks,
    events: events,
    fingerprint: fingerprint,
    siteLat: _deviceLat,
    siteLon: _deviceLon,
    site: site,
  );

  ImportedDive copyWith({
    int? durationS,
    double? maxDepthM,
    DateTime? start,
    List<DiveSample>? samples,
  }) => ImportedDive(
    source: source,
    sourceId: sourceId,
    start: start ?? this.start,
    startInstant: startInstant,
    utcOffsetS: utcOffsetS,
    durationS: durationS ?? this.durationS,
    maxDepthM: maxDepthM ?? this.maxDepthM,
    avgDepthM: avgDepthM,
    minTemperatureC: minTemperatureC,
    maxTemperatureC: maxTemperatureC,
    samples: samples ?? this.samples,
    tanks: tanks,
    events: events,
    fingerprint: fingerprint,
    siteLat: _deviceLat,
    siteLon: _deviceLon,
    site: site,
  );

  /// The plausibility check's result (T47.6): sets the given values exactly,
  /// also to null.
  ImportedDive checked({
    required List<DiveSample> samples,
    required double? avgDepthM,
    required double? minTemperatureC,
    required double? maxTemperatureC,
    required List<DiveTank> tanks,
    int? utcOffsetS,
    double? siteLat,
    double? siteLon,
    bool updateMeta = false,
  }) => ImportedDive(
    source: source,
    sourceId: sourceId,
    start: start,
    startInstant: startInstant,
    utcOffsetS: updateMeta ? utcOffsetS : this.utcOffsetS,
    durationS: durationS,
    maxDepthM: maxDepthM,
    avgDepthM: avgDepthM,
    minTemperatureC: minTemperatureC,
    maxTemperatureC: maxTemperatureC,
    samples: samples,
    tanks: tanks,
    events: events,
    fingerprint: fingerprint,
    siteLat: updateMeta ? siteLat : _deviceLat,
    siteLon: updateMeta ? siteLon : _deviceLon,
    site: site,
  );

  /// The dive to store for [diverId]; the number is assigned on save.
  Dive toDive({required String diverId, String? diveComputerId}) => Dive(
    diverId: diverId,
    diveComputerId: diveComputerId,
    source: source,
    sourceId: sourceId,
    start: start,
    utcOffsetS: utcOffsetS,
    durationS: durationS,
    maxDepthM: maxDepthM,
    avgDepthM: avgDepthM,
    minTemperatureC: minTemperatureC,
    maxTemperatureC: maxTemperatureC,
    siteName: siteName,
    siteCatalogueId: siteCatalogueId,
    siteLat: siteLat,
    siteLon: siteLon,
    samples: samples,
    tanks: tanks,
    events: events,
  );
}
