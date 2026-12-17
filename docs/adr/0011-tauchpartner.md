# ADR 0011: Tauchpartner (Schema v4)

- Status: **angenommen** (2026-12-17)
- Datum: 2026-12-17
- Bezug: ADR 0004 (Datenmodell), ADR 0007 (Ausrüstung, gleicher Aufbau), `ui-spec.md` §5.3, §5.4, §5.11, §5.15, `security.md` G4, G7, §3, T78

## Kontext
Der Nutzer möchte zu jedem Tauchgang eintragen, mit wem er getaucht ist, und Personen als **Guide oder Buddy** anlegen.

## Entscheidung (mit dem Nutzer, 2026-12-17)
- **Eigene Tabellen**, Schema v4: `partners` mit `SyncColumns`, `diver_id`, `name` (1–60 Zeichen), `role` (Text `buddy` oder `guide`) und `dive_partners` (`dive_id`, `partner_id`, Schlüssel aus beiden, `ON DELETE CASCADE` am Tauchgang).
- **Die Rolle gehört zur Person**, nicht zum Tauchgang. Ändert man sie, gilt das auch für bisherige Tauchgänge. Unbekannte Werte gelten als Buddy.
- **Nur Name und Rolle.** Keine Kontaktdaten, kein Zugriff auf die Kontakte des Handys: Es sind Daten anderer Personen.
- **Ein Name nur einmal** pro Taucher, ohne Groß-/Kleinschreibung und Leerzeichen am Rand, egal in welcher Rolle. Verglichen wird in Dart, weil SQLite nur ASCII kennt.
- **Löschen** ist Soft Delete wie bei der Ausrüstung. Legt man den Namen neu an, lebt der alte Eintrag mit der neu gewählten Rolle wieder auf.
- **Umbenennen auf den Namen einer gelöschten Person** führt beide zusammen (Review T78 N1): Deren Tauchgänge gehören danach zur umbenannten Person. Das lässt sich nicht rückgängig machen.
- **Neue Personen** entstehen erst beim Speichern des Tauchgangs, in derselben Transaktion. `Dive.partners` trägt die Personen selbst, ohne ID heißt neu. `null` lässt die Verknüpfungen stehen (Ersetzen durch einen Import).
- **Migration v3 → v4:** nur diese zwei Tabellen anlegen, mit Test aus einer echten v3-Datei.
- **Datenschutz:** Namen stehen nie im Diagnose-Protokoll und nie auf dem Teilen-Bild. Sie liegen nur lokal und in der Sicherung.

## Verworfen
- **Freitext am Tauchgang:** kein gemeinsames Umbenennen, Zählen geht bei Tippfehlern schief.
- **Rolle pro Tauchgang:** genauer, aber ein zusätzlicher Schritt bei jedem Tauchgang. Der Nutzer will Personen einmal anlegen.

## Folgen
- App-Versionen bis 1.1 lehnen Sicherungen mit Schema v4 ab (T11.4).
- T77 (Arbeitsdruck der Flasche, ADR 0010) bekommt Schema **v5**.
- Die Datenschutzerklärung nennt Tauchpartner ab Version 1.2.
