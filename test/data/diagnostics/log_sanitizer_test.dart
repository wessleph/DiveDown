// T10.1-T10.7: what may be written into the diagnostic log
// (security.md A4, §3).
import 'package:divedown/data/diagnostics/log_sanitizer.dart';
import 'package:divedown/domain/diagnostics/diagnostic_log.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _e(String message, {String category = 'BLE'}) => LogEntry(
  time: DateTime.utc(2026, 11, 23, 10),
  category: category,
  level: LogLevel.info,
  message: message,
);

String? _clean(
  String message, {
  String category = 'BLE',
  bool release = true,
}) => sanitizeLogEntry(
  _e(message, category: category),
  release: release,
)?.message;

void main() {
  test('T10.1 MAC addresses keep only the last two bytes', () {
    expect(
      _clean('Connecting to AA:BB:CC:DD:EE:FF (gatt)'),
      'Connecting to ••:EE:FF (gatt)',
    );
    expect(_clean('addr=d4:22:cd:00:3f:7a'), 'addr=••:3f:7a');
  });

  test('T10.2 serial numbers keep only the last four characters', () {
    expect(
      _clean('devinfo serial=12345678 fw=1.2'),
      'devinfo serial=••5678 fw=1.2',
    );
    expect(_clean('serial=0x2219801234'), 'serial=••1234');
    expect(_clean('serial=123'), 'serial=••');
  });

  test('T81.17 Suunto watches carry the serial number in their name', () {
    expect(
      _clean('Peripheral resolved: x (Suunto Ocean 123456789012)'),
      'Peripheral resolved: x (Suunto Ocean ••9012)',
    );
    expect(
      _clean('Matched peripheral x (suunto nautic s 123456789012) -> Suunto'),
      'Matched peripheral x (suunto nautic s ••9012) -> Suunto',
    );
    expect(_clean('-> Suunto Ocean (1)'), '-> Suunto Ocean (1)');
  });

  test('T10.3 HEXDUMP lines of libdivecomputer: dropped in release', () {
    const line = 'INFO: Read: size=20, data=0102030405060708090A';
    expect(
      sanitizeLogEntry(_e('[HEXDUMP] $line', category: 'LDC'), release: true),
      isNull,
    );
    expect(
      sanitizeLogEntry(
        _e('HEXDUMP: Write: size=4, data=DEADBEEF', category: 'LDC'),
        release: true,
      ),
      isNull,
    );
    // Debug builds keep them for the developer.
    expect(
      sanitizeLogEntry(_e('[HEXDUMP] $line', category: 'LDC'), release: false),
      isNotNull,
    );
  });

  test('T10.4 BLE devices that are not dive computers: dropped in release', () {
    const line = 'Unmatched device 11:22:33:44:55:66 (Annas AirPods) rssi=-60';
    expect(sanitizeLogEntry(_e(line), release: true), isNull);
    expect(sanitizeLogEntry(_e(line), release: false), isNotNull);
  });

  test('T10.5 decimal coordinates are removed', () {
    expect(
      _clean('site at 27.8123, 33.9201 saved', category: 'import'),
      'site at [Ort entfernt] saved',
    );
    expect(
      _clean('lat=-8.27512 lon=115.59341', category: 'import'),
      'lat=[Ort entfernt] lon=[Ort entfernt]',
    );
    // Depths, durations and versions stay.
    expect(
      _clean('dive 18.4 m 47 min fw 1.2.3', category: 'import'),
      'dive 18.4 m 47 min fw 1.2.3',
    );
  });

  test('T10.6 e-mail addresses and paths with a user name are removed', () {
    expect(
      _clean('sent to anna.muster@example.org', category: 'error'),
      'sent to [entfernt]',
    );
    expect(
      _clean(r'at C:\Users\anna\Documents\x.fit line 3', category: 'error'),
      'at [entfernt] line 3',
    );
    expect(
      _clean('at /Users/anna/Library/x.dart:12', category: 'error'),
      'at [entfernt]',
    );
    expect(
      _clean('at /home/anna/app/x.dart:12', category: 'error'),
      'at [entfernt]',
    );
  });

  test('T10.7 categories not on the positive list are dropped', () {
    expect(
      sanitizeLogEntry(_e('hello', category: 'gps'), release: true),
      isNull,
    );
    expect(
      sanitizeLogEntry(_e('hello', category: 'notes'), release: false),
      isNull,
    );
    for (final c in allowedLogCategories) {
      expect(
        sanitizeLogEntry(_e('ok', category: c), release: true),
        isNotNull,
        reason: c,
      );
    }
  });

  group('T46.1 iOS and Android BLE details (K1)', () {
    test('devices that are no dive computer: dropped in release', () {
      for (final line in [
        'Unmatched peripheral 6F1C2A9B-3D4E-4F50-8A61-72B3C4D5E6F7 '
            '(Annas AirPods)',
        'Unnamed device 11:22:33:44:55:66 rssi=-71 (no advertised name; '
            'cannot match descriptor)',
      ]) {
        expect(sanitizeLogEntry(_e(line), release: true), isNull, reason: line);
        expect(sanitizeLogEntry(_e(line), release: false), isNotNull);
      }
    });

    test('raw packet bytes: removed in release, kept for the developer', () {
      const line =
          'write withoutResponse 0000FE40-CC7A-482A-984A-7F2ED5B3E58F '
          'bytes=20 data=0a1b2c3d4e5f60718293a4b5c6d7e8f9...(+4)';
      expect(_clean(line), endsWith('bytes=20 data=[entfernt]'));
      expect(_clean(line, release: false), contains('data=0a1b2c3d'));
      expect(
        _clean('read-poll 2A19 bytes=3 delivered=true data=<empty>'),
        'read-poll 2A19 bytes=3 delivered=true data=<empty>',
      );
    });

    test('CoreBluetooth UUIDs keep only the last four characters', () {
      expect(
        _clean(
          'Matched peripheral 6F1C2A9B-3D4E-4F50-8A61-72B3C4D5E6F7 (Perdix)',
        ),
        'Matched peripheral ••E6F7 (Perdix)',
      );
      expect(
        _clean('uuid=6f1c2a9b-3d4e-4f50-8a61-72b3c4d5e6f7', release: false),
        'uuid=••e6f7',
      );
    });
  });

  test('T46.5 Apple Health counts are written (K8, T6.12)', () {
    expect(allowedLogCategories, contains('health'));
    expect(
      _clean(
        '2 workouts, 1 dives, 1 without depth, 340 samples',
        category: 'health',
      ),
      '2 workouts, 1 dives, 1 without depth, 340 samples',
    );
  });

  group('T48.2 more ways a serial, place or user name slips through (W2)', () {
    test('serial number spellings and dashes', () {
      expect(_clean('serialNumber=12345678'), 'serialNumber=••5678');
      expect(_clean('serial_number: 87654321'), 'serial_number: ••4321');
      expect(_clean('serial=1234-5678-9012 fw=2'), 'serial=••9012 fw=2');
    });

    test('coordinates with letters, three decimals, commas or degrees', () {
      for (final line in [
        'at 27.8123N 33.9201E',
        'at 27.812, 33.920',
        'at 27,8123',
        'at 27°48\'44"N',
        'at 27° 48′ 44.5″ N',
      ]) {
        expect(
          _clean(line, category: 'import'),
          isNot(matches(RegExp(r'\d{2}[.,°]'))),
          reason: line,
        );
      }
      // Depths, durations and versions stay.
      expect(
        _clean('dive 18.4 m, 47 min, fw 1.2.3', category: 'import'),
        'dive 18.4 m, 47 min, fw 1.2.3',
      );
    });

    test('a user folder with a space in its name', () {
      expect(
        _clean(
          r'at C:\Users\Anna Mueller\app\x.dart line 3',
          category: 'error',
        ),
        'at [entfernt] line 3',
      );
      expect(
        _clean('at /Users/Anna Mueller/x.dart:12', category: 'error'),
        isNot(contains('Mueller')),
      );
    });
  });

  group('T48.8 what the filter must leave alone (review T48)', () {
    for (final line in [
      'avg 12.345 13.456',
      'temp 21.500 22.250',
      '/home/max failed: code 5',
      'at 10:00:00.123456 read',
      'fw 1.0.1234 ok',
      'took 12.3456s',
      '2026-11-29T10:00:00.000Z start',
    ]) {
      test(line, () {
        final out = _clean(line, category: 'error');
        if (line.startsWith('/home/')) {
          expect(out, '[entfernt] failed: code 5');
        } else {
          expect(out, line);
        }
      });
    }

    test('still removed: pair with letters, decimal minutes, JSON serials', () {
      expect(
        _clean('at 27.812N 33.920E', category: 'import'),
        'at [Ort entfernt]',
      );
      expect(_clean("at 27°48.7'N", category: 'import'), 'at [Ort entfernt]');
      expect(_clean('{"serial":"12345678"}'), '{"serial":"••5678"}');
      expect(_clean('Serial 87654321 ok'), 'Serial ••4321 ok');
    });

    test('colon-prefixed coordinates, short serials and mobile paths', () {
      expect(
        _clean('lat:27.8123 lon:-15.4321', category: 'import'),
        'lat:[Ort entfernt] lon:[Ort entfernt]',
      );
      expect(
        _clean('{"lat":27.8123,"lon":33.9201}', category: 'import'),
        '{"lat":[Ort entfernt],"lon":[Ort entfernt]}',
      );
      expect(
        _clean('gps:27.812, 33.920', category: 'import'),
        'gps:[Ort entfernt]',
      );
      // 4-digit serials must not leak in full.
      expect(_clean('serial=1234'), 'serial=••');
      expect(_clean('device_serial=12345678'), 'device_serial=••5678');
      expect(_clean('S/N: 12345678'), 'S/N: ••5678');
      // Mobile storage paths.
      expect(
        _clean(
          'open /storage/emulated/0/Download/Max_Mustermann.fit',
          category: 'error',
        ),
        'open [entfernt]',
      );
      expect(
        _clean(
          'open /private/var/mobile/Containers/Data/dive.fit',
          category: 'error',
        ),
        'open [entfernt]',
      );
    });
  });
}
