import 'dart:typed_data';

import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_certification_repository.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/certification/certification.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sql;

void main() {
  late AppDatabase db;
  late DriftCertificationRepository repo;
  late String diverId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftCertificationRepository(db);
    final diver = await DriftDiverRepository(db)
        .create(const Diver(name: 'Anna'));
    diverId = diver.id!;
  });

  tearDown(() => db.close());

  test('saves, lists, updates and soft-deletes certifications', () async {
    expect(await repo.list(diverId), isEmpty);

    final first = await repo.save(
      diverId,
      Certification(
        organization: ' PADI ',
        name: ' Open Water Diver ',
        number: ' 12345 ',
        issuedOn: DateTime.utc(2022, 6, 15),
        notes: ' Hurghada ',
      ),
    );
    expect(first.id, isNotNull);
    expect(first.organization, 'PADI');
    expect(first.name, 'Open Water Diver');
    expect(first.number, '12345');
    expect(first.notes, 'Hurghada');

    final second = await repo.save(
      diverId,
      Certification(
        organization: 'SSI',
        name: 'Nitrox',
        issuedOn: DateTime.utc(2024, 8, 1),
      ),
    );

    // Newest issuedOn comes first.
    final list = await repo.list(diverId);
    expect(list.map((c) => c.id), [second.id, first.id]);

    final updated = await repo.save(
      diverId,
      first.copyWith(name: 'AOWD', clearNotes: true),
    );
    expect(updated.id, first.id);
    expect(updated.name, 'AOWD');
    expect(updated.notes, isNull);

    await repo.delete(second.id!);
    final afterDelete = await repo.list(diverId);
    expect(afterDelete.map((c) => c.id), [first.id]);
  });

  test('persists, replaces and clears optional cardImage bytes', () async {
    final img1 = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);
    final img2 = Uint8List.fromList([137, 80, 78, 71, 9, 8, 7, 6]);

    final saved = await repo.save(
      diverId,
      Certification(
        organization: 'PADI',
        name: 'AOWD',
        number: '2401A12345',
        cardImage: img1,
      ),
    );
    expect(saved.cardImage, img1);
    expect((await repo.list(diverId)).single.cardImage, img1);

    await repo.save(diverId, saved.copyWith(cardImage: img2));
    expect((await repo.list(diverId)).single.cardImage, img2);

    await repo.save(diverId, saved.copyWith(clearCardImage: true));
    expect((await repo.list(diverId)).single.cardImage, isNull);
  });

  test(
    'migrates schema v6 certifications table to v7 with card_image',
    () async {
      final raw = sql.sqlite3.openInMemory();
      raw.execute('PRAGMA user_version = 6');
      raw.execute('''
      CREATE TABLE divers (
        id TEXT PRIMARY KEY NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        name TEXT NOT NULL,
        first_dive_number INTEGER NOT NULL DEFAULT 1
      )
    ''');
      raw.execute('''
      CREATE TABLE certifications (
        id TEXT PRIMARY KEY NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        diver_id TEXT NOT NULL REFERENCES divers(id),
        organization TEXT NOT NULL,
        name TEXT NOT NULL,
        number TEXT,
        issued_on INTEGER,
        notes TEXT
      )
    ''');
      raw.execute(
        "INSERT INTO divers (id, created_at, updated_at, name) "
        "VALUES ('d1', 1700000000, 1700000000, 'Philipp')",
      );
      raw.execute(
        "INSERT INTO certifications (id, created_at, updated_at, diver_id, organization, name, number) "
        "VALUES ('c1', 1700000000, 1700000000, 'd1', 'PADI', 'OWD', '111')",
      );

      final migrated = AppDatabase(NativeDatabase.opened(raw));
      addTearDown(migrated.close);

      final migratedRepo = DriftCertificationRepository(migrated);
      final existing = await migratedRepo.list('d1');
      expect(existing, hasLength(1));
      expect(existing.single.number, '111');
      expect(existing.single.cardImage, isNull);

      final bytes = Uint8List.fromList([137, 80, 78, 71]);
      await migratedRepo.save('d1', existing.single.copyWith(cardImage: bytes));
      expect((await migratedRepo.list('d1')).single.cardImage, bytes);
    },
  );
}
