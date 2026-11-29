// T46.2-T46.4: what the native side of the plugin logs in a release build
// (security.md A4: system logs only in debug builds; A5; review K1, K2).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _plugin = 'packages/libdivecomputer_plugin';
const _swiftLogger = '$_plugin/darwin/Sources/LibDCDarwin/NativeLogger.swift';
const _jni = '$_plugin/android/src/main/cpp/libdc_jni.cpp';
const _cmake = '$_plugin/android/src/main/cpp/CMakeLists.txt';
const _accessCodes =
    '$_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/'
    'AccessCodeStore.kt';

String _read(String path) => File(path).readAsStringSync();

/// [lines] lines of [text] from the first line containing [start].
String _after(String text, Pattern start, int lines) {
  final all = text.split('\n');
  final i = all.indexWhere((l) => l.contains(start));
  expect(i, isNot(-1), reason: 'no line with $start');
  return all.skip(i).take(lines).join('\n');
}

void main() {
  test('T46.2 iOS: the system console only in debug builds (K1)', () {
    final text = _read(_swiftLogger);
    final printAt = text.indexOf('print(');
    expect(printAt, isNot(-1));
    final before = text.substring(0, printAt);
    final opened = '#if DEBUG'.allMatches(before).length;
    final closed = '#endif'.allMatches(before).length;
    expect(opened, closed + 1, reason: 'print(...) must sit inside #if DEBUG');
  });

  test('T46.3 Android: no logcat from libdc_jni in release (K2)', () {
    final jni = _read(_jni);
    // Every call goes through the macro; only its definition names the
    // Android function.
    final direct = '__android_log_print('.allMatches(jni).length;
    expect(direct, 1, reason: 'only the LOGCAT macro may call it');
    expect(jni, contains('#ifdef DIVEDOWN_NO_LOGCAT'));
    expect(jni, contains('#define LOGCAT(...) ((void)0)'));
    // ExceptionDescribe prints the Java stack to logcat (review T46, W4).
    expect(
      'env->ExceptionDescribe();'.allMatches(jni).length,
      0,
      reason: 'use DESCRIBE_EXCEPTION, empty in release',
    );
    expect(jni, contains('#define DESCRIBE_EXCEPTION(env) ((void)0)'));
    expect(
      _read(_cmake),
      contains(
        r'target_compile_definitions(libdc_jni PRIVATE '
        r'$<$<NOT:$<CONFIG:Debug>>:DIVEDOWN_NO_LOGCAT>)',
      ),
    );
  });

  group('T46.4 a Keystore error does not crash the app (K2)', () {
    test('libdc_jni clears the Java exception of both access code calls', () {
      final jni = _read(_jni);
      expect(
        _after(jni, '(jbyteArray)env->CallObjectMethod(', 5),
        contains('clear_jni_exception(env, "getAccessCode")'),
      );
      expect(
        _after(jni, 'env->CallVoidMethod(ctx->ioHandler, method, jAddress', 4),
        contains('clear_jni_exception(env, "setAccessCode")'),
      );
      // Storing the PIN is optional: a failure must not end the download
      // (review T46, W5).
      expect(
        _after(jni, 'clear_jni_exception(env, "setAccessCode")', 4),
        isNot(contains('LIBDC_STATUS_IO')),
      );
    });

    test('AccessCodeStore catches Keystore errors', () {
      final store = _read(_accessCodes);
      expect(store, contains('catch (e: GeneralSecurityException)'));
      expect(store, contains('catch (e: ProviderException)'));
    });
  });
}
