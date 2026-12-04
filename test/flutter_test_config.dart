// Every test runs on a German phone unless it says otherwise (ADR 0009):
// the existing tests check the German texts. T74 tests set their own
// device languages with `tester.platformDispatcher.localesTestValue`.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  // Date names of all languages, as the app's localization delegates load
  // them; pure Dart tests of formats need them too.
  await initializeDateFormatting();
  setUp(() {
    binding.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    binding.platformDispatcher.localeTestValue = const Locale('de', 'DE');
  });
  tearDown(binding.platformDispatcher.clearAllTestValues);
  await testMain();
}
