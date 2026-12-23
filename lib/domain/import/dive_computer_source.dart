import 'dart:typed_data';

import 'imported_dive.dart';

/// A dive computer found by the BLE scan (design.md §4.1).
class DiscoveredComputer {
  const DiscoveredComputer({
    required this.name,
    required this.vendor,
    required this.product,
    required this.model,
    required this.address,
  });

  /// Model code for a computer the scan recognises but libdivecomputer
  /// cannot read, e.g. the Suunto Ocean as „S19 …“ (ui-spec §5.6, T12.7).
  static const unsupportedModel = -1;

  /// Advertised BLE name, e.g. „EON Core“.
  final String name;
  final String vendor;
  final String product;
  final int model;

  /// BLE address (Android) or identifier (iOS).
  final String address;

  bool get supported => model != unsupportedModel;

  /// Suunto Ocean and Nautic: experimental, paired with a code on the watch
  /// and slow to read (T81).
  bool get isSuuntoWatch =>
      vendor == 'Suunto' && const {'Ocean', 'Nautic'}.contains(product);

  /// Last four hex digits of the address, for the PIN dialog: „3F7A“
  /// (security.md: say which device asks).
  String get shortId {
    final hex = address.replaceAll(RegExp('[^0-9A-Fa-f]'), '').toUpperCase();
    return hex.length <= 4 ? hex : hex.substring(hex.length - 4);
  }
}

/// What a download reports, in order. Ends with exactly one of
/// [TransferCompleted], [TransferCancelled] or [TransferFailed].
sealed class TransferEvent {
  const TransferEvent();
}

/// Bytes read so far; [total] is 0 when unknown.
class TransferProgress extends TransferEvent {
  const TransferProgress(this.current, this.total);

  final int current;
  final int total;
}

class DiveReceived extends TransferEvent {
  const DiveReceived(this.dive);

  final ImportedDive dive;
}

/// The computer asks for the code it shows on its display.
class PinRequested extends TransferEvent {
  const PinRequested();
}

class TransferCompleted extends TransferEvent {
  const TransferCompleted({this.serial, this.firmware});

  final String? serial;
  final String? firmware;
}

/// The user cancelled; dives received before stay valid (ui-spec §5.7).
class TransferCancelled extends TransferEvent {
  const TransferCancelled();
}

class TransferFailed extends TransferEvent {
  const TransferFailed(this.code, this.message, {required this.connectionLost});

  /// Codes that mean the pairing failed or is out of date: iOS reports the
  /// first two, Android the last (T81.15).
  static const pairingErrorCodes = {
    'stale_pairing',
    'discovery_stalled',
    'bond_failed',
  };

  final String code;
  final String message;

  /// Connection could not be made or broke off (ui-spec §5.7 „Verbindung
  /// abgebrochen“); otherwise an unexpected error (§4).
  final bool connectionLost;
}

/// The BLE import source (design.md §3).
abstract interface class DiveComputerSource {
  /// Scans until the platform ends the scan or [stopDiscovery] is called;
  /// the stream then closes. Each address is reported once.
  Stream<DiscoveredComputer> discover();

  Future<void> stopDiscovery();

  /// Reads only dives newer than [sinceFingerprint] (T3.2).
  Stream<TransferEvent> download(
    DiscoveredComputer computer, {
    Uint8List? sinceFingerprint,
  });

  Future<void> submitPin(String pin);

  /// Ends the running download with [TransferCancelled].
  Future<void> cancel();
}
