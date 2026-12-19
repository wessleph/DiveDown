import 'package:divedown/app/providers.dart';
import 'package:divedown/app/theme.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/features/import/import_preview.dart';
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_app.dart';

void main() {
  testWidgets(
    'applies batch partners and default equipment to imported dives',
    (tester) async {
      final db = newTestDatabase();
      addTearDown(db.close);
      final diver = await DriftDiverRepository(db)
          .create(const Diver(name: 'Anna'));
      await DriftAppSettings(db).setActiveDiverId(diver.id!);
      final equipmentRepo = DriftEquipmentRepository(db);
      final suit = await equipmentRepo.save(
        Equipment(
          diverId: diver.id!,
          kind: EquipmentKind.suit,
          name: '5mm Neopren',
          isDefault: true,
        ),
      );
      final diveRepo = DriftDiveRepository(db);
      final service = ImportService(diveRepo);

      final incoming = [
        ImportedDive(
          source: DiveSource.diveComputer,
          sourceId: 'dc-1',
          start: DateTime.utc(2026, 8, 10, 9, 0),
          durationS: 2400,
          maxDepthM: 18,
        ),
        ImportedDive(
          source: DiveSource.diveComputer,
          sourceId: 'dc-2',
          start: DateTime.utc(2026, 8, 10, 12, 0),
          durationS: 2100,
          maxDepthM: 16,
        ),
      ];
      final checks = await service.preview(diver.id!, incoming);

      final router = GoRouter(
        initialLocation: '/preview',
        routes: [
          GoRoute(
            path: '/preview',
            builder: (context, state) => Scaffold(
              body: ImportPreview(
                source: 'Test',
                dives: incoming,
                checks: checks,
                onSave: (selected, confirmed, dives) async {
                  final chosen = [for (final i in selected) dives[i]];
                  final res = await service.importDives(diver.id!, chosen);
                  return savedIdsOrThrow(res);
                },
              ),
            ),
          ),
          GoRoute(
            path: '/logbook',
            builder: (context, state) => const Scaffold(body: Text('LOGBOOK')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp.router(
            theme: buildLightTheme(),
            routerConfig: router,
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assign batch partner.
      await tester.tap(find.text('Tauchpartner für Ausgewählte'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Marco');
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();
      expect(find.text('Tauchpartner für Ausgewählte (1)'), findsOneWidget);

      // Assign default equipment.
      await tester.tap(find.text('Ausrüstung für Ausgewählte'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Standard-Ausrüstung wählen'));
      await tester.pump();
      await tester.tap(find.text('Übernehmen'));
      await tester.pumpAndSettle();
      expect(find.text('Ausrüstung für Ausgewählte (1)'), findsOneWidget);

      // Import both dives.
      await tester.tap(find.text('2 Tauchgänge importieren'));
      await tester.pumpAndSettle();

      final saved = await diveRepo.listForDiver(diver.id!);
      expect(saved, hasLength(2));
      for (final d in saved) {
        final full = (await diveRepo.findById(d.id!))!;
        expect(full.partners?.map((p) => p.name), ['Marco']);
        final eq = await equipmentRepo.forDive(d.id!);
        expect(eq.map((e) => e.id), [suit.id]);
      }
    },
  );
}
