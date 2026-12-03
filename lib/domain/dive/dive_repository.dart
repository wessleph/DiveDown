import 'dive.dart';
import 'diver.dart';

class SaveDiveResult {
  const SaveDiveResult(this.dive);

  /// The dive as stored, with id and number filled in.
  final Dive dive;
}

abstract interface class DiverRepository {
  Future<Diver> create(Diver diver);
  Future<Diver?> findById(String id);

  /// All divers that are not deleted, in the order they were created.
  Future<List<Diver>> list();

  /// Stores name and start number and renumbers the dives (ui-spec §5.11).
  Future<void> update(Diver diver);
}

/// Conditions of an earlier dive, for „Zuletzt bei …“ (T40).
typedef LastConditions = ({
  WaterVisibility? visibility,
  WaterCurrent? current,
  Set<DiveKind> kinds,
  String siteName,
});

abstract interface class DiveRepository {
  /// Inserts or updates a dive with all samples, tanks and events. The app
  /// numbers the dives by date (T72); [Dive.number] given here does not count.
  Future<SaveDiveResult> save(Dive dive);
  Future<Dive?> findById(String id);

  /// Dives of one diver that are not deleted, newest first.
  /// For the list only: samples, tanks and events are left empty.
  Future<List<Dive>> listForDiver(String diverId);

  /// Like [listForDiver], with the tanks, for the statistics (T39.8).
  /// Samples and events are left empty.
  Future<List<Dive>> listWithTanksForDiver(String diverId);

  /// The diver's dive from this source with this id, not deleted (T2).
  Future<Dive?> findBySource(
    String diverId,
    DiveSource source,
    String sourceId,
  );

  /// The diver's dives starting within [from]..[to] (wall clock, inclusive),
  /// not deleted. For the list only, like [listForDiver].
  Future<List<Dive>> listStartingBetween(
    String diverId,
    DateTime from,
    DateTime to,
  );

  /// Lead of the diver's newest other dive at the same site (ADR 0007):
  /// same [siteCatalogueId], else the same [siteName] ignoring case and
  /// surrounding spaces. Dives without lead, deleted dives and
  /// [excludeDiveId] do not count. Null when there is none.
  Future<({double weightKg, String siteName})?> lastWeightAt(
    String diverId, {
    String? siteName,
    String? siteCatalogueId,
    String? excludeDiveId,
  });

  /// Conditions of the newest other dive at the same site with at least one
  /// of them noted; same matching rules as [lastWeightAt] (T40).
  Future<LastConditions?> lastConditionsAt(
    String diverId, {
    String? siteName,
    String? siteCatalogueId,
    String? excludeDiveId,
  });

  /// Marks the dive as deleted (soft delete, ADR 0004) and renumbers.
  Future<void> delete(String id);

  /// Undoes [delete]; the dive goes back to its old place.
  Future<void> restore(String id);
}
