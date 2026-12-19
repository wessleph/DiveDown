import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_certification_repository.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/certification/certification.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
