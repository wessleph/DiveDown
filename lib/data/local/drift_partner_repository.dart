import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/partner/partner.dart';
import 'database.dart';

const _uuid = Uuid();

/// Dive partners in the local database (ADR 0011).
class DriftPartnerRepository implements PartnerRepository {
  DriftPartnerRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Partner>> list(String diverId) async {
    final rows = await (_db.select(
      _db.partners,
    )..where((t) => t.diverId.equals(diverId) & t.deletedAt.isNull())).get();
    return _byName([for (final r in rows) partnerFromRow(r)]);
  }

  @override
  Future<List<Partner>> recent(String diverId) async {
    final latest = <String, DateTime>{
      for (final u in await _usage(diverId)) u.partner.id!: u.latest,
    };
    final all = await list(diverId);
    final onDives = all.where((p) => latest.containsKey(p.id)).toList()
      ..sort((a, b) {
        final byDate = latest[b.id]!.compareTo(latest[a.id]!);
        return byDate != 0 ? byDate : _compareNames(a, b);
      });
    return [...onDives, ...all.where((p) => !latest.containsKey(p.id))];
  }

  @override
  Future<void> update(Partner partner) => _db.transaction(() async {
    final row = await (_db.select(
      _db.partners,
    )..where((t) => t.id.equals(partner.id!))).getSingle();
    final key = Partner.nameKey(partner.name);
    final others = await list(row.diverId);
    if (others.any((o) => o.id != row.id && Partner.nameKey(o.name) == key)) {
      throw const PartnerNameTaken();
    }
    await _takeOverDeleted(row, key);
    await (_db.update(_db.partners)..where((t) => t.id.equals(row.id))).write(
      PartnersCompanion(
        name: Value(partner.name.trim()),
        role: Value(partner.role.name),
        updatedAt: Value(clock.now().toUtc()),
      ),
    );
  });

  /// The same name is the same person (ADR 0011): the dives of deleted
  /// partners called [key] go to [row].
  Future<void> _takeOverDeleted(PartnerRow row, String key) async {
    final deleted =
        await (_db.select(_db.partners)..where(
              (t) => t.diverId.equals(row.diverId) & t.deletedAt.isNotNull(),
            ))
            .get();
    final link = _db.divePartners;
    for (final old in deleted) {
      if (old.id == row.id || Partner.nameKey(old.name) != key) continue;
      final links = await (_db.select(
        link,
      )..where((t) => t.partnerId.equals(old.id))).get();
      for (final l in links) {
        // Both may have been on the same dive.
        await _db
            .into(link)
            .insert(
              DivePartnersCompanion.insert(diveId: l.diveId, partnerId: row.id),
              mode: InsertMode.insertOrIgnore,
            );
      }
      await (_db.delete(link)..where((t) => t.partnerId.equals(old.id))).go();
    }
  }

  @override
  Future<void> delete(String id) async {
    final now = clock.now().toUtc();
    await (_db.update(_db.partners)..where((t) => t.id.equals(id))).write(
      PartnersCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  @override
  Future<List<({Partner partner, int dives})>> ranking(
    String diverId, {
    int limit = 5,
  }) async {
    final usage = await _usage(diverId);
    usage.sort((a, b) {
      final byCount = b.dives.compareTo(a.dives);
      if (byCount != 0) return byCount;
      final byDate = b.latest.compareTo(a.latest);
      return byDate != 0 ? byDate : _compareNames(a.partner, b.partner);
    });
    return [
      for (final u in usage.take(limit)) (partner: u.partner, dives: u.dives),
    ];
  }

  @override
  Future<Map<String, List<String>>> namesByDive(String diverId) async {
    final link = _db.divePartners;
    final query = _db.select(link).join([
      innerJoin(_db.partners, _db.partners.id.equalsExp(link.partnerId)),
      innerJoin(_db.dives, _db.dives.id.equalsExp(link.diveId)),
    ])..where(_db.dives.diverId.equals(diverId) & _db.dives.deletedAt.isNull());
    final rows = await query.get();
    final map = <String, List<String>>{};
    for (final row in rows) {
      final diveId = row.readTable(link).diveId;
      final name = row.readTable(_db.partners).name;
      (map[diveId] ??= []).add(name);
    }
    return map;
  }

  @override
  Future<void> setForDive(
    String diverId,
    String diveId,
    List<Partner> partners,
  ) => _db.transaction(
    () => linkDivePartners(
      _db,
      diveId: diveId,
      diverId: diverId,
      partners: partners,
    ),
  );

  /// Number and newest start of the dives per partner, deleted partners
  /// included, deleted dives not.
  Future<List<({Partner partner, int dives, DateTime latest})>> _usage(
    String diverId,
  ) async {
    final count = _db.dives.id.count();
    final latest = _db.dives.startLocal.max();
    final link = _db.divePartners;
    final query =
        _db.select(_db.partners).join([
            innerJoin(link, link.partnerId.equalsExp(_db.partners.id)),
            innerJoin(_db.dives, _db.dives.id.equalsExp(link.diveId)),
          ])
          ..addColumns([count, latest])
          ..where(
            _db.partners.diverId.equals(diverId) & _db.dives.deletedAt.isNull(),
          )
          ..groupBy([_db.partners.id]);
    return [
      for (final r in await query.get())
        (
          partner: partnerFromRow(r.readTable(_db.partners)),
          dives: r.read(count)!,
          latest: r.read(latest)!,
        ),
    ];
  }
}

int _compareNames(Partner a, Partner b) =>
    Partner.nameKey(a.name).compareTo(Partner.nameKey(b.name));

List<Partner> _byName(List<Partner> partners) => partners..sort(_compareNames);

/// An unknown role, for example from a newer app, counts as buddy.
Partner partnerFromRow(PartnerRow r) => Partner(
  id: r.id,
  name: r.name,
  role: PartnerRole.values.asNameMap()[r.role] ?? PartnerRole.buddy,
  deleted: r.deletedAt != null,
);

/// The partners on one dive by name, deleted ones included.
Future<List<Partner>> loadDivePartners(AppDatabase db, String diveId) async {
  final link = db.divePartners;
  final rows =
      await (db.select(db.partners).join([
            innerJoin(link, link.partnerId.equalsExp(db.partners.id)),
          ])..where(link.diveId.equals(diveId)))
          .map((r) => r.readTable(db.partners))
          .get();
  return _byName([for (final r in rows) partnerFromRow(r)]);
}

/// Replaces the partners of the dive; call inside its transaction. One
/// without id is the person of that name, or a new one (ADR 0011).
Future<void> linkDivePartners(
  AppDatabase db, {
  required String diveId,
  required String diverId,
  required List<Partner> partners,
}) async {
  final ids = <String>{};
  for (final p in partners) {
    ids.add(p.id ?? await _findOrCreate(db, diverId, p));
  }
  await (db.delete(
    db.divePartners,
  )..where((t) => t.diveId.equals(diveId))).go();
  await db.batch(
    (b) => b.insertAll(db.divePartners, [
      for (final id in ids)
        DivePartnersCompanion.insert(diveId: diveId, partnerId: id),
    ]),
  );
}

Future<String> _findOrCreate(
  AppDatabase db,
  String diverId,
  Partner partner,
) async {
  final now = clock.now().toUtc();
  final key = Partner.nameKey(partner.name);
  // Compared here: SQLite's LOWER() only knows ASCII (W7, T47.7).
  final rows = await (db.select(
    db.partners,
  )..where((t) => t.diverId.equals(diverId))).get();
  final same = [
    for (final r in rows)
      if (Partner.nameKey(r.name) == key) r,
  ];
  final live = same.where((r) => r.deletedAt == null).firstOrNull;
  if (live != null) return live.id;
  if (same.isNotEmpty) {
    // The one deleted last comes back, with the role chosen now.
    final old = same.reduce(
      (a, b) => a.deletedAt!.isBefore(b.deletedAt!) ? b : a,
    );
    await (db.update(db.partners)..where((t) => t.id.equals(old.id))).write(
      PartnersCompanion(
        name: Value(partner.name.trim()),
        role: Value(partner.role.name),
        deletedAt: const Value(null),
        updatedAt: Value(now),
      ),
    );
    return old.id;
  }
  final id = _uuid.v4();
  await db
      .into(db.partners)
      .insert(
        PartnersCompanion.insert(
          id: id,
          diverId: diverId,
          name: partner.name.trim(),
          role: partner.role.name,
          createdAt: now,
          updatedAt: now,
        ),
      );
  return id;
}
