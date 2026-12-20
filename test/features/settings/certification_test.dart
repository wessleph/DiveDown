import 'dart:convert';
import 'dart:typed_data';

import 'package:divedown/app/providers.dart';
import 'package:divedown/domain/certification/certification.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

// Valid 1x1 transparent PNG.
final _tinyPng = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  ),
);

void main() {
  testWidgets('add, view card image, edit and delete a certification', (
    tester,
  ) async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await seedActiveDiver(db);

    await pumpTestApp(
      tester,
      db: db,
      overrides: [
        certificationCardPhotoLoaderProvider.overrideWithValue(
          () async => CardPhoto(_tinyPng),
        ),
      ],
    );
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
    await tester.scrollUntilVisible(
      find.text('Kartenbild wählen'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Kartenbild wählen'));
    await tester.pumpAndSettle();
    expect(find.text('Bild ändern'), findsOneWidget);

    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('PADI · AOWD'), findsOneWidget);
    expect(find.text('#987654'), findsOneWidget);

    // Open fullscreen card viewer directly from settings.
    await tester.ensureVisible(find.byTooltip('Karte im Vollbild zeigen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Karte im Vollbild zeigen'));
    await tester.pumpAndSettle();
    expect(find.text('PADI · AOWD'), findsOneWidget);
    expect(find.text('#987654'), findsOneWidget);
    expect(find.text('Mit zwei Fingern zoomen'), findsOneWidget);

    // Jump from viewer to edit, remove image, and delete certification.
    await tester.tap(find.byTooltip('Bearbeiten'));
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
