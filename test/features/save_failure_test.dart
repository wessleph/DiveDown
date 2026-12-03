// T46.9, T46.10: a write that fails does not lock the page (ui-spec §4,
// review K10). Unexpected error: dialog with „Logs an Entwickler senden“;
// full storage: the §4 dialog. The input stays, the button works again.
import 'dart:async';
import 'dart:io';

import 'package:divedown/app/providers.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/data/local/drift_equipment_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/dive/dive_repository.dart';
import 'package:divedown/domain/dive/diver.dart';
import 'package:divedown/domain/equipment/equipment.dart';
import 'package:divedown/domain/import/file_import.dart';
import 'package:divedown/features/import/fit_import_screen.dart';
import 'package:divedown/features/import/import_screen.dart';
import 'package:divedown/features/logbook/manual_dive_screen.dart';
import 'package:divedown/features/onboarding/welcome_screen.dart';
import 'package:divedown/features/settings/equipment_edit_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/common.dart';

import '../support/fake_file_import.dart';
import '../support/test_app.dart';

const _failed =
    'Speichern fehlgeschlagen. Deine Eingaben sind noch da. '
    'Versuch es erneut.';
const _full =
    'Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.';

final _diskFull = SqliteException(
  extendedResultCode: 13,
  message: 'database or disk is full',
);

class _FailingDives extends DriftDiveRepository {
  _FailingDives(super.db, this.error);
  final Object error;

  @override
  Future<SaveDiveResult> save(Dive dive) async => throw error;
}

/// Holds every save until [gate] completes.
class _SlowDives extends DriftDiveRepository {
  _SlowDives(super.db);
  final gate = Completer<void>();

  @override
  Future<SaveDiveResult> save(Dive dive) async {
    await gate.future;
    return super.save(dive);
  }
}

/// Saves the first [ok] dives, then the disk is full.
class _FailingAfter extends DriftDiveRepository {
  _FailingAfter(super.db, this.ok);
  int ok;

  @override
  Future<SaveDiveResult> save(Dive dive) async {
    if (ok-- > 0) return super.save(dive);
    throw _diskFull;
  }
}

class _FailingEquipment extends DriftEquipmentRepository {
  _FailingEquipment(super.db, this.error);
  final Object error;

  @override
  Future<Equipment> save(Equipment item) async => throw error;
}

class _FailingDivers extends DriftDiverRepository {
  _FailingDivers(super.db, this.error);
  final Object error;

  @override
  Future<Diver> create(Diver diver) async => throw error;
}

/// The first „Lena ist aktiv“ fails, the second works.
class _FailingOnce extends DriftAppSettings {
  _FailingOnce(super.db);
  var _failed = false;

  @override
  Future<void> setActiveDiverId(String id) async {
    if (_failed) return super.setActiveDiverId(id);
    _failed = true;
    throw const FileSystemException('io');
  }
}

class _ThrowingSource extends FakeFileDiveSource {
  @override
  Future<FileParseResult> parse(bytes) async =>
      throw const FormatException('broken record');
}

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

ButtonStyleButton _button(WidgetTester tester, String text) =>
    tester.widget<ButtonStyleButton>(
      find
          .ancestor(
            of: find.text(text),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first,
    );

Future<AppDatabase> _db({bool diver = true}) async {
  final db = newTestDatabase();
  addTearDown(db.close);
  if (diver) await seedActiveDiver(db);
  return db;
}

/// The dialog shows [text]; after „OK“ the page is still there and its
/// [action] can be tapped again.
Future<void> _expectRecovered(
  WidgetTester tester, {
  required String text,
  required String action,
  required String location,
  bool offersLogs = true,
}) async {
  expect(find.text(text), findsOneWidget);
  expect(
    find.text('Logs an Entwickler senden'),
    offersLogs ? findsOneWidget : findsNothing,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'OK'));
  await tester.pumpAndSettle();
  expect(currentLocation(tester), location);
  expect(_button(tester, action).onPressed, isNotNull);
}

void main() {
  group('T46.9 Manuell eintragen', () {
    for (final (name, error, text, logs) in [
      (
        'unexpected error',
        const FileSystemException('io') as Object,
        _failed,
        true,
      ),
      ('storage full', _diskFull, _full, false),
    ]) {
      testWidgets(name, (tester) async {
        final db = await _db();
        await pumpTestApp(
          tester,
          db: db,
          location: ManualDiveScreen.newPath,
          overrides: [
            diveRepositoryProvider.overrideWithValue(_FailingDives(db, error)),
          ],
        );
        await tester.enterText(_field('Dauer'), '45');
        await tester.enterText(_field('Max. Tiefe'), '18');
        await tester.tap(find.text('Speichern'));
        await tester.pumpAndSettle();

        await _expectRecovered(
          tester,
          text: text,
          action: 'Speichern',
          location: ManualDiveScreen.newPath,
          offersLogs: logs,
        );
        expect(
          tester.widget<TextField>(_field('Dauer')).controller!.text,
          '45',
        );
      });
    }
  });

  testWidgets('T46.9 Ausrüstung hinzufügen', (tester) async {
    final db = await _db();
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 1200),
      location: EquipmentEditScreen.newPath,
      overrides: [
        equipmentRepositoryProvider.overrideWithValue(
          _FailingEquipment(db, const FileSystemException('io')),
        ),
      ],
    );
    await tester.tap(find.byType(DropdownButtonFormField<EquipmentKind>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jacket').last);
    await tester.pumpAndSettle();
    await tester.enterText(_field('Bezeichnung'), 'Hydros Pro');
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    await _expectRecovered(
      tester,
      text: _failed,
      action: 'Speichern',
      location: EquipmentEditScreen.newPath,
    );
  });

  testWidgets('T46.9 Willkommen: „Los geht’s“', (tester) async {
    final db = await _db(diver: false);
    await pumpTestApp(
      tester,
      db: db,
      overrides: [
        diverRepositoryProvider.overrideWithValue(
          _FailingDivers(db, _diskFull),
        ),
      ],
    );
    await tester.enterText(find.byType(TextField), 'Lena');
    await tester.pump();
    await tester.tap(find.text('Los geht’s'));
    await tester.pumpAndSettle();

    await _expectRecovered(
      tester,
      text: _full,
      action: 'Los geht’s',
      location: WelcomeScreen.path,
      offersLogs: false,
    );
  });

  testWidgets(
    'T46.13, T69.19 Willkommen: after a failed step no second diver',
    (tester) async {
      final db = await _db(diver: false);
      final settings = _FailingOnce(db);
      await pumpTestApp(
        tester,
        db: db,
        overrides: [appSettingsProvider.overrideWithValue(settings)],
      );
      await tester.enterText(find.byType(TextField), 'Lena');
      await tester.pump();
      await tester.tap(find.text('Los geht’s'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'OK'));
      await tester.pumpAndSettle();
      // T69.19: no tour before the diver is saved.
      expect(currentLocation(tester), WelcomeScreen.path);

      await tester.tap(find.text('Los geht’s'));
      await tester.pumpAndSettle();

      expect(currentLocation(tester), '/tour');
      expect(await DriftDiverRepository(db).list(), hasLength(1));
    },
  );

  testWidgets('T46.9 Import-Vorschau: nothing saved, the page can be left', (
    tester,
  ) async {
    final db = await _db();
    final picker = FakeFilePicker();
    await pumpTestApp(
      tester,
      db: db,
      location: ImportScreen.path,
      overrides: [
        importFilePickerProvider.overrideWithValue(picker),
        sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
        fileDiveSourceProvider.overrideWithValue(FakeFileDiveSource()),
        diveRepositoryProvider.overrideWithValue(_FailingDives(db, _diskFull)),
      ],
    );
    await tester.tap(find.text('FIT-Datei'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Tauchgang importieren'));
    await tester.pumpAndSettle();

    await _expectRecovered(
      tester,
      text: _full,
      action: '1 Tauchgang importieren',
      location: FitImportScreen.path,
      offersLogs: false,
    );
    // Leaving is allowed again: the page is no longer locked while saving.
    final scope = find.byWidgetPredicate((w) => w is PopScope);
    expect((tester.widget(scope.last) as PopScope).canPop, isTrue);
  });

  testWidgets('T47.8 import: some saved, some not: both are said (W6)', (
    tester,
  ) async {
    final db = await _db();
    final source = FakeFileDiveSource()
      ..result = FileDives([fitDive(14), fitDive(15), fitDive(16)]);
    await pumpTestApp(
      tester,
      db: db,
      location: ImportScreen.path,
      overrides: [
        importFilePickerProvider.overrideWithValue(FakeFilePicker()),
        sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
        fileDiveSourceProvider.overrideWithValue(source),
        diveRepositoryProvider.overrideWithValue(_FailingAfter(db, 1)),
      ],
    );
    await tester.tap(find.text('FIT-Datei'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3 Tauchgänge importieren'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      find.text('1 Tauchgang importiert, 2 konnten nicht gespeichert werden.'),
      findsOneWidget,
    );
  });

  testWidgets('T50.10 while saving, the selection is locked (W13)', (
    tester,
  ) async {
    final db = await _db();
    final slow = _SlowDives(db);
    await pumpTestApp(
      tester,
      db: db,
      location: ImportScreen.path,
      overrides: [
        importFilePickerProvider.overrideWithValue(FakeFilePicker()),
        sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
        fileDiveSourceProvider.overrideWithValue(FakeFileDiveSource()),
        diveRepositoryProvider.overrideWithValue(slow),
      ],
    );
    await tester.tap(find.text('FIT-Datei'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1 Tauchgang importieren'));
    await tester.pump();

    expect(
      tester.widget<Checkbox>(find.byType(Checkbox).first).onChanged,
      isNull,
    );
    slow.gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('T68.11 while saving, rows and „Vergleichen“ are locked', (
    tester,
  ) async {
    final db = await _db();
    final diver = (await DriftDiverRepository(db).list()).single;
    await seedDive(
      db,
      exampleDive(
        diver.id!,
        number: 1,
        source: DiveSource.manual,
        samples: const [],
        start: DateTime.utc(2026, 11, 14, 9),
      ).copyWith(maxDepthM: 18, durationS: 2700),
    );
    final slow = _SlowDives(db);
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 2400),
      location: ImportScreen.path,
      overrides: [
        importFilePickerProvider.overrideWithValue(FakeFilePicker()),
        sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
        fileDiveSourceProvider.overrideWithValue(
          FakeFileDiveSource()..result = FileDives([fitDive(14), fitDive(15)]),
        ),
        diveRepositoryProvider.overrideWithValue(slow),
      ],
    );
    await tester.tap(find.text('FIT-Datei'));
    await tester.pumpAndSettle();
    VoidCallback? compare() => tester
        .widget<ButtonStyleButton>(
          find.ancestor(
            of: find.text('Vergleichen'),
            matching: find.bySubtype<ButtonStyleButton>(),
          ),
        )
        .onPressed;
    bool? on() => tester.widget<Checkbox>(find.byType(Checkbox).first).value;
    expect(compare(), isNotNull);
    expect(on(), isFalse);
    await tester.tap(find.text('1 Tauchgang importieren'));
    await tester.pump();

    expect(compare(), isNull);
    await tester.tap(find.textContaining('14.11.2026').first);
    await tester.pump();
    expect(on(), isFalse);
    slow.gate.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('T46.10 FIT: an unexpected error while reading is shown', (
    tester,
  ) async {
    final db = await _db();
    await pumpTestApp(
      tester,
      db: db,
      location: ImportScreen.path,
      overrides: [
        importFilePickerProvider.overrideWithValue(FakeFilePicker()),
        sharedFilesProvider.overrideWithValue(FakeSharedFiles()),
        fileDiveSourceProvider.overrideWithValue(_ThrowingSource()),
      ],
    );
    await tester.tap(find.text('FIT-Datei'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Diese Datei konnte nicht gelesen werden. Ist es eine FIT-Datei aus '
        'der Suunto- oder Garmin-App?',
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
