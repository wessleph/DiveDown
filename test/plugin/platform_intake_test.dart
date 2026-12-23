// T48.1, T48.5: native intake rules that Dart tests cannot run (review W1,
// W10). The Kotlin rules have their own unit tests.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('T48.1 MainActivity reads only content:// URIs (W1)', () {
    final kt = File(
      'android/app/src/main/kotlin/io/github/wessleph/divedown/MainActivity.kt',
    ).readAsStringSync();
    expect(kt, contains('SharedFileIntake.acceptsScheme(uri.scheme)'));
  });

  test('T48.5 iOS scanner knows the Suunto Ocean name too (W10)', () {
    final swift = File(
      'packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/'
      'BleScanner.swift',
    ).readAsStringSync();
    expect(swift, contains('isSuuntoOceanName'));
  });

  test('T81.19 iOS finds the watch again after a dropped first attempt', () {
    // iOS reconnects a paired watch by itself; it stops advertising then, so
    // the second attempt, which only scans, would never see it.
    final swift = File(
      'packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/'
      'DiveComputerHostApiImpl.swift',
    ).readAsStringSync();
    final resolve = swift.substring(
      swift.indexOf('private func attemptResolveIfReady()'),
    );
    final connected = resolve.indexOf('retrieveConnectedPeripherals(');
    expect(connected, isNot(-1));
    expect(connected, lessThan(resolve.indexOf('scanForPeripherals(')));
  });

  test(
    'T81.10 iOS scan also lists a Suunto watch the iPhone already holds',
    () {
      // Connected to the phone with the Suunto app, the watch stops advertising
      // and a scan alone never finds it.
      final swift = File(
        'packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/'
        'BleScanner.swift',
      ).readAsStringSync();
      expect(
        swift.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'retrieveConnectedPeripherals( '
          'withServices: [BleCharacteristicSelector.suuntoServiceUUID])',
        ),
      );
    },
  );
}
