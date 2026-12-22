import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// App with an active diver, so it starts in the logbook.
Future<void> pumpApp(
  WidgetTester tester, {
  Size size = const Size(400, 800),
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  await seedActiveDiver(db);
  await pumpTestApp(tester, db: db, size: size);
}

void main() {
  testWidgets('starts in the logbook with German navigation (ui-spec §2)', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Logbuch'), findsWidgets);
    Finder inNav(String text) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(text),
    );
    expect(inNav('Logbuch'), findsOneWidget);
    expect(inNav('Statistik'), findsOneWidget);
    expect(inNav('Profil'), findsOneWidget);
    // Behind „+“ and the gear since T80.
    expect(inNav('Importieren'), findsNothing);
    expect(inNav('Einstellungen'), findsNothing);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('switches tabs from the navigation bar', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    expect(find.widgetWithText(AppBar, 'Profil'), findsOneWidget);

    await tester.tap(find.text('Statistik'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      1,
    );
    expect(find.widgetWithText(AppBar, 'Statistik'), findsOneWidget);
  });

  testWidgets('uses a side rail on tablets, >= 840 dp (ui-spec §8)', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1000, 800));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('T74.4 a German phone gets German (ADR 0009)', (tester) async {
    await pumpApp(tester);

    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('de'));
  });

  testWidgets('meets tap target and contrast guidelines (ui-spec §7)', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    handle.dispose();
  });
}
