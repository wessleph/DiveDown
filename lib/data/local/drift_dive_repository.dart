import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/dive/dive.dart';
import '../../domain/dive/dive_repository.dart';
import '../../domain/dive/diver.dart';
import 'database.dart';

const _uuid = Uuid();

class DriftDiverRepository implements DiverRepository {
  DriftDiverRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> update(Diver diver) =>
      (_db.update(_db.divers)..where((t) => t.id.equals(diver.id!))).write(
        DiversCompanion(
          name: Value(diver.name),
          firstDiveNumber: Value(diver.firstDiveNumber),
          updatedAt: Value(clock.now().toUtc()),
        ),
      );

  @override
  Future<Diver> create(Diver diver) async {
    final now = clock.now().toUtc();
    final stored = diver.copyWith(id: _uuid.v4());
    await _db
        .into(_db.divers)
        .insert(
          DiversCompanion.insert(
            id: stored.id!,
            name: stored.name,
            firstDiveNumber: Value(stored.firstDiveNumber),
            createdAt: now,
            updatedAt: now,
          ),
        );
    return stored;
  }

  @override
  Future<Diver?> findById(String id) async {
    final row = await (_db.select(
      _db.divers,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    if (row == null) return null;
    return Diver(
      id: row.id,
      name: row.name,
      firstDiveNumber: row.firstDiveNumber,
    );
  }

  @override
  Future<List<Diver>> list() async {
    final rows =
        await (_db.select(_db.divers)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.asc(t.createdAt),
                (t) => OrderingTerm.asc(t.rowId),
              ]))
            .get();
    return [
      for (final r in rows)
        Diver(id: r.id, name: r.name, firstDiveNumber: r.firstDiveNumber),
    ];
  }
}

/// Points per dive in the logbook sparkline (T50.12).
const sparklinePoints = 120;

class DriftDiveRepository implements DiveRepository, DiveNumbering {
  DriftDiveRepository(this._db);

  final AppDatabase _db;

  @override
  Future<SaveDiveResult> save(Dive dive) {
    return _db.transaction(() async {
      final now = clock.now().toUtc();
      final id = dive.id ?? _uuid.v4();
      final number = dive.number ?? await _nextNumber(dive.diverId);
      final stored = dive.copyWith(id: id, number: number);

      final existing = await (_db.select(
        _db.dives,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      await _db
          .into(_db.dives)
          .insertOnConflictUpdate(
            _toRow(stored, createdAt: existing?.createdAt ?? now, now: now),
          );
      await _replaceChildren(stored);
      await _linkEquipment(stored, isNew: existing == null);

      final warnings = <DiveWarning>{
        if (await _numberTaken(stored)) DiveWarning.duplicateNumber,
      };
      return SaveDiveResult(stored, warnings: warnings);
    });
  }

  @override
  Future<({double weightKg, String siteName})?> lastWeightAt(
    String diverId, {
    String? siteName,
    String? siteCatalogueId,
    String? excludeDiveId,
  }) async {
    final row = await _newestAtSite(
      diverId,
      siteName: siteName,
      siteCatalogueId: siteCatalogueId,
      excludeDiveId: excludeDiveId,
      noted: (d) => d.weightKg.isNotNull(),
    );
    if (row == null) return null;
    return (weightKg: row.weightKg!, siteName: row.siteName!.trim());
  }

  @override
  Future<LastConditions?> lastConditionsAt(
    String diverId, {
    String? siteName,
    String? siteCatalogueId,
    String? excludeDiveId,
  }) async {
    final row = await _newestAtSite(
      diverId,
      siteName: siteName,
      siteCatalogueId: siteCatalogueId,
      excludeDiveId: excludeDiveId,
      noted: (d) =>
          d.visibility.isNotNull() |
          d.currentStrength.isNotNull() |
          d.kinds.isNotNull(),
    );
    if (row == null) return null;
    final dive = _fromRow(row);
    return (
      visibility: dive.visibility,
      current: dive.current,
      kinds: dive.kinds,
      siteName: row.siteName!.trim(),
    );
  }

  /// The newest dive of [diverId] at the same site (catalogue id, else name
  /// ignoring case and outer spaces) for which [noted] holds (ADR 0007, T40).
  Future<DiveRow?> _newestAtSite(
    String diverId, {
    String? siteName,
    String? siteCatalogueId,
    String? excludeDiveId,
    required Expression<bool> Function($DivesTable d) noted,
  }) async {
    final name = siteName?.trim().toLowerCase() ?? '';
    final byCatalogue = siteCatalogueId != null && siteCatalogueId.isNotEmpty;
    if (name.isEmpty && !byCatalogue) return null;
    final rows =
        await (_db.select(_db.dives)
              ..where((d) {
                // Without a name there is nothing to say „Zuletzt bei …“ (K9).
                var where =
                    d.diverId.equals(diverId) &
                    d.deletedAt.isNull() &
                    d.siteName.isNotNull() &
                    noted(d);
                if (excludeDiveId != null) {
                  where = where & d.id.equals(excludeDiveId).not();
                }
                // Names are compared here in Dart: SQLite's LOWER() only
                // knows ASCII, „Ü“ would stay „Ü“ (W7, T47.7).
                return name.isEmpty
                    ? where & d.siteCatalogueId.equals(siteCatalogueId!)
                    : where;
              })
              ..orderBy([
                (d) => OrderingTerm.desc(d.startLocal),
                (d) => OrderingTerm.desc(d.diveNumber),
              ]))
            .get();
    for (final row in rows) {
      if (byCatalogue && row.siteCatalogueId == siteCatalogueId) return row;
      if (name.isNotEmpty && row.siteName!.trim().toLowerCase() == name) {
        return row;
      }
    }
    return null;
  }

  /// [Dive.equipmentIds] null: a new dive gets the standard set, an existing
  /// one keeps its links (ADR 0007).
  Future<void> _linkEquipment(Dive dive, {required bool isNew}) async {
    var ids = dive.equipmentIds;
    if (ids == null) {
      if (!isNew) return;
      final defaults =
          await (_db.select(_db.equipment)..where(
                (e) =>
                    e.diverId.equals(dive.diverId) &
                    e.isDefault.equals(true) &
                    e.deletedAt.isNull(),
              ))
              .get();
      ids = [for (final e in defaults) e.id];
    }
    final linked = {...ids};
    await (_db.delete(
      _db.diveEquipment,
    )..where((t) => t.diveId.equals(dive.id!))).go();
    await _db.batch(
      (b) => b.insertAll(_db.diveEquipment, [
        for (final e in linked)
          DiveEquipmentCompanion.insert(diveId: dive.id!, equipmentId: e),
      ]),
    );
  }

  Future<List<String>> _loadEquipmentIds(String diveId) async {
    final rows = await (_db.select(
      _db.diveEquipment,
    )..where((t) => t.diveId.equals(diveId))).get();
    return [for (final r in rows) r.equipmentId];
  }

  @override
  Future<Dive?> findById(String id) async {
    final row = await (_db.select(
      _db.dives,
    )..where((t) => t.id.equals(id) & t.deletedAt.isNull())).getSingleOrNull();
    if (row == null) return null;
    return _fromRow(row).copyWith(
      samples: await _loadSamples(id),
      tanks: await _loadTanks(id),
      events: await _loadEvents(id),
      equipmentIds: await _loadEquipmentIds(id),
    );
  }

  @override
  Future<List<Dive>> listForDiver(String diverId) async {
    final rows =
        await (_db.select(_db.dives)
              ..where((t) => t.diverId.equals(diverId) & t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.desc(t.startLocal),
                (t) => OrderingTerm.desc(t.diveNumber),
              ]))
            .get();
    final profiles = await _loadProfiles([for (final r in rows) r.id]);
    return [
      for (final r in rows)
        _fromRow(r).copyWith(samples: profiles[r.id] ?? const []),
    ];
  }

  @override
  Future<List<Dive>> listWithTanksForDiver(String diverId) async {
    final rows =
        await (_db.select(_db.dives)
              ..where((t) => t.diverId.equals(diverId) & t.deletedAt.isNull())
              // Newest first, like listForDiver (T50.13).
              ..orderBy([
                (t) => OrderingTerm.desc(t.startLocal),
                (t) => OrderingTerm.desc(t.diveNumber),
              ]))
            .get();
    if (rows.isEmpty) return const [];
    // One query for the tanks of all dives.
    final tankRows =
        await (_db.select(_db.diveTanks)
              ..where((t) => t.diveId.isIn([for (final r in rows) r.id]))
              ..orderBy([(t) => OrderingTerm.asc(t.tankIndex)]))
            .get();
    final tanks = <String, List<DiveTank>>{};
    for (final r in tankRows) {
      (tanks[r.diveId] ??= []).add(
        DiveTank(
          index: r.tankIndex,
          volumeL: r.volumeL,
          startPressureBar: r.startPressureBar,
          endPressureBar: r.endPressureBar,
          gas: r.o2 == null ? null : GasMix(o2: r.o2!, he: r.he ?? 0),
        ),
      );
    }
    return [
      for (final r in rows)
        _fromRow(r).copyWith(tanks: tanks[r.id] ?? const []),
    ];
  }

  /// Time and depth only, for the logbook sparklines (ui-spec §5.2, T21.14).
  /// Thinned in SQLite to about [sparklinePoints] per dive, always with the
  /// first, the last and the deepest sample (T50.12): a long logbook would
  /// otherwise hold every sample of every dive in memory.
  Future<Map<String, List<DiveSample>>> _loadProfiles(List<String> ids) async {
    if (ids.isEmpty) return const {};
    final out = <String, List<DiveSample>>{};
    // SQLite allows 32,766 variables; chunks keep far below.
    for (var from = 0; from < ids.length; from += 500) {
      final chunk = ids.sublist(from, math.min(from + 500, ids.length));
      final marks = List.filled(chunk.length, '?').join(', ');
      final rows = await _db
          .customSelect(
            'SELECT dive_id, time_s, depth_m FROM ('
            ' SELECT dive_id, time_s, depth_m,'
            '  ROW_NUMBER() OVER w AS rn,'
            '  COUNT(*) OVER (PARTITION BY dive_id) AS n,'
            // Only the first deepest point: a flat bottom stays thin.
            '  ROW_NUMBER() OVER (PARTITION BY dive_id'
            '   ORDER BY depth_m DESC, time_s) AS deep_rn'
            ' FROM dive_samples WHERE dive_id IN ($marks)'
            ' WINDOW w AS (PARTITION BY dive_id ORDER BY time_s)'
            ') WHERE (rn - 1) % MAX(1, (n + ${sparklinePoints - 2}) / '
            '${sparklinePoints - 1}) = 0'
            ' OR rn = n OR deep_rn = 1'
            ' ORDER BY dive_id, time_s',
            variables: [for (final id in chunk) Variable.withString(id)],
            readsFrom: {_db.diveSamples},
          )
          .get();
      for (final r in rows) {
        (out[r.read<String>('dive_id')] ??= []).add(
          DiveSample(
            timeS: r.read<int>('time_s'),
            depthM: r.read<double>('depth_m'),
          ),
        );
      }
    }
    return out;
  }

  @override
  Future<int> nextNumber(String diverId) => _nextNumber(diverId);

  @override
  Future<void> shiftNumbers(
    String diverId,
    int delta, {
    int? firstDiveNumber,
  }) => _db.transaction(() async {
    final now = clock.now().toUtc();
    if (delta != 0) {
      await _db.customUpdate(
        'UPDATE dives SET dive_number = dive_number + ?, updated_at = ? '
        'WHERE diver_id = ? AND deleted_at IS NULL',
        variables: [
          Variable.withInt(delta),
          Variable.withDateTime(now),
          Variable.withString(diverId),
        ],
        updates: {_db.dives},
      );
    }
    if (firstDiveNumber != null) {
      await (_db.update(_db.divers)..where((t) => t.id.equals(diverId))).write(
        DiversCompanion(
          firstDiveNumber: Value(firstDiveNumber),
          updatedAt: Value(now),
        ),
      );
    }
  });

  /// Live dives of the diver by start time, ties by old number.
  Future<List<DiveRow>> _byDate(String diverId) =>
      (_db.select(_db.dives)
            ..where((t) => t.diverId.equals(diverId) & t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm.asc(t.startLocal),
              (t) => OrderingTerm.asc(t.diveNumber),
            ]))
          .get();

  @override
  Future<int> renumberByDate(String diverId, {required int start}) {
    return _db.transaction(() async {
      final rows = await _byDate(diverId);
      final now = clock.now().toUtc();
      for (final (i, row) in rows.indexed) {
        if (row.diveNumber == start + i) continue;
        await (_db.update(_db.dives)..where((t) => t.id.equals(row.id))).write(
          DivesCompanion(diveNumber: Value(start + i), updatedAt: Value(now)),
        );
      }
      return rows.length;
    });
  }

  @override
  Future<bool> numbersFollowDates(String diverId) async {
    final rows = await _byDate(diverId);
    for (var i = 1; i < rows.length; i++) {
      if (rows[i].diveNumber <= rows[i - 1].diveNumber) return false;
    }
    return true;
  }

  @override
  Future<Dive?> findBySource(
    String diverId,
    DiveSource source,
    String sourceId,
  ) async {
    final row =
        await (_db.select(_db.dives)
              ..where(
                (t) =>
                    t.diverId.equals(diverId) &
                    t.source.equals(_sourceNames[source]!) &
                    t.sourceId.equals(sourceId) &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<List<Dive>> listStartingBetween(
    String diverId,
    DateTime from,
    DateTime to,
  ) async {
    final rows =
        await (_db.select(_db.dives)..where(
              (t) =>
                  t.diverId.equals(diverId) &
                  t.deletedAt.isNull() &
                  t.startLocal.isBetweenValues(
                    _wallClockAsUtc(from),
                    _wallClockAsUtc(to),
                  ),
            ))
            .get();
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> delete(String id) => _setDeleted(id, clock.now().toUtc());

  @override
  Future<void> restore(String id) => _setDeleted(id, null);

  Future<void> _setDeleted(String id, DateTime? deletedAt) {
    return (_db.update(_db.dives)..where((t) => t.id.equals(id))).write(
      DivesCompanion(
        deletedAt: Value(deletedAt),
        updatedAt: Value(clock.now().toUtc()),
      ),
    );
  }

  /// Highest number of the diver + 1, starting at `first_dive_number`.
  Future<int> _nextNumber(String diverId) async {
    final max = _db.dives.diveNumber.max();
    final highest =
        await (_db.selectOnly(_db.dives)
              ..addColumns([max])
              ..where(
                _db.dives.diverId.equals(diverId) &
                    _db.dives.deletedAt.isNull(),
              ))
            .map((r) => r.read(max))
            .getSingle();
    if (highest != null) return highest + 1;
    final diver = await (_db.select(
      _db.divers,
    )..where((t) => t.id.equals(diverId))).getSingle();
    return diver.firstDiveNumber;
  }

  Future<bool> _numberTaken(Dive dive) async {
    final other =
        await (_db.select(_db.dives)
              ..where(
                (t) =>
                    t.diverId.equals(dive.diverId) &
                    t.diveNumber.equals(dive.number!) &
                    t.id.equals(dive.id!).not() &
                    t.deletedAt.isNull(),
              )
              ..limit(1))
            .getSingleOrNull();
    return other != null;
  }

  Future<void> _replaceChildren(Dive dive) async {
    final id = dive.id!;
    for (final table in <TableInfo<Table, Object?>>[
      _db.diveSamples,
      _db.diveTankPressures,
      _db.diveTanks,
      _db.diveEvents,
    ]) {
      await _db.customStatement(
        'DELETE FROM ${table.actualTableName} WHERE dive_id = ?',
        [id],
      );
    }

    await _db.batch((b) {
      b.insertAll(_db.diveSamples, [
        for (final s in dive.samples)
          DiveSamplesCompanion.insert(
            diveId: id,
            timeS: s.timeS,
            depthM: s.depthM,
            temperatureC: Value(s.temperatureC),
            heartRate: Value(s.heartRate),
            ndlS: Value(s.ndlS),
            decoCeilingM: Value(s.decoCeilingM),
            decoTimeS: Value(s.decoTimeS),
            gasIndex: Value(s.gasIndex),
          ),
      ]);
      b.insertAll(_db.diveTankPressures, [
        for (final s in dive.samples)
          for (final p in s.pressures)
            DiveTankPressuresCompanion.insert(
              diveId: id,
              timeS: s.timeS,
              tankIndex: p.tankIndex,
              pressureBar: p.pressureBar,
            ),
      ]);
      b.insertAll(_db.diveTanks, [
        for (final t in dive.tanks)
          DiveTanksCompanion.insert(
            diveId: id,
            tankIndex: t.index,
            volumeL: Value(t.volumeL),
            startPressureBar: Value(t.startPressureBar),
            endPressureBar: Value(t.endPressureBar),
            o2: Value(t.gas?.o2),
            he: Value(t.gas?.he),
          ),
      ]);
      b.insertAll(_db.diveEvents, [
        for (final e in dive.events)
          DiveEventsCompanion.insert(
            id: _uuid.v4(),
            diveId: id,
            timeS: e.timeS,
            type: e.type,
            value: Value(e.value),
          ),
      ]);
    });
  }

  Future<List<DiveSample>> _loadSamples(String diveId) async {
    final pressureRows =
        await (_db.select(_db.diveTankPressures)
              ..where((t) => t.diveId.equals(diveId))
              ..orderBy([
                (t) => OrderingTerm.asc(t.timeS),
                (t) => OrderingTerm.asc(t.tankIndex),
              ]))
            .get();
    final pressures = <int, List<TankPressure>>{};
    for (final p in pressureRows) {
      (pressures[p.timeS] ??= []).add(
        TankPressure(tankIndex: p.tankIndex, pressureBar: p.pressureBar),
      );
    }

    final rows =
        await (_db.select(_db.diveSamples)
              ..where((t) => t.diveId.equals(diveId))
              ..orderBy([(t) => OrderingTerm.asc(t.timeS)]))
            .get();
    return [
      for (final r in rows)
        DiveSample(
          timeS: r.timeS,
          depthM: r.depthM,
          temperatureC: r.temperatureC,
          pressures: pressures[r.timeS] ?? const [],
          heartRate: r.heartRate,
          ndlS: r.ndlS,
          decoCeilingM: r.decoCeilingM,
          decoTimeS: r.decoTimeS,
          gasIndex: r.gasIndex,
        ),
    ];
  }

  Future<List<DiveTank>> _loadTanks(String diveId) async {
    final rows =
        await (_db.select(_db.diveTanks)
              ..where((t) => t.diveId.equals(diveId))
              ..orderBy([(t) => OrderingTerm.asc(t.tankIndex)]))
            .get();
    return [
      for (final r in rows)
        DiveTank(
          index: r.tankIndex,
          volumeL: r.volumeL,
          startPressureBar: r.startPressureBar,
          endPressureBar: r.endPressureBar,
          gas: r.o2 == null ? null : GasMix(o2: r.o2!, he: r.he ?? 0),
        ),
    ];
  }

  Future<List<DiveEvent>> _loadEvents(String diveId) async {
    final rows =
        await (_db.select(_db.diveEvents)
              ..where((t) => t.diveId.equals(diveId))
              ..orderBy([(t) => OrderingTerm.asc(t.timeS)]))
            .get();
    return [
      for (final r in rows)
        DiveEvent(timeS: r.timeS, type: r.type, value: r.value),
    ];
  }
}

// Stored names from design.md §5.
const _sourceNames = {
  DiveSource.diveComputer: 'dive_computer',
  DiveSource.fit: 'fit',
  DiveSource.appleHealth: 'apple_health',
  DiveSource.manual: 'manual',
};

/// The wall-clock start is stored as if it were UTC, so it never shifts with
/// the time zone of the phone (ADR 0004, T4.1).
DateTime _wallClockAsUtc(DateTime t) => DateTime.utc(
  t.year,
  t.month,
  t.day,
  t.hour,
  t.minute,
  t.second,
  t.millisecond,
);

DivesCompanion _toRow(
  Dive d, {
  required DateTime createdAt,
  required DateTime now,
}) {
  return DivesCompanion.insert(
    id: d.id!,
    diverId: d.diverId,
    diveNumber: d.number!,
    siteName: Value(d.siteName),
    siteCatalogueId: Value(d.siteCatalogueId),
    siteLat: Value(d.siteLat),
    siteLon: Value(d.siteLon),
    diveComputerId: Value(d.diveComputerId),
    source: _sourceNames[d.source]!,
    sourceId: Value(d.sourceId),
    startLocal: _wallClockAsUtc(d.start),
    utcOffsetS: Value(d.utcOffsetS),
    durationS: d.durationS,
    maxDepthM: d.maxDepthM,
    avgDepthM: Value(d.avgDepthM),
    minTemperatureC: Value(d.minTemperatureC),
    maxTemperatureC: Value(d.maxTemperatureC),
    waterType: Value(d.waterType?.name),
    notes: Value(d.notes),
    rating: Value(d.rating),
    weightKg: Value(d.weightKg),
    visibility: Value(d.visibility?.name),
    currentStrength: Value(d.current?.name),
    kinds: Value(
      d.kinds.isEmpty
          ? null
          : [
              for (final k in DiveKind.values)
                if (d.kinds.contains(k)) k.name,
            ].join(','),
    ),
    createdAt: createdAt,
    updatedAt: now,
  );
}

Dive _fromRow(DiveRow r) {
  return Dive(
    id: r.id,
    diverId: r.diverId,
    number: r.diveNumber,
    siteName: r.siteName,
    siteCatalogueId: r.siteCatalogueId,
    siteLat: r.siteLat,
    siteLon: r.siteLon,
    diveComputerId: r.diveComputerId,
    source: _sourceNames.entries.firstWhere((e) => e.value == r.source).key,
    sourceId: r.sourceId,
    start: r.startLocal.toUtc(),
    utcOffsetS: r.utcOffsetS,
    durationS: r.durationS,
    maxDepthM: r.maxDepthM,
    avgDepthM: r.avgDepthM,
    minTemperatureC: r.minTemperatureC,
    maxTemperatureC: r.maxTemperatureC,
    waterType: r.waterType == null
        ? null
        : WaterType.values.byName(r.waterType!),
    notes: r.notes,
    rating: r.rating,
    weightKg: r.weightKg,
    visibility: WaterVisibility.values.asNameMap()[r.visibility],
    current: WaterCurrent.values.asNameMap()[r.currentStrength],
    kinds: _kinds(r.kinds),
  );
}

/// Kinds from their stored names; unknown names are skipped.
Set<DiveKind> _kinds(String? stored) {
  if (stored == null || stored.isEmpty) return const {};
  final byName = DiveKind.values.asNameMap();
  return {for (final name in stored.split(',')) ?byName[name]};
}
