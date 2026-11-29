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

/// Lines of [text] between the first line matching [start] and the next
/// line that is only `}` at the indent of [start].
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
        _after(jni, 'env->CallObjectMethod(', 4),
        contains('clear_jni_exception(env, "getAccessCode")'),
      );
      expect(
        _after(jni, 'env->CallVoidMethod(ctx->ioHandler, method, jAddress', 4),
        contains('clear_jni_exception(env, "setAccessCode")'),
      );
    });

    test('AccessCodeStore catches Keystore errors', () {
      final store = _read(_accessCodes);
      expect(store, contains('catch (e: GeneralSecurityException)'));
      expect(store, contains('catch (e: ProviderException)'));
    });
  });
}
