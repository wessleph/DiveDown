# ADR 0009: Englisch und Spanisch als App-Sprachen

- Status: **angenommen** (2026-12-04)
- Datum: 2026-12-04
- Bezug: `docs/constitution.md` (Regel 2), ui-spec §3, §5.11, §9, ADR 0005, T74

## Kontext
DiveDown ist seit dem 04.12.2026 öffentlich im App Store. Bisher zeigt die App nur Deutsch (Constitution, Regel 2).
Die Texte stehen schon fast alle in `lib/l10n/app_de.arb` (gen-l10n, `flutter_localizations`). Fest auf Deutsch sind nur
die Sprache selbst (`locale: Locale('de')`), Datums- und Zahlenformate, „Luft“, die Ländernamen der Tauchplatz-Vorschläge,
der Betreff der Feedback-Mail, die Dateinamen von Sicherung und Diagnose und die iOS-Berechtigungstexte in `Info.plist`.

## Entscheidung (mit dem Nutzer, 2026-12-04)
- Sprachen: **Deutsch** (Ausgangssprache, Vorlage `app_de.arb`), **Englisch**, **Spanisch**.
- Die App folgt der **Gerätesprache** (erste unterstützte Sprache in der Liste des Geräts, Region egal: es-MX → Spanisch).
  Spricht das Gerät keine davon, gilt **Englisch**.
- In den Einstellungen gibt es eine Zeile **„Sprache“**: wie Gerät (Standard) · Deutsch · English · Español.
  Die Wahl wird in `app_meta` gemerkt (Schlüssel `app_language`), kein neues Schema.
- Formate kommen aus der Sprache: Datumsmuster und Dezimaltrennzeichen stehen als Einträge in den ARB-Dateien
  (DE `18,4 m`, `14.11.2026`; EN `18.4 m`, `14 Nov 2026`; ES `18,4 m`, `14/11/2026`). Eingaben nehmen Komma und Punkt an.
- Ländernamen: eigene Listen je Sprache, von uns geschrieben (Fakten, kein Datensatz). Namen und Regionen aus dem
  Tauchplatz-Katalog bleiben, wie sie sind.
- iOS: `de.lproj`, `en.lproj`, `es.lproj` mit `InfoPlist.strings` für Bluetooth und Apple Health, `CFBundleLocalizations`
  in `Info.plist`, Sprachen im Xcode-Projekt. Android braucht keine eigenen Texte.
- Unverändert bleiben: Diagnose-Protokoll (technisch, für den Entwickler), technischer Teil der Feedback-Mail,
  Debug-Werkzeug `lib/dev/capture_main.dart`, die Namen der Lizenzeinträge.
- Keine neuen Pakete. Übersetzungen schreibt Claude; Spanisch soll eine Person mit Spanisch als Muttersprache gegenlesen.

## Folgen
- Constitution Regel 2 lautet neu: Oberfläche Deutsch, Englisch, Spanisch; Deutsch ist die Ausgangssprache.
- Jeder neue Text braucht künftig drei Einträge. Ein Test (T74.1) prüft, dass alle drei ARB-Dateien dieselben
  Schlüssel und Platzhalter haben.
- Widget-Tests laufen weiter auf Deutsch (`test/flutter_test_config.dart`).
- App-Store-Eintrag und Screenshots auf Englisch und Spanisch folgen getrennt (T75).
