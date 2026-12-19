import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets('add, edit and delete a diving certification in settings', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);

    await pumpTestApp(tester, db: db);
    await tester.tap(find.text('Einstellungen'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Tauchschein hinzufügen'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Tauchschein hinzufügen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('PADI'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'Stufe / Bezeichnung (z. B. AOWD)'),
      'AOWD',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nummer (optional)'),
      '987654',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('PADI · AOWD'), findsOneWidget);
    expect(find.text('#987654'), findsOneWidget);

    // Edit & delete.
    await tester.ensureVisible(find.text('PADI · AOWD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('PADI · AOWD'));
    await tester.pumpAndSettle();
    expect(find.text('Tauchschein bearbeiten'), findsOneWidget);

    await tester.tap(find.byTooltip('Löschen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(find.text('PADI · AOWD'), findsNothing);
    expect(find.text('Noch keine Tauchscheine eingetragen.'), findsOneWidget);
    expect(currentLocation(tester), SettingsScreen.path);
  });
}
