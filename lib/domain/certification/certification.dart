import 'dart:typed_data';

/// A diving certification (brevet) held by a diver.
class Certification {
  const Certification({
    this.id,
    required this.organization,
    required this.name,
    this.number,
    this.issuedOn,
    this.notes,
    this.cardImage,
  });

  final String? id;
  final String organization;
  final String name;
  final String? number;
  final DateTime? issuedOn;
  final String? notes;

  /// Optional PNG bytes of the certification card (metadata stripped).
  final Uint8List? cardImage;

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
    Uint8List? cardImage,
    bool clearCardImage = false,
  }) => Certification(
    id: id ?? this.id,
    organization: organization ?? this.organization,
    name: name ?? this.name,
    number: clearNumber ? null : (number ?? this.number),
    issuedOn: clearIssuedOn ? null : (issuedOn ?? this.issuedOn),
    notes: clearNotes ? null : (notes ?? this.notes),
    cardImage: clearCardImage ? null : (cardImage ?? this.cardImage),
  );
}

abstract interface class CertificationRepository {
  Future<List<Certification>> list(String diverId);
  Future<Certification> save(String diverId, Certification certification);
  Future<void> delete(String id);
}

/// Why a chosen certification card image could not be used.
enum CardPhotoFailure { tooLarge, unreadable }

sealed class CardPhotoResult {
  const CardPhotoResult();
}

class CardPhoto extends CardPhotoResult {
  const CardPhoto(this.pngBytes);

  final Uint8List pngBytes;
}

class CardPhotoFailed extends CardPhotoResult {
  const CardPhotoFailed(this.reason);

  final CardPhotoFailure reason;
}
