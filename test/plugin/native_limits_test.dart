// T47.9: limits already in native code, before a broken or manipulated
// dive computer can fill the memory (security.md D, G1; review K7).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _download =
    'packages/libdivecomputer_plugin/macos/Classes/libdc_download.c';
const _health = 'ios/Runner/HealthDiveChannel.swift';

String _read(String path) => File(path).readAsStringSync();

/// The body of the C function [name] (up to the first line that is `}`).
String _function(String text, String name) {
  final start = text.indexOf(RegExp('static \\w+ \\*?$name\\('));
  expect(start, isNot(-1), reason: 'no function $name');
  final end = text.indexOf('\n}\n', start);
  return text.substring(start, end);
}

void main() {
  test('T47.9 libdc_download.c: at most 100,000 samples and 2,000 dives', () {
    final c = _read(_download);
    expect(c, contains('#define DIVEDOWN_MAX_SAMPLES 100000'));
    expect(c, contains('#define DIVEDOWN_MAX_DIVES 2000'));
    expect(
      _function(c, 'push_sample'),
      // One more than allowed, so the Dart check rejects the dive instead
      // of keeping a cut profile (review T47, Wichtig 1).
      contains('dive->sample_count > DIVEDOWN_MAX_SAMPLES'),
    );
    expect(
      _function(c, 'dive_callback'),
      contains('state->dive_count >= DIVEDOWN_MAX_DIVES'),
    );
  });

  test('T47.9 Apple Health: at most 2,000 workouts per search', () {
    final swift = _read(_health);
    expect(swift, isNot(contains('HKObjectQueryNoLimit')));
    expect(swift, contains('static let maxWorkouts = 2000'));
  });
}
