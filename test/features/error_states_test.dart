// T49.6, T49.7: pages that had no way out after an error (review W12,
// ui-spec §4).
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/logbook/profile_fullscreen_screen.dart';
import 'package:divedown/features/settings/diagnostics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

class _UnreadableLog extends MemoryDiagnosticLog {
  @override
  Future<List<String>> lines() async => throw StateError('io');
}

void main() {
  testWidgets('T49.6 full-screen profile of a gone dive: text and ✕', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);
    await pumpTestApp(tester, db: db, location: LogbookScreen.path);
    router(tester).push(ProfileFullscreenScreen.pathFor('gone'));
    await tester.pumpAndSettle();

    expect(find.text('Diesen Tauchgang gibt es nicht mehr.'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(currentLocation(tester), isNot(contains('/profile')));
  });

  testWidgets('T49.7 diagnostic log that cannot be read: said so', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);
    await pumpTestApp(
      tester,
      db: db,
      location: DiagnosticsScreen.path,
      diagnosticLog: _UnreadableLog(),
    );

    expect(
      find.text('Das Protokoll konnte nicht gelesen werden.'),
      findsOneWidget,
    );
  });
}
