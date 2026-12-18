import 'dart:math' as math;

import 'package:clock/clock.dart';

import '../units/unit_formatter.dart';
import '../partner/partner.dart';
import 'dive.dart';

/// Fields of the manual entry form (ui-spec §5.4), in screen order.
enum ManualDiveField {
  start,
  duration,
  maxDepth,
  avgDepth,
  temperature,
  tankVolume,
  workingPressure,
  startPressure,
  endPressure,
  o2,
  weight,
}

/// Validation errors, with the limits of the plausibility check (security G1).
enum ManualDiveError {
  required,
  notANumber,
  dateInFuture,
  durationOutOfRange,
  depthOutOfRange,
  avgDepthAboveMax,
  temperatureOutOfRange,
  volumeOutOfRange,
  volumeNotPositive,
  workingPressureOutOfRange,
  pressureOutOfRange,
  endPressureNotBelowStart,
  o2OutOfRange,
  weightOutOfRange,
}

/// What the user typed in the manual entry form. Numbers are kept as text
/// (German decimal comma) until [validate] and [toDive].
class ManualDiveDraft {
  const ManualDiveDraft({
    this.units = UnitSystem.metric,
    this.siteName = '',
    this.siteCatalogueId,
    this.siteLat,
    this.siteLon,
    required this.start,
    this.duration = '',
    this.maxDepth = '',
    this.avgDepth = '',
    this.temperature = '',
    this.tankVolume = '',
    this.workingPressure = '',
    this.tankInLitres = true,
    this.startPressure = '',
    this.endPressure = '',
    this.o2 = '',
    this.weight = '',
    this.equipmentIds,
    this.partners,
    this.visibility,
    this.current,
    this.kinds = const {},
    this.waterType,
    this.notes = '',
    this.rating,
  });

  /// Prefills the form for editing [dive], numbers with the
  /// [decimalSeparator] of the app language (ADR 0009).
  factory ManualDiveDraft.fromDive(
    Dive dive, {
    String decimalSeparator = ',',
    UnitSystem units = UnitSystem.metric,
  }) {
    final tank = _firstTank(dive);
    final format = _formatter(units, decimalSeparator);
    final litres = tank?.volumeL;
    final workingBar = tank?.workingPressureBar;
    final metric = units == UnitSystem.metric;
    final tankInLitres = metric || (litres != null && workingBar == null);
    String num(double? v, int decimals, [Quantity? quantity]) => v == null
        ? ''
        : format.trim(
            quantity == null ? v : format.fromSi(quantity, v),
            decimals,
          );
    return ManualDiveDraft(
      units: units,
      siteName: dive.siteName ?? '',
      siteCatalogueId: dive.siteCatalogueId,
      siteLat: dive.siteLat,
      siteLon: dive.siteLon,
      start: dive.start,
      // At least 1: shorter imports stay editable; unchanged, the exact
      // seconds are kept (T48.4).
      duration: math.max(1, (dive.durationS / 60).round()).toString(),
      maxDepth: num(dive.maxDepthM, 1, Quantity.depth),
      avgDepth: num(dive.avgDepthM, 1, Quantity.depth),
      temperature: num(dive.minTemperatureC, 1, Quantity.temperature),
      tankInLitres: tankInLitres,
      tankVolume: num(
        tankInLitres || litres == null
            ? litres
            : UnitFormatter.cubicFeetFromLitres(litres, workingBar!),
        1,
      ),
      // Only suggested while there is no size; known litres without it
      // stay litres, nothing is guessed (ADR 0010).
      workingPressure: metric
          ? ''
          : litres == null && workingBar == null
          ? suggestedWorkingPressure
          : num(workingBar, 0, Quantity.pressure),
      startPressure: num(tank?.startPressureBar, 0, Quantity.pressure),
      endPressure: num(tank?.endPressureBar, 0, Quantity.pressure),
      o2: tank?.gas == null ? '' : (tank!.gas!.o2 * 100).round().toString(),
      weight: num(dive.weightKg, 1, Quantity.weight),
      equipmentIds: dive.equipmentIds?.toSet(),
      partners: dive.partners,
      visibility: dive.visibility,
      current: dive.current,
      kinds: dive.kinds,
      waterType: dive.waterType,
      notes: dive.notes ?? '',
      rating: dive.rating,
    );
  }

  /// The units the numbers below are typed in (ADR 0010). Fixed when the
  /// form opens, so a change of the setting never reinterprets them (T76.9).
  final UnitSystem units;

  final String siteName;

  /// Set when a suggestion with a catalogue link or position was chosen
  /// (ADR 0006); the form clears them when the name is typed over.
  final String? siteCatalogueId;
  final double? siteLat;
  final double? siteLon;

  /// Wall-clock start, as on the dive computer.
  final DateTime start;

  /// Minutes.
  final String duration;
  final String maxDepth;
  final String avgDepth;
  final String temperature;
  final String tankVolume;

  /// In psi, only with imperial units (T77). Counts only with a size.
  final String workingPressure;

  /// Most aluminium tanks have 3000 psi.
  static const suggestedWorkingPressure = '3000';

  /// Whether [tankVolume] is in litres: metric, or an imperial form for a
  /// tank whose working pressure is unknown. Fixed while the form is open.
  final bool tankInLitres;
  final String startPressure;
  final String endPressure;

  /// Percent, e.g. `32`.
  final String o2;

  /// Lead in kg or lb, e.g. `6,5` (ADR 0007).
  final String weight;

  /// Selected equipment; null until the form has loaded it (then the
  /// repository applies the standard set to a new dive, ADR 0007).
  final Set<String>? equipmentIds;

  /// Who was there (ADR 0011); new people have no id yet.
  final List<Partner>? partners;

  /// Conditions (T40), all optional.
  final WaterVisibility? visibility;
  final WaterCurrent? current;
  final Set<DiveKind> kinds;
  final WaterType? waterType;
  final String notes;
  final int? rating;

  /// Errors per field; empty when the draft can be saved.
  /// Ordered like [ManualDiveField], so the first entry gets the focus.
  /// The limits are checked in SI. For a field left as the form showed it
  /// for [original], its exact value counts: 400 bar shows as 5802 psi,
  /// which typed in would be too much (T76.8).
  Map<ManualDiveField, ManualDiveError> validate({Dive? original}) {
    final errors = <ManualDiveField, ManualDiveError>{};
    final before = original == null
        ? null
        : ManualDiveDraft.fromDive(original, units: units);
    final oldTank = original == null ? null : _firstTank(original);

    final inFuture = switch (original?.utcOffsetS) {
      final offset? => _wallClock(
        start,
      ).subtract(Duration(seconds: offset)).isAfter(clock.now().toUtc()),
      null => _wallClock(start).isAfter(_wallClock(clock.now())),
    };
    if (inFuture) {
      errors[ManualDiveField.start] = ManualDiveError.dateInFuture;
    }

    /// Parses [text] as [quantity] (null: the same in both systems) and
    /// checks it with [inRange]; returns the SI value when it is valid,
    /// records the error otherwise. [shown] and [stored] are the text and
    /// the value before editing.
    double? check(
      ManualDiveField field,
      String text,
      bool Function(double) inRange,
      ManualDiveError outOfRange, {
      Quantity? quantity,
      String? shown,
      double? stored,
      bool required = false,
    }) {
      if (text.trim().isEmpty) {
        if (required) errors[field] = ManualDiveError.required;
        return null;
      }
      final v = _value(text, quantity, shown: shown, stored: stored);
      if (v == null) {
        errors[field] = ManualDiveError.notANumber;
        return null;
      }
      if (!inRange(v)) {
        errors[field] = outOfRange;
        return null;
      }
      return v;
    }

    check(
      ManualDiveField.duration,
      duration,
      (v) => v >= 1 && v <= 1440,
      ManualDiveError.durationOutOfRange,
      required: true,
    );
    final max = check(
      ManualDiveField.maxDepth,
      maxDepth,
      _depthOk,
      ManualDiveError.depthOutOfRange,
      quantity: Quantity.depth,
      shown: before?.maxDepth,
      stored: original?.maxDepthM,
      required: true,
    );
    final avg = check(
      ManualDiveField.avgDepth,
      avgDepth,
      _depthOk,
      ManualDiveError.depthOutOfRange,
      quantity: Quantity.depth,
      shown: before?.avgDepth,
      stored: original?.avgDepthM,
    );
    // Two fields left alone are not compared: an import may hold such
    // values, and the form shows them rounded.
    if (avg != null &&
        max != null &&
        avg > max &&
        !(_same(avgDepth, before?.avgDepth) &&
            _same(maxDepth, before?.maxDepth))) {
      errors[ManualDiveField.avgDepth] = ManualDiveError.avgDepthAboveMax;
    }
    check(
      ManualDiveField.temperature,
      temperature,
      (v) => v >= -5 && v <= 45,
      ManualDiveError.temperatureOutOfRange,
      quantity: Quantity.temperature,
      shown: before?.temperature,
      stored: original?.minTemperatureC,
    );
    final workingBar = units == UnitSystem.metric || tankVolume.trim().isEmpty
        ? null
        : check(
            ManualDiveField.workingPressure,
            workingPressure,
            (v) => v >= _minWorkingBar && v <= 400,
            ManualDiveError.workingPressureOutOfRange,
            quantity: Quantity.pressure,
            shown: before?.workingPressure,
            stored: oldTank?.workingPressureBar,
            required: !tankInLitres,
          );
    // A tank left alone is always fine: an import may hold more than 30 l,
    // and the cubic feet shown are rounded (review T77 W1, W2).
    final sameTank =
        oldTank?.volumeL != null &&
        _same(tankVolume, before?.tankVolume) &&
        (tankInLitres || _same(workingPressure, before?.workingPressure));
    if (!sameTank) {
      check(
        ManualDiveField.tankVolume,
        tankVolume,
        // In cubic feet the litres count, once the working pressure is valid.
        (v) => tankInLitres
            ? v > 0 && v <= 30
            : workingBar == null ||
                  UnitFormatter.litresFromCubicFeet(v, workingBar) <= 30,
        ManualDiveError.volumeOutOfRange,
      );
      if (!tankInLitres && (_parse(tankVolume) ?? 1) <= 0) {
        errors[ManualDiveField.tankVolume] = ManualDiveError.volumeNotPositive;
      }
    }
    final startBar = check(
      ManualDiveField.startPressure,
      startPressure,
      _pressureOk,
      ManualDiveError.pressureOutOfRange,
      quantity: Quantity.pressure,
      shown: before?.startPressure,
      stored: oldTank?.startPressureBar,
    );
    final endBar = check(
      ManualDiveField.endPressure,
      endPressure,
      _pressureOk,
      ManualDiveError.pressureOutOfRange,
      quantity: Quantity.pressure,
      shown: before?.endPressure,
      stored: oldTank?.endPressureBar,
    );
    if (startBar != null &&
        endBar != null &&
        endBar >= startBar &&
        !(_same(endPressure, before?.endPressure) &&
            _same(startPressure, before?.startPressure))) {
      errors[ManualDiveField.endPressure] =
          ManualDiveError.endPressureNotBelowStart;
    }
    check(
      ManualDiveField.o2,
      o2,
      (v) => v >= 1 && v <= 100,
      ManualDiveError.o2OutOfRange,
    );
    check(
      ManualDiveField.weight,
      weight,
      (v) => v >= 0 && v <= 40,
      ManualDiveError.weightOutOfRange,
      quantity: Quantity.weight,
      shown: before?.weight,
      stored: original?.weightKg,
    );

    return {
      for (final f in ManualDiveField.values)
        if (errors.containsKey(f)) f: errors[f]!,
    };
  }

  /// Builds the dive to save. With [original] (editing), everything the form
  /// does not show is kept, and unchanged fields keep their exact value.
  Dive toDive({required String diverId, Dive? original}) {
    final before = original == null
        ? null
        : ManualDiveDraft.fromDive(original, units: units);
    final oldTank = original == null ? null : _firstTank(original);

    final site = siteName.trim().isEmpty ? null : siteName.trim();

    final (:litres, :workingBar) = _tankSize(before, oldTank);
    final startBar = _value(
      startPressure,
      Quantity.pressure,
      shown: before?.startPressure,
      stored: oldTank?.startPressureBar,
    );
    final endBar = _value(
      endPressure,
      Quantity.pressure,
      shown: before?.endPressure,
      stored: oldTank?.endPressureBar,
    );
    final GasMix? gas = o2 == before?.o2
        ? oldTank?.gas
        : _parse(o2) == null
        ? null
        : GasMix(
            o2: _parse(o2)! / 100,
            // O₂ and He together stay ≤ 100 % (T48.4).
            he: math.min(oldTank?.gas?.he ?? 0, 1 - _parse(o2)! / 100),
          );
    final hasTank =
        litres != null || startBar != null || endBar != null || gas != null;
    final minTemperature = _value(
      temperature,
      Quantity.temperature,
      shown: before?.temperature,
      stored: original?.minTemperatureC,
    );

    return Dive(
      id: original?.id,
      diverId: diverId,
      number: original?.number,
      siteName: site,
      siteCatalogueId: site == null ? null : siteCatalogueId,
      siteLat: site == null ? null : siteLat,
      siteLon: site == null ? null : siteLon,
      diveComputerId: original?.diveComputerId,
      source: original?.source ?? DiveSource.manual,
      sourceId: original?.sourceId,
      start: start,
      utcOffsetS: original?.utcOffsetS,
      durationS: duration == before?.duration
          ? original!.durationS
          : (_parse(duration)! * 60).round(),
      maxDepthM: _value(
        maxDepth,
        Quantity.depth,
        shown: before?.maxDepth,
        stored: original?.maxDepthM,
      )!,
      avgDepthM: _value(
        avgDepth,
        Quantity.depth,
        shown: before?.avgDepth,
        stored: original?.avgDepthM,
      ),
      minTemperatureC: minTemperature,
      // Never below the minimum (T48.4).
      // Raised only when the minimum was changed (T48.9).
      maxTemperatureC: switch ((minTemperature, original?.maxTemperatureC)) {
        (final min?, final max?)
            when min > max && !_same(temperature, before?.temperature) =>
          min,
        (_, final max) => max,
      },
      waterType: waterType,
      notes: notes.trim().isEmpty ? null : notes,
      rating: rating,
      weightKg: _value(
        weight,
        Quantity.weight,
        shown: before?.weight,
        stored: original?.weightKg,
      ),
      equipmentIds: equipmentIds?.toList(),
      partners: partners,
      visibility: visibility,
      current: current,
      kinds: kinds,
      samples: original?.samples ?? const [],
      events: original?.events ?? const [],
      tanks: [
        if (hasTank)
          DiveTank(
            index: 0,
            volumeL: litres,
            workingPressureBar: workingBar,
            startPressureBar: startBar,
            endPressureBar: endBar,
            gas: gas,
          ),
        ...?original?.tanks.where((t) => t.index != 0),
      ],
    );
  }

  /// Litres and working pressure to store. Both stay exactly as in [old]
  /// when neither text was changed.
  ({double? litres, double? workingBar}) _tankSize(
    ManualDiveDraft? before,
    DiveTank? old,
  ) {
    const none = (litres: null, workingBar: null);
    if (tankVolume.trim().isEmpty) return none;
    final sameSize = _same(tankVolume, before?.tankVolume);
    if (units == UnitSystem.metric) {
      return (
        litres: sameSize ? old?.volumeL : _parse(tankVolume),
        // It belonged to the tank of the old size (T77.7).
        workingBar: sameSize ? old?.workingPressureBar : null,
      );
    }
    final workingBar = _value(
      workingPressure,
      Quantity.pressure,
      shown: before?.workingPressure,
      stored: old?.workingPressureBar,
    );
    if (tankInLitres) {
      return (
        litres: sameSize ? old?.volumeL : _parse(tankVolume),
        workingBar: workingBar,
      );
    }
    if (sameSize && _same(workingPressure, before?.workingPressure)) {
      return (litres: old?.volumeL, workingBar: old?.workingPressureBar);
    }
    final cubicFeet = _parse(tankVolume);
    if (cubicFeet == null || workingBar == null) return none;
    return (
      litres: UnitFormatter.litresFromCubicFeet(cubicFeet, workingBar),
      workingBar: workingBar,
    );
  }

  static DiveTank? _firstTank(Dive dive) =>
      dive.tanks.where((t) => t.index == 0).firstOrNull;

  /// Just below 1 psi.
  static const _minWorkingBar = 0.0689;

  static bool _depthOk(double v) => v >= 0 && v <= 350;
  static bool _pressureOk(double v) => v >= 0 && v <= 400;

  static UnitFormatter _formatter(UnitSystem units, String separator) =>
      switch (units) {
        UnitSystem.metric => UnitFormatter.metric(decimalSeparator: separator),
        UnitSystem.imperial => UnitFormatter.imperial(
          decimalSeparator: separator,
        ),
      };

  /// The SI value of [text], typed in [units]. Exactly [stored] when the
  /// text is what the form showed for it, with a comma or a point.
  double? _value(
    String text,
    Quantity? quantity, {
    String? shown,
    double? stored,
  }) {
    // Without a stored value the form only suggested the text (T77).
    if (stored != null && _same(text, shown)) return stored;
    final typed = _parse(_ungrouped(text, quantity));
    return typed == null || quantity == null
        ? typed
        : _formatter(units, ',').toSi(quantity, typed);
  }

  /// Whether [text] is what the form showed, with a comma or a point.
  static bool _same(String text, String? shown) =>
      text.replaceAll(',', '.') == shown?.replaceAll(',', '.');

  /// `3,000` and `3.000` psi or ft are three thousand, as in the app's own
  /// error texts. Metric values never need a thousands separator.
  String _ungrouped(String text, Quantity? quantity) {
    final grouped =
        units == UnitSystem.imperial &&
        (quantity == Quantity.pressure || quantity == Quantity.depth) &&
        RegExp(r'^[1-9]\d{0,2}[.,]\d{3}$').hasMatch(text.trim());
    return grouped ? text.replaceAll(RegExp('[.,]'), '') : text;
  }

  /// Accepts `18,4` and `18.4`; null for empty, non-finite or invalid text.
  static double? _parse(String text) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    return value != null && value.isFinite ? value : null;
  }

  /// Compares wall-clock fields only, whatever the time zone flag says.
  static DateTime _wallClock(DateTime t) =>
      DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second);
}
