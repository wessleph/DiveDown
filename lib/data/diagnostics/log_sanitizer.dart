import '../../domain/diagnostics/diagnostic_log.dart';

export '../../domain/diagnostics/diagnostic_log.dart'
    show
        appLogCategory,
        importLogCategory,
        backupLogCategory,
        errorLogCategory,
        healthLogCategory;

/// Categories that may be written (positive list, security.md A4, T10.7).
/// Plugin: `BLE`, `SER`, `LDC`. App: see the constants below.
const allowedLogCategories = {
  'BLE',
  'SER',
  'LDC',
  appLogCategory,
  importLogCategory,
  backupLogCategory,
  errorLogCategory,
  healthLogCategory,
};

/// Applies the rules of security.md A4 and §3 to one entry; null when it
/// must not be written at all.
///
/// - not on [allowedLogCategories]: dropped (T10.7)
/// - [release]: libdivecomputer HEXDUMP lines and BLE devices that are not
///   dive computers („Unmatched device/peripheral …“, „Unnamed device …“)
///   are dropped, raw packet bytes `data=<hex>` removed (T10.3, T10.4,
///   T46.1)
/// - MAC addresses → `••:EE:FF`, CoreBluetooth UUIDs → `••E6F7`,
///   `serial=12345678` → `serial=••5678` (T10.1, T10.2, T46.1),
///   `Suunto Ocean 123456789012` → `Suunto Ocean ••9012` (T81.17)
/// - decimal coordinates → `[Ort entfernt]` (T10.5)
/// - e-mail addresses and paths with a user name → `[entfernt]` (T10.6)
LogEntry? sanitizeLogEntry(LogEntry entry, {required bool release}) {
  if (!allowedLogCategories.contains(entry.category)) return null;
  var m = entry.message;
  if (release) {
    if (_hexdump.hasMatch(m) || _unmatched.hasMatch(m)) return null;
    m = m.replaceAllMapped(_packetBytes, (x) => '${x[1]}[entfernt]');
  }
  return entry.copyWith(message: sanitizeLogText(m));
}

/// The content rules alone (T10.1, T10.2, T10.5, T10.6), also for stack
/// traces (T10.12).
String sanitizeLogText(String text) => text
    .replaceAll(_email, '[entfernt]')
    .replaceAllMapped(_userPath, (_) => '[entfernt]')
    .replaceAllMapped(_uuid, (m) => '••${m[1]}')
    .replaceAllMapped(_mac, (m) => '••:${m[1]}:${m[2]}')
    .replaceAllMapped(_serial, (m) {
      final value = m[2]!.replaceAll('-', '');
      final tail = value.length <= 4
          ? ''
          : value.length <= 6
          ? value.substring(value.length - 2)
          : value.substring(value.length - 4);
      return '${m[1]}••$tail';
    })
    .replaceAllMapped(_suuntoWatch, (m) => '${m[1]}••${m[2]}')
    .replaceAll(_degrees, '[Ort entfernt]')
    .replaceAll(_coordinatePair, '[Ort entfernt]')
    .replaceAll(_coordinate, '[Ort entfernt]');

final _hexdump = RegExp(r'HEXDUMP', caseSensitive: false);
final _unmatched = RegExp(
  r'Unmatched (?:device|peripheral)|Unnamed device',
  caseSensitive: false,
);

/// Raw BLE bytes of the iOS plugin: `data=0a1b2c…(+4)`; `<empty>` stays.
final _packetBytes = RegExp(
  r'(\bdata=)[0-9A-Fa-f]+(?:\.\.\.\(\+\d+\))?',
  caseSensitive: false,
);

/// A full UUID (iOS names BLE devices by one); keeps the last four.
final _uuid = RegExp(
  r'\b[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-'
  r'[0-9A-Fa-f]{8}([0-9A-Fa-f]{4})\b',
);

/// Six hex pairs with colons or dashes; keeps the last two.
final _mac = RegExp(
  r'\b(?:[0-9A-Fa-f]{2}[:-]){4}([0-9A-Fa-f]{2})[:-]([0-9A-Fa-f]{2})\b',
);

/// `serial=…`, `serial: …`, `serialNumber=…`, `serial_number=…`,
/// `device_serial=…`, `sn=…`, `S/N: …`, JSON `"serial":"…"` and `Serial 123…`;
/// hex or decimal, optional `0x`, groups with dashes; the value holds a digit.
final _serial = RegExp(
  r'''\b((?:(?:device_)?serial(?:_?number)?|s/n|sn)["']?(?:\s*[=:]\s*|\s+)["']?)(?:0x)?'''
  r'(?=[0-9A-Za-z-]*\d)([0-9A-Za-z]+(?:-[0-9A-Za-z]+)*)',
  caseSensitive: false,
);

/// The Bluetooth name of a Suunto Ocean or Nautic holds its serial number;
/// keeps the last four.
final _suuntoWatch = RegExp(
  r'\b(Suunto (?:Ocean|Nautic(?: S)?) )[0-9A-Z]+([0-9A-Z]{4})\b',
  caseSensitive: false,
);

/// Decimal degrees with at least four decimals, with point or comma and an
/// optional N/S/E/W (capitals: `12.3456s` is seconds). Depths (18.4), versions
/// (1.0.1234), clock times (10:00:00.123456) and values with a unit (12.3456s)
/// stay, while `lat:27.8123` or `{"lat":27.8123}` are redacted (T10.5, T48.8).
final _coordinate = RegExp(
  r'(?<![\d.])(?<!\d:)-?\b\d{1,3}[.,]\d{4,}(?:[NSEW]\b|(?![\dA-Za-z.]))',
);

/// „27.812, 33.920“ is one place (three decimals, about 100 m), so it
/// becomes one marker; without comma only with N/S/E/W. Two plain values
/// like „12.345 13.456“ stay (T48.8).
final _coordinatePair = RegExp(
  r'(?<![\d.])(?<!\d:)-?\b(?:\d{1,3}\.\d{3,}\s*[,;]\s*-?\d{1,3}\.\d{3,}'
  r'(?![\dA-Za-z.])|\d{1,3}\.\d{3,}[NSEW]\s*[,;]?\s*-?\d{1,3}\.\d{3,}'
  r'[NSEW]\b)',
);

/// Degrees with minutes, decimal minutes or seconds: `27°48'44"N`,
/// `27° 48′ 44.5″ N`, `27°48.7'N`.
final _degrees = RegExp(
  r'''\d{1,3}°\s*\d{1,2}(?:[.,]\d+)?['′]\s*(?:\d{1,2}(?:[.,]\d+)?["″]?)?\s*'''
  r'[NSEWnsew]?',
);

final _email = RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+');

/// Windows, macOS, Linux, Android and iOS paths below a user or app folder.
final _userPath = RegExp(
  r'(?:[A-Za-z]:[\\/]Users[\\/]|/Users/|/home/|'
  r'/storage/emulated/\d+/|/sdcard/|/data/user/\d+/|'
  r'/private/var/mobile/|/var/mobile/)'
  r'(?:[^\\/\n:]{1,64}(?=[\\/])|[^\s\\/:)\]]+)(?:[\\/][^\s)\]]*)?',
  caseSensitive: false,
);
