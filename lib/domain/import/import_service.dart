import '../diagnostics/diagnostic_log.dart';
import '../dive/dive.dart';
import '../dive/dive_repository.dart';
import 'imported_dive.dart';
import 'plausibility.dart';
import 'replaced_values.dart';

/// Time and depth tolerance for possible duplicates (ADR 0003).
const duplicateStartTolerance = Duration(minutes: 2);
const duplicateDepthToleranceM = 0.5;

enum ConfirmReason {
  /// Same source and id, but the content differs (T2.3).
  sameIdDifferentContent,

  /// Another id, but start and depth are close to a stored dive (T2.4).
  similar,

  /// Like [similar], but to an earlier dive of the same import (T73).
  similarInList,
}

sealed class ImportResult {
  const ImportResult(this.dive, {this.warnings = const PlausibilityWarnings()});

  final ImportedDive dive;

  /// What the plausibility check removed or sorted (T53.1).
  final PlausibilityWarnings warnings;
}

class Saved extends ImportResult {
  const Saved(super.dive, this.saved, {super.warnings});

  final Dive saved;
}

class SkippedDuplicate extends ImportResult {
  const SkippedDuplicate(super.dive, this.existingId, {super.warnings});

  final String existingId;
}

class NeedsConfirmation extends ImportResult {
  const NeedsConfirmation(
    super.dive,
    this.reason,
    this.possibleMatchId, {
    super.warnings,
  });

  final ConfirmReason reason;
  final String possibleMatchId;
}

class Rejected extends ImportResult {
  const Rejected(super.dive, this.reason);

  final RejectReason reason;
}

class Failed extends ImportResult {
  const Failed(super.dive, this.error, {super.warnings});

  final Object error;
}

/// Checks imported dives and saves them (ADR 0003, design.md §3).
class ImportService {
  ImportService(this._dives, {this._log = const DiscardingDiagnosticLog()});

  final DiveRepository _dives;

  /// Gets the counts of removed values, never the values (G1, T53.2).
  final DiagnosticLog _log;

  /// What [importDives] would do, without saving: for the preview.
  /// Dives that would be saved come back as [Saved] without an id.
  Future<List<ImportResult>> preview(
    String diverId,
    List<ImportedDive> dives,
  ) async {
    final results = <ImportResult>[];
    final inBatch = <String>{};
    final earlier = <ImportedDive>[];
    for (final dive in dives) {
      final check = checkPlausibility(dive);
      if (check is Implausible) {
        results.add(Rejected(dive, check.reason));
        continue;
      }
      final Plausible(dive: clean, :warnings) = check as Plausible;
      if (!inBatch.add('${clean.source.name}:${clean.sourceId}')) {
        // Twice in one download; the first one decides.
        results.add(SkippedDuplicate(dive, ''));
        continue;
      }
      final result =
          await _classify(diverId, dive, clean, warnings) ??
          (earlier.any((e) => _similar(e, clean))
              ? NeedsConfirmation(
                  dive,
                  ConfirmReason.similarInList,
                  '',
                  warnings: warnings,
                )
              : Saved(
                  dive,
                  clean.toDive(diverId: diverId),
                  warnings: warnings,
                ));
      results.add(result);
      earlier.add(clean);
    }
    return results;
  }

  /// Saves each dive in its own transaction. Duplicates are skipped;
  /// dives that need confirmation are saved only when their index is in
  /// [confirmed]. Dives like another one of [dives] are all saved: the caller
  /// has chosen them. Results keep the order of [dives].
  Future<List<ImportResult>> importDives(
    String diverId,
    List<ImportedDive> dives, {
    String? diveComputerId,
    Set<int> confirmed = const {},
  }) async {
    final results = <ImportResult>[];
    // Chosen together with the others, so they are no reason to ask (T73).
    final savedNow = <String>{};
    for (final (i, dive) in dives.indexed) {
      final check = checkPlausibility(dive);
      if (check is Implausible) {
        results.add(Rejected(dive, check.reason));
        continue;
      }
      final Plausible(dive: clean, :warnings) = check as Plausible;
      try {
        final found = await _classify(
          diverId,
          dive,
          clean,
          warnings,
          ignoreSimilar: savedNow,
        );
        final result = switch (found) {
          null => Saved(
            dive,
            await _save(clean, diverId, diveComputerId),
            warnings: warnings,
          ),
          NeedsConfirmation(:final reason, :final possibleMatchId)
              when confirmed.contains(i) =>
            Saved(
              dive,
              reason == ConfirmReason.sameIdDifferentContent
                  ? await _replace(possibleMatchId, clean, diveComputerId)
                  : await _save(clean, diverId, diveComputerId),
              warnings: warnings,
            ),
          _ => found,
        };
        results.add(result);
        if (result is Saved) savedNow.add(result.saved.id!);
        if (result is Saved && warnings.removedValues) {
          // Counts only; the values could tell where and how deep (G1).
          await _logRemoved(warnings);
        }
      } on Object catch (e) {
        // One broken dive must not stop the others (T2.8).
        results.add(Failed(dive, e, warnings: warnings));
      }
    }
    return results;
  }

  /// A failing log must not turn a saved dive into a failed one (T54.4).
  Future<void> _logRemoved(PlausibilityWarnings warnings) async {
    try {
      await _log.log(
        importLogCategory,
        LogLevel.info,
        'implausible values removed: '
        'samples ${warnings.samplesDropped}, '
        'pressures ${warnings.pressuresDropped}',
      );
    } on Object catch (_) {
      // The dive is saved; the line is only for finding faults.
    }
  }

  /// A duplicate or a reason to ask; null when the dive is new.
  Future<ImportResult?> _classify(
    String diverId,
    ImportedDive original,
    ImportedDive dive,
    PlausibilityWarnings warnings, {
    Set<String> ignoreSimilar = const {},
  }) async {
    final same = await _dives.findBySource(diverId, dive.source, dive.sourceId);
    if (same != null) {
      return _sameContent(same, dive)
          ? SkippedDuplicate(original, same.id!, warnings: warnings)
          : NeedsConfirmation(
              original,
              ConfirmReason.sameIdDifferentContent,
              same.id!,
              warnings: warnings,
            );
    }
    final near = await _dives.listStartingBetween(
      diverId,
      dive.start.subtract(duplicateStartTolerance),
      dive.start.add(duplicateStartTolerance),
    );
    for (final other in near) {
      if (ignoreSimilar.contains(other.id)) continue;
      if ((other.maxDepthM - dive.maxDepthM).abs() <=
          duplicateDepthToleranceM) {
        return NeedsConfirmation(
          original,
          ConfirmReason.similar,
          other.id!,
          warnings: warnings,
        );
      }
    }
    return null;
  }

  static bool _sameContent(Dive stored, ImportedDive dive) =>
      (stored.maxDepthM - dive.maxDepthM).abs() < 0.01 &&
      stored.durationS == dive.durationS &&
      _sameWallClock(stored.start, dive.start);

  /// Same rule as in [_classify].
  static bool _similar(ImportedDive a, ImportedDive b) =>
      _wallClock(a.start).difference(_wallClock(b.start)).abs() <=
          duplicateStartTolerance &&
      (a.maxDepthM - b.maxDepthM).abs() <= duplicateDepthToleranceM;

  static DateTime _wallClock(DateTime t) =>
      DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second);

  static bool _sameWallClock(DateTime a, DateTime b) =>
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute &&
      a.second == b.second;

  Future<Dive> _save(
    ImportedDive dive,
    String diverId,
    String? diveComputerId,
  ) async => (await _dives.save(
    dive.toDive(diverId: diverId, diveComputerId: diveComputerId),
  )).dive;

  /// Confirmed new content for a stored dive with the same source id:
  /// the measured data is replaced; site, notes, rating and what is known
  /// about the tank stay (T79). The number follows the start (T72).
  Future<Dive> _replace(
    String id,
    ImportedDive dive,
    String? diveComputerId,
  ) async {
    final old = (await _dives.findById(id))!;
    final fresh = dive.toDive(
      diverId: old.diverId,
      diveComputerId: diveComputerId ?? old.diveComputerId,
    );
    final (maxTemperature, minTemperature) = mergeRange(
      oldHigh: old.maxTemperatureC,
      oldLow: old.minTemperatureC,
      high: fresh.maxTemperatureC,
      low: fresh.minTemperatureC,
    );
    return (await _dives.save(
      Dive(
        id: old.id,
        diverId: old.diverId,
        number: old.number,
        // A site set in the preview only fills an empty one (T25.3).
        siteName: old.siteName ?? fresh.siteName,
        siteCatalogueId: old.siteName != null
            ? old.siteCatalogueId
            : fresh.siteCatalogueId,
        // Coordinates belong to the name: a named site keeps its own,
        // also none, instead of another place's (T48.4).
        siteLat: old.siteName != null ? old.siteLat : fresh.siteLat,
        siteLon: old.siteName != null ? old.siteLon : fresh.siteLon,
        diveComputerId: fresh.diveComputerId,
        source: fresh.source,
        sourceId: fresh.sourceId,
        start: fresh.start,
        utcOffsetS: fresh.utcOffsetS,
        durationS: fresh.durationS,
        maxDepthM: fresh.maxDepthM,
        avgDepthM: mergeAvgDepth(
          old.avgDepthM,
          fresh.avgDepthM,
          maxDepthM: fresh.maxDepthM,
        ),
        minTemperatureC: minTemperature,
        maxTemperatureC: maxTemperature,
        waterType: old.waterType,
        notes: old.notes,
        rating: old.rating,
        // Lead, equipment and partners are the user's (ADR 0007, 0011); null
        // keeps the links.
        weightKg: old.weightKg,
        visibility: old.visibility,
        current: old.current,
        kinds: old.kinds,
        samples: fresh.samples,
        tanks: mergeTanks(old.tanks, fresh.tanks),
        events: fresh.events,
      ),
    )).dive;
  }
}
