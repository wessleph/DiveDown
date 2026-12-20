import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/certification/certification.dart';
import 'database.dart';

const _uuid = Uuid();

/// Diving certifications in the local database (schema v6).
class DriftCertificationRepository implements CertificationRepository {
  DriftCertificationRepository(this._db);

  final AppDatabase _db;

  @override
  Future<List<Certification>> list(String diverId) async {
    final rows =
        await (_db.select(_db.certifications)
              ..where((t) => t.diverId.equals(diverId) & t.deletedAt.isNull())
              ..orderBy([
                (t) => OrderingTerm.desc(t.issuedOn),
                (t) => OrderingTerm.asc(t.createdAt),
              ]))
            .get();
    return [for (final r in rows) _fromRow(r)];
  }

  @override
  Future<Certification> save(
    String diverId,
    Certification certification,
  ) async {
    final now = clock.now().toUtc();
    final org = certification.organization.trim();
    final name = certification.name.trim();
    final number = _blankToNull(certification.number);
    final notes = _blankToNull(certification.notes);
    final issuedOn = certification.issuedOn == null
        ? null
        : DateTime.utc(
            certification.issuedOn!.year,
            certification.issuedOn!.month,
            certification.issuedOn!.day,
          );

    if (certification.id == null) {
      final id = _uuid.v4();
      await _db
          .into(_db.certifications)
          .insert(
            CertificationsCompanion.insert(
              id: id,
              createdAt: now,
              updatedAt: now,
              diverId: diverId,
              organization: org,
              name: name,
              number: Value(number),
              issuedOn: Value(issuedOn),
              notes: Value(notes),
              cardImage: Value(certification.cardImage),
            ),
          );
      return Certification(
        id: id,
        organization: org,
        name: name,
        number: number,
        issuedOn: issuedOn,
        notes: notes,
        cardImage: certification.cardImage,
      );
    }

    await (_db.update(
      _db.certifications,
    )..where((t) => t.id.equals(certification.id!))).write(
      CertificationsCompanion(
        organization: Value(org),
        name: Value(name),
        number: Value(number),
        issuedOn: Value(issuedOn),
        notes: Value(notes),
        cardImage: Value(certification.cardImage),
        updatedAt: Value(now),
      ),
    );
    return Certification(
      id: certification.id,
      organization: org,
      name: name,
      number: number,
      issuedOn: issuedOn,
      notes: notes,
      cardImage: certification.cardImage,
    );
  }

  @override
  Future<void> delete(String id) async {
    final now = clock.now().toUtc();
    await (_db.update(_db.certifications)..where((t) => t.id.equals(id))).write(
      CertificationsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  static Certification _fromRow(CertificationRow r) => Certification(
    id: r.id,
    organization: r.organization,
    name: r.name,
    number: r.number,
    issuedOn: r.issuedOn,
    notes: r.notes,
    cardImage: r.cardImage,
  );

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
