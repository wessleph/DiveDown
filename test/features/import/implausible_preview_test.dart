// T53.3, T53.4: the import preview tells about removed values and never
// shows „Gleiche Kennung …“ for a similar dive (review W13.6, ui-spec §5.9).
import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/domain/import/import_service.dart';
import 'package:divedown/domain/import/imported_dive.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_file_import.dart';
import '../../support/test_app.dart';

/// [fitDive] of Nov [day]; [dirty] adds an 80 °C sample.
ImportedDive _dive(int day, {bool dirty = false}) {
  final d = fitDive(day);
  return ImportedDive(
    source: d.source,
    sourceId: d.sourceId,
    start: d.start,
    durationS: d.durationS,
    maxDepthM: d.maxDepthM,
    samples: [
      ...d.samples,
      if (dirty) const DiveSample(timeS: 2000, depthM: 8, temperatureC: 80),
    ]..sort((a, b) => a.timeS.compareTo(b.timeS)),
  );
}

Future<void> _open(
  WidgetTester tester,
  List<ImportedDive> dives, {
  List<Override> overrides = const [],
  Future<void> Function(AppDatabase db, Diver diver)? before,
}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final anna = await seedActiveDiver(db);
  await before?.call(db, anna);
  final source = FakeFileDiveSource()..result = FileDives(dives);
  await pumpTestApp(
    tester,
    db: db,
    size: const Size(400, 2000),
    location: ImportScreen.path,
    overrides: [
      importFilePickerProvider.overrideWithValue(FakeFilePicker()),
      sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
      fileDiveSourceProvider.overrideWithValue(source),
      ...overrides,
    ],
  );
  await tester.tap(find.text('FIT-Datei'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Answers every preview with a similar dive that is no longer there.
class _GoneMatch extends ImportService {
  _GoneMatch(super.dives);

  @override
  Future<List<ImportResult>> preview(
    String diverId,
    List<ImportedDive> dives,
  ) async => [
    for (final d in dives) NeedsConfirmation(d, ConfirmReason.similar, 'gone'),
  ];
}

void main() {
  group('T53.3 info line about removed values', () {
    testWidgets('two of three dives', (tester) async {
      await _open(tester, [
        _dive(14, dirty: true),
        _dive(15, dirty: true),
        _dive(16),
      ]);

      expect(
        find.text('Bei 2 Tauchgängen wurden unplausible Messwerte entfernt.'),
        findsOneWidget,
      );
    });

    testWidgets('one dive', (tester) async {
      await _open(tester, [_dive(14, dirty: true), _dive(15)]);

      expect(
        find.text('Bei 1 Tauchgang wurden unplausible Messwerte entfernt.'),
        findsOneWidget,
      );
    });

    testWidgets('none: no line', (tester) async {
      await _open(tester, [_dive(14), _dive(15)]);

      expect(find.textContaining('unplausible Messwerte'), findsNothing);
    });

    testWidgets('an exact duplicate does not count', (tester) async {
      await _open(
        tester,
        [_dive(14, dirty: true)],
        before: (db, anna) async {
          await seedDive(db, fitDive(14).toDive(diverId: anna.id!));
        },
      );

      expect(find.text('Bereits im Logbuch'), findsOneWidget);
      expect(find.textContaining('unplausible Messwerte'), findsNothing);
    });
  });

  testWidgets('T53.4 similar dive not (yet) loaded: never „Gleiche '
      'Kennung …“', (tester) async {
    await _open(
      tester,
      [_dive(14)],
      overrides: [
        importServiceProvider.overrideWith(
          (ref) => _GoneMatch(ref.watch(diveRepositoryProvider)),
        ),
      ],
    );

    expect(find.text('Gleiche Kennung, aber abweichende Daten'), findsNothing);
    expect(find.text('Ähnlicher Tauchgang vorhanden'), findsOneWidget);
  });
}
