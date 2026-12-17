// Dive log domain model (ADR 0004). Pure Dart, no Flutter or Drift imports
// (design.md §2). All values in SI units: metres, bar, degrees Celsius,
// seconds, litres.

import '../partner/partner.dart';

/// Where a dive came from (design.md §5).
enum DiveSource { diveComputer, fit, appleHealth, manual }

enum WaterType { salt, fresh }

/// Visibility in four steps (ui-spec §5.4, T40): poor < 5 m, moderate
/// 5-10 m, good 10-20 m, excellent > 20 m.
enum WaterVisibility { poor, moderate, good, excellent }

/// Current in four steps (T40).
enum WaterCurrent { none, light, moderate, strong }

/// Kind of dive; a dive can be several at once, e.g. wreck and night (T40).
enum DiveKind { reef, wreck, wall, cave, night, lake, training, drift }

/// Breathing gas as fractions, e.g. EAN32 = `GasMix(o2: 0.32)`.
class GasMix {
  const GasMix({required this.o2, this.he = 0});

  final double o2;
  final double he;
}

class DiveTank {
  const DiveTank({
    required this.index,
    this.volumeL,
    this.workingPressureBar,
    this.startPressureBar,
    this.endPressureBar,
    this.gas,
  });

  final int index;

  /// Inner volume.
  final double? volumeL;

  /// Needed to show [volumeL] in cubic feet (ADR 0010); null when unknown.
  final double? workingPressureBar;
  final double? startPressureBar;
  final double? endPressureBar;
  final GasMix? gas;
}

/// Pressure of one tank at one sample time.
class TankPressure {
  const TankPressure({required this.tankIndex, required this.pressureBar});

  final int tankIndex;
  final double pressureBar;
}

class DiveSample {
  const DiveSample({
    required this.timeS,
    required this.depthM,
    this.temperatureC,
    this.pressures = const [],
    this.heartRate,
    this.ndlS,
    this.decoCeilingM,
    this.decoTimeS,
    this.gasIndex,
  });

  /// Seconds since the start of the dive.
  final int timeS;
  final double depthM;
  final double? temperatureC;
  final List<TankPressure> pressures;
  final int? heartRate;
  final int? ndlS;
  final double? decoCeilingM;
  final int? decoTimeS;
  final int? gasIndex;
}

class DiveEvent {
  const DiveEvent({required this.timeS, required this.type, this.value});

  final int timeS;

  /// libdivecomputer event name, e.g. `gaschange`, `ascent`.
  final String type;
  final String? value;
}

class Dive {
  const Dive({
    this.id,
    required this.diverId,
    this.number,
    this.siteName,
    this.siteCatalogueId,
    this.siteLat,
    this.siteLon,
    this.diveComputerId,
    required this.source,
    this.sourceId,
    required this.start,
    this.utcOffsetS,
    required this.durationS,
    required this.maxDepthM,
    this.avgDepthM,
    this.minTemperatureC,
    this.maxTemperatureC,
    this.waterType,
    this.notes,
    this.rating,
    this.weightKg,
    this.equipmentIds,
    this.partners,
    this.visibility,
    this.current,
    this.kinds = const {},
    this.samples = const [],
    this.tanks = const [],
    this.events = const [],
  });

  /// UUID v4, assigned by the repository on first save.
  final String? id;
  final String diverId;

  /// Per-diver dive number; assigned on save when null (ADR 0004 addendum).
  final int? number;
  final String? siteName;
  final String? siteCatalogueId;
  final double? siteLat;
  final double? siteLon;
  final String? diveComputerId;
  final DiveSource source;
  final String? sourceId;

  /// Wall-clock start time as shown on the dive computer, to the second.
  /// Repositories return it UTC-flagged so the phone's time zone never
  /// shifts it; read the fields, not the instant.
  final DateTime start;

  /// Seconds east of UTC, null if the source does not know it.
  final int? utcOffsetS;
  final int durationS;
  final double maxDepthM;
  final double? avgDepthM;
  final double? minTemperatureC;
  final double? maxTemperatureC;
  final WaterType? waterType;
  final String? notes;
  final int? rating;

  /// Lead in kg (ADR 0007).
  final double? weightKg;

  /// Ids of the equipment used. Null when saving means: a new dive gets the
  /// standard set, an existing one keeps its links (ADR 0007). Filled by
  /// `findById`; left null by the list queries.
  final List<String>? equipmentIds;

  /// Who was there (ADR 0011). Null when saving keeps the links; a partner
  /// without id is stored with the dive. Filled by `findById`, deleted ones
  /// included; left null by the list queries.
  final List<Partner>? partners;

  /// Conditions the diver noted (T40); kept when an import replaces the dive.
  final WaterVisibility? visibility;
  final WaterCurrent? current;
  final Set<DiveKind> kinds;
  final List<DiveSample> samples;
  final List<DiveTank> tanks;
  final List<DiveEvent> events;

  Dive copyWith({
    String? id,
    String? diverId,
    int? number,
    String? siteName,
    String? siteCatalogueId,
    double? siteLat,
    double? siteLon,
    String? diveComputerId,
    DiveSource? source,
    String? sourceId,
    DateTime? start,
    int? utcOffsetS,
    int? durationS,
    double? maxDepthM,
    double? avgDepthM,
    double? minTemperatureC,
    double? maxTemperatureC,
    WaterType? waterType,
    String? notes,
    int? rating,
    double? weightKg,
    List<String>? equipmentIds,
    List<Partner>? partners,
    WaterVisibility? visibility,
    WaterCurrent? current,
    Set<DiveKind>? kinds,
    List<DiveSample>? samples,
    List<DiveTank>? tanks,
    List<DiveEvent>? events,
  }) => Dive(
    id: id ?? this.id,
    diverId: diverId ?? this.diverId,
    number: number ?? this.number,
    siteName: siteName ?? this.siteName,
    siteCatalogueId: siteCatalogueId ?? this.siteCatalogueId,
    siteLat: siteLat ?? this.siteLat,
    siteLon: siteLon ?? this.siteLon,
    diveComputerId: diveComputerId ?? this.diveComputerId,
    source: source ?? this.source,
    sourceId: sourceId ?? this.sourceId,
    start: start ?? this.start,
    utcOffsetS: utcOffsetS ?? this.utcOffsetS,
    durationS: durationS ?? this.durationS,
    maxDepthM: maxDepthM ?? this.maxDepthM,
    avgDepthM: avgDepthM ?? this.avgDepthM,
    minTemperatureC: minTemperatureC ?? this.minTemperatureC,
    maxTemperatureC: maxTemperatureC ?? this.maxTemperatureC,
    waterType: waterType ?? this.waterType,
    notes: notes ?? this.notes,
    rating: rating ?? this.rating,
    weightKg: weightKg ?? this.weightKg,
    equipmentIds: equipmentIds ?? this.equipmentIds,
    partners: partners ?? this.partners,
    visibility: visibility ?? this.visibility,
    current: current ?? this.current,
    kinds: kinds ?? this.kinds,
    samples: samples ?? this.samples,
    tanks: tanks ?? this.tanks,
    events: events ?? this.events,
  );
}
