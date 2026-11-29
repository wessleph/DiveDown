// Invented dives for the App Store screenshots (T45). No real people, no real
// logbook. Used by app_store.dart and checked by test/tool/screenshots_test.dart.
import 'package:divedown/data/local/database.dart';

/// What [seedDemoLogbook] wrote.
class DemoLogbook {
  const DemoLogbook({required this.newestDiveId, this.rejected = const []});

  final String newestDiveId;

  /// Dives the plausibility check refused; empty when all is well.
  final List<Object> rejected;
}

/// Writes diver „Lena“ with dives, conditions and equipment into [db].
Future<DemoLogbook> seedDemoLogbook(AppDatabase db) =>
    throw UnimplementedError();
