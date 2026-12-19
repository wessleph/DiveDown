// The people the diver dives with (ADR 0011, ui-spec §5.4, §5.11). Pure Dart.

/// Belongs to the person, not to the single dive. The names are stored.
enum PartnerRole { buddy, guide }

class Partner {
  const Partner({
    this.id,
    required this.name,
    this.role = PartnerRole.buddy,
    this.deleted = false,
  });

  /// UUID v4; null for a person who is stored together with the dive.
  final String? id;

  /// 1 to [maxNameLength] characters, never logged and never on the share
  /// card (ADR 0011).
  final String name;
  final PartnerRole role;

  /// Soft deleted: hidden from list and suggestions, still shown on old
  /// dives.
  final bool deleted;

  static const maxNameLength = 60;

  /// Two names are the same person ignoring case and outer spaces.
  static String nameKey(String name) => name.trim().toLowerCase();
}

/// [PartnerRepository.update] refused: another person has that name.
class PartnerNameTaken implements Exception {
  const PartnerNameTaken();
}

/// People are created by saving a dive with them (`Dive.partners`).
abstract interface class PartnerRepository {
  /// The diver's partners that are not deleted, by name ignoring case.
  Future<List<Partner>> list(String diverId);

  /// Like [list], but the ones on the newest dives first, then those
  /// without a dive by name.
  Future<List<Partner>> recent(String diverId);

  /// Changes name and role; throws [PartnerNameTaken]. Takes over the dives
  /// of deleted partners of that name (ADR 0011).
  Future<void> update(Partner partner);

  /// Soft delete (ADR 0011).
  Future<void> delete(String id);

  /// The partners on most dives, deleted ones included; on a tie the one on
  /// the newest dive first (ui-spec §5.15).
  Future<List<({Partner partner, int dives})>> ranking(
    String diverId, {
    int limit = 5,
  });

  /// Partner names grouped by dive ID (for logbook search and export).
  Future<Map<String, List<String>>> namesByDive(String diverId);

  /// Replaces the partners linked to [diveId] with [partners], creating or
  /// reviving partners by name as needed.
  Future<void> setForDive(
    String diverId,
    String diveId,
    List<Partner> partners,
  );
}
