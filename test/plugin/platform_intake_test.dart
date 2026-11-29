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
}
