// T74.3-T74.5, T74.8, T74.10, T74.13, T74.14: the app in English and
// Spanish (ADR 0009, ui-spec §3, §5.11, §9).
import 'dart:typed_data';

import 'package:divedown/app/providers.dart';
import 'package:divedown/app/startup_gate.dart';
import 'package:divedown/data/backup/logbook_backup.dart';
import 'package:divedown/data/local/database.dart';
import 'package:divedown/data/local/drift_app_settings.dart';
import 'package:divedown/data/local/drift_dive_repository.dart';
import 'package:divedown/domain/dive/dive.dart';
import 'package:divedown/domain/feedback/feedback_mail.dart';
import 'package:divedown/domain/settings/app_settings.dart';
import 'package:divedown/features/logbook/dive_detail_screen.dart';
import 'package:divedown/features/logbook/logbook_screen.dart';
import 'package:divedown/features/onboarding/tour_screen.dart';
import 'package:divedown/features/settings/settings_screen.dart';
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_app.dart';

/// The phone's language list.
void _phone(WidgetTester tester, List<Locale> locales) {
  tester.platformDispatcher.localesTestValue = locales;
  tester.platformDispatcher.localeTestValue = locales.first;
}

AppLocalizations _l10n(String language) =>
    lookupAppLocalizations(Locale(language));

Locale _appLocale(WidgetTester tester) =>
    Localizations.localeOf(tester.element(find.byType(Scaffold).first));

Finder _field(String label) => find.byWidgetPredicate(
  (w) =>
      w is TextField && (w.decoration?.labelText?.startsWith(label) ?? false),
  description: 'TextField „$label“',
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

const _appInfo = AppInfo(
  version: '1.0.0',
  build: '1',
  libdivecomputer: '0.10.0',
);

class _FakeMailer implements FeedbackMailer {
  final mails = <FeedbackMail>[];

  @override
  Future<MailResult> compose(FeedbackMail mail) async {
    mails.add(mail);
    return MailResult.opened;
  }
}

class _FakeBackup implements BackupActions {
  @override
  Future<BackupFile> create({
    String fileNamePrefix = 'DiveDown-Sicherung',
  }) async => BackupFile(
    '$fileNamePrefix-2026-11-22.divedown',
    Uint8List.fromList([1, 2, 3]),
  );

  @override
  BackupCheck inspect(Uint8List bytes) => throw UnimplementedError();

  @override
  Future<RestoreResult> restore(Uint8List bytes) => throw UnimplementedError();
}

Future<AppDatabase> _db() async {
  final db = newTestDatabase();
  addTearDown(db.close);
  await seedActiveDiver(db);
  return db;
}

/// Database with the example dive: 18,4 m on 14.11.2026.
Future<(AppDatabase, Dive)> _dbWithDive() async {
  final db = newTestDatabase();
  addTearDown(db.close);
  final diver = await seedActiveDiver(db);
  return (db, await seedDive(db, exampleDive(diver.id!)));
}

void main() {
  group('T74.3 setting „Sprache“', () {
    testWidgets('English on a German phone, kept after a restart, back', (
      tester,
    ) async {
      final db = await _db();
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(400, 2200),
        location: SettingsScreen.path,
      );

      expect(find.text('Wie Gerät'), findsOneWidget);
      await _tap(tester, find.text('Sprache'));
      Finder option(String name) =>
          find.descendant(of: find.byType(Dialog), matching: find.text(name));
      expect(option('Wie Gerät'), findsOneWidget);
      expect(option('Deutsch'), findsOneWidget);
      expect(option('English'), findsOneWidget);
      expect(option('Español'), findsOneWidget);
      await _tap(tester, find.text('English'));

      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);

      // Restart: a new app on the same database.
      await tester.pumpWidget(const SizedBox());
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(400, 2200),
        location: SettingsScreen.path,
      );
      expect(find.widgetWithText(AppBar, 'Settings'), findsOneWidget);

      await _tap(tester, find.text('Language'));
      await _tap(tester, find.text('Same as device'));
      expect(find.widgetWithText(AppBar, 'Einstellungen'), findsOneWidget);
    });

    testWidgets('Spanish names itself, the row shows the choice', (
      tester,
    ) async {
      final db = await _db();
      await pumpTestApp(
        tester,
        db: db,
        size: const Size(400, 2200),
        location: SettingsScreen.path,
      );
      await _tap(tester, find.text('Sprache'));
      await _tap(tester, find.text('Español'));

      expect(find.widgetWithText(AppBar, 'Ajustes'), findsOneWidget);
      expect(find.text('Idioma'), findsOneWidget);
      expect(find.text('Español'), findsOneWidget);
    });
  });

  group('T74.3 start and phone change (review T74)', () {
    testWidgets('a stored „Deutsch“ wins on an English phone from the start', (
      tester,
    ) async {
      _phone(tester, const [Locale('en', 'US')]);
      final db = await _db();
      await DriftAppSettings(db).setAppLanguage(AppLanguage.de);
      await pumpTestApp(tester, db: db);

      expect(_appLocale(tester), const Locale('de'));
      expect(find.text('Logbuch'), findsWidgets);
    });

    testWidgets('„Wie Gerät“ follows a phone change while running', (
      tester,
    ) async {
      _phone(tester, const [Locale('de', 'DE')]);
      await pumpTestApp(tester, db: await _db());
      expect(find.text('Logbuch'), findsWidgets);

      _phone(tester, const [Locale('es', 'ES')]);
      await tester.pumpAndSettle();
      expect(_appLocale(tester), const Locale('es'));
      expect(find.text('Bitácora'), findsWidgets);
    });
  });

  group('T74.4 language of the phone', () {
    for (final (phone, logbook, app) in [
      (const Locale('en', 'US'), 'Logbook', const Locale('en')),
      (const Locale('es', 'ES'), 'Bitácora', const Locale('es')),
      (const Locale('fr', 'FR'), 'Logbook', const Locale('en')),
      (const Locale('de', 'DE'), 'Logbuch', const Locale('de')),
    ]) {
      testWidgets('$phone: navigation „$logbook“', (tester) async {
        _phone(tester, [phone]);
        await pumpTestApp(tester, db: await _db());

        expect(_appLocale(tester), app);
        expect(find.text(logbook), findsWidgets);
      });
    }

    testWidgets('Welcome and tour in Spanish', (tester) async {
      _phone(tester, const [Locale('es', 'MX')]);
      final db = newTestDatabase();
      addTearDown(db.close);
      await pumpTestApp(tester, db: db);
      final es = _l10n('es');
      expect(find.text(es.welcomeTitle), findsOneWidget);

      await seedActiveDiver(db);
      await tester.pumpWidget(const SizedBox());
      await pumpTestApp(tester, db: db, location: TourScreen.path);
      expect(find.text(es.tourAddTitle), findsOneWidget);
      expect(find.text(_l10n('de').tourAddTitle), findsNothing);
    });
  });

  group('T74.5 dates and numbers', () {
    testWidgets('English: „14 Nov 2026“, „18.4“', (tester) async {
      _phone(tester, const [Locale('en', 'GB')]);
      final (db, dive) = await _dbWithDive();
      await pumpTestApp(tester, db: db, location: LogbookScreen.path);

      expect(find.textContaining('14 Nov 2026'), findsWidgets);
      expect(find.textContaining('18.4'), findsWidgets);
      expect(find.textContaining('18,4'), findsNothing);
      expect(find.textContaining('14.11.2026'), findsNothing);

      router(tester).go(DiveDetailScreen.pathFor(dive.id!));
      await tester.pumpAndSettle();
      expect(find.textContaining('14 Nov 2026'), findsWidgets);
      expect(find.textContaining('18.4'), findsWidgets);
      expect(find.textContaining('18,4'), findsNothing);
      // T74.6: no German gas name.
      expect(find.textContaining('Luft'), findsNothing);
    });

    testWidgets('Spanish: „14/11/2026“, „18,4“', (tester) async {
      _phone(tester, const [Locale('es', 'ES')]);
      final (db, _) = await _dbWithDive();
      await pumpTestApp(tester, db: db, location: LogbookScreen.path);

      expect(find.textContaining('14/11/2026'), findsWidgets);
      expect(find.textContaining('18,4'), findsWidgets);
      expect(find.textContaining('14.11.2026'), findsNothing);
    });
  });

  group('T74.8 feedback mail subject', () {
    for (final (language, bug, idea) in [
      ('en', 'DiveDown: Bug report', 'DiveDown: Suggestion'),
      ('es', 'DiveDown: Error', 'DiveDown: Sugerencia'),
    ]) {
      testWidgets('$language: „$bug“, „$idea“, device data unchanged', (
        tester,
      ) async {
        _phone(tester, [Locale(language)]);
        final mailer = _FakeMailer();
        await pumpTestApp(
          tester,
          db: await _db(),
          size: const Size(400, 2200),
          location: SettingsScreen.path,
          diagnosticLog: MemoryDiagnosticLog(['INFO ble connected']),
          overrides: [
            appInfoProvider.overrideWith((ref) async => _appInfo),
            feedbackMailerProvider.overrideWithValue(mailer),
          ],
        );
        final l10n = _l10n(language);

        await _tap(tester, find.text(l10n.feedbackBugEntry));
        await tester.enterText(_field(l10n.feedbackBugField), 'Crash.');
        await _tap(tester, find.text(l10n.feedbackPrepare));
        final mail = mailer.mails.single;
        expect(mail.subject, bug);
        expect(mail.body, startsWith('Crash.\n\n--\nDiveDown 1.0.0 (Build 1)'));
        expect(
          mail.attachment?.name,
          matches(
            RegExp(
              '^DiveDown-${language == 'en' ? 'Diagnostics' : 'Diagnostico'}'
              r'-\d{4}-\d{2}-\d{2}\.txt$',
            ),
          ),
        );

        router(tester).go(SettingsScreen.path);
        await tester.pumpAndSettle();
        await _tap(tester, find.text(l10n.feedbackIdeaEntry));
        await tester.enterText(_field(l10n.feedbackIdeaField), 'Idea.');
        await _tap(tester, find.text(l10n.feedbackPrepare));
        expect(mailer.mails.last.subject, idea);
      });
    }
  });

  group('T74.10 file names', () {
    for (final (language, backup, diagnostics) in [
      ('en', 'DiveDown-Backup', 'DiveDown-Diagnostics'),
      ('es', 'DiveDown-Copia', 'DiveDown-Diagnostico'),
    ]) {
      testWidgets('$language: $backup, $diagnostics', (tester) async {
        _phone(tester, [Locale(language)]);
        final shared = <String>[];
        await pumpTestApp(
          tester,
          db: await _db(),
          size: const Size(400, 2200),
          location: SettingsScreen.path,
          diagnosticLog: MemoryDiagnosticLog(['INFO ble connected']),
          overrides: [
            appInfoProvider.overrideWith((ref) async => _appInfo),
            backupActionsProvider.overrideWithValue(_FakeBackup()),
            shareFileProvider.overrideWithValue((name, bytes) async {
              shared.add(name);
              return true;
            }),
          ],
        );
        final l10n = _l10n(language);

        await _tap(tester, find.text(l10n.backupEntry));
        await _tap(tester, find.text(l10n.backupCreate));
        expect(shared.single, '$backup-2026-11-22.divedown');

        router(tester).go(SettingsScreen.path);
        await tester.pumpAndSettle();
        await _tap(tester, find.text(l10n.diagnosticsTitle));
        await _tap(
          tester,
          find.widgetWithText(FilledButton, l10n.diagnosticsShare),
        );
        expect(
          shared.last,
          matches(
            RegExp(
              '^$diagnostics'
              r'-\d{4}-\d{2}-\d{2}\.txt$',
            ),
          ),
        );
      });
    }
  });

  testWidgets('T74.13 the start error follows the phone: Spanish', (
    tester,
  ) async {
    _phone(tester, const [Locale('es', 'ES')]);
    await tester.pumpWidget(
      AppStartupGate(openDatabase: () async => throw Exception('disk')),
    );
    await tester.pumpAndSettle();

    final es = _l10n('es');
    expect(find.text(es.startupError), findsOneWidget);
    expect(find.text(es.retry), findsOneWidget);
  });

  testWidgets('T74.14 English form: shows and takes „18.4“', (tester) async {
    _phone(tester, const [Locale('en', 'US')]);
    final (db, dive) = await _dbWithDive();
    await pumpTestApp(
      tester,
      db: db,
      size: const Size(400, 2400),
      location: '${DiveDetailScreen.pathFor(dive.id!)}/edit',
    );
    final en = _l10n('en');
    final depth = _field(en.fieldMaxDepth);

    expect(tester.widget<TextField>(depth).controller!.text, '18.4');
    await tester.enterText(depth, '20.5');
    await _tap(tester, find.text(en.save));

    final saved = await DriftDiveRepository(db).findById(dive.id!);
    expect(saved!.maxDepthM, 20.5);
  });
}
