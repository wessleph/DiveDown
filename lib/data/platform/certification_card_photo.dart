import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../domain/certification/certification.dart';
import '../../domain/import/file_import.dart';
import 'share_photo.dart';

/// Longest side of a stored certification card image. Sharp enough to read
/// small card text on a phone screen while keeping local backups compact.
const maxCardImageLongSide = 1400;

/// Encoded PNG cap so a single certification card cannot bloat the database.
const maxStoredCardImageBytes = 8 * 1024 * 1024;

/// Lets the diver pick a certification card image and normalises it to a
/// resized PNG without EXIF or location metadata. Returns `null` if cancelled.
Future<CardPhotoResult?> loadCertificationCardPhoto(
  ImportFilePicker picker,
) async {
  final picked = await picker.pick();
  return switch (picked) {
    null => null,
    PickFailed(reason: FileImportFailure.tooLarge) => const CardPhotoFailed(
      CardPhotoFailure.tooLarge,
    ),
    PickFailed() => const CardPhotoFailed(CardPhotoFailure.unreadable),
    Picked(:final file) => encodeCertificationCardPhoto(file.bytes),
  };
}

/// Decodes [bytes], scales down so the longer side is at most
/// [maxCardImageLongSide], and re-encodes as PNG (stripping EXIF/GPS metadata).
Future<CardPhotoResult> encodeCertificationCardPhoto(Uint8List bytes) async {
  if (bytes.length > maxSharePhotoBytes) {
    return const CardPhotoFailed(CardPhotoFailure.tooLarge);
  }
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? image;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final longSide = math.max(descriptor.width, descriptor.height);
    final factor = longSide > maxCardImageLongSide
        ? maxCardImageLongSide / longSide
        : 1.0;
    codec = factor >= 1.0
        ? await descriptor.instantiateCodec()
        : await descriptor.instantiateCodec(
            targetWidth: (descriptor.width * factor).round().clamp(
              1,
              maxCardImageLongSide,
            ),
            targetHeight: (descriptor.height * factor).round().clamp(
              1,
              maxCardImageLongSide,
            ),
          );
    final frame = await codec.getNextFrame();
    image = frame.image;
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      return const CardPhotoFailed(CardPhotoFailure.unreadable);
    }
    final encoded = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    if (encoded.length > maxStoredCardImageBytes) {
      return const CardPhotoFailed(CardPhotoFailure.tooLarge);
    }
    return CardPhoto(encoded);
  } catch (_) {
    return const CardPhotoFailed(CardPhotoFailure.unreadable);
  } finally {
    image?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}
