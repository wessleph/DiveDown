/// A diving certification (brevet) held by a diver.
class Certification {
  const Certification({
    this.id,
    required this.organization,
    required this.name,
    this.number,
    this.issuedOn,
    this.notes,
  });

  final String? id;
  final String organization;
  final String name;
  final String? number;
  final DateTime? issuedOn;
  final String? notes;

  Certification copyWith({
    String? id,
    String? organization,
    String? name,
    String? number,
    bool clearNumber = false,
    DateTime? issuedOn,
    bool clearIssuedOn = false,
    String? notes,
    bool clearNotes = false,
  }) => Certification(
    id: id ?? this.id,
    organization: organization ?? this.organization,
    name: name ?? this.name,
    number: clearNumber ? null : (number ?? this.number),
    issuedOn: clearIssuedOn ? null : (issuedOn ?? this.issuedOn),
    notes: clearNotes ? null : (notes ?? this.notes),
  );
}

abstract interface class CertificationRepository {
  Future<List<Certification>> list(String diverId);
  Future<Certification> save(String diverId, Certification certification);
  Future<void> delete(String id);
}
