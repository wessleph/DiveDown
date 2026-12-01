# App-Store-Eintrag (Version 1.0)

Vorlage für App Store Connect → *DiveDown* → *Distribution*. Entscheidung: öffentlich und kostenlos (ADR 0008, Nachtrag 2026-11-29). Hauptsprache **Deutsch**; nur die Hinweise für Apples Prüfung sind auf Englisch.
Längen in Klammern: Grenze von Apple. Felder mit ⚠️ entscheidet der Projektinhaber.

## 1. App-Informationen (gilt für alle Versionen)
| Feld | Wert |
|---|---|
| Name (30) | `DiveDown` (in App Store Connect schon angelegt) |
| Untertitel (30) | `Tauch-Logbuch, ganz offline` (27) |
| Hauptkategorie | **Sport** |
| Zweite Kategorie | *Gesundheit und Fitness* ⚠️ (optional, passt wegen Apple Health) |
| Datenschutz-URL | https://wessleph.github.io/DiveDown/datenschutz/ |
| Inhaltsrechte | *Ja, enthält Inhalte Dritter* (Tauchplatz-Katalog aus OpenStreetMap, ODbL, mit Quellenangabe in der App) und *Ja, ich habe die Rechte* |
| Altersfreigabe | alle Fragen **Nein / Keine** (keine Gewalt, kein Glücksspiel, kein Austausch mit anderen, keine Werbung, kein Webzugang, keine medizinischen Behandlungsinfos) → voraussichtlich **4+**. Das Logbuch zeigt Messwerte, gibt aber keine Ratschläge; deshalb auch bei „Medizinische oder Behandlungsinformationen“ *Nein* |
| Lizenzvertrag | Apples Standard-EULA (ADR 0008) |

## 2. Preis und Verfügbarkeit
| Feld | Wert |
|---|---|
| Preis | **Kostenlos** |
| Länder | ⚠️ alle, oder nur Schweiz, EU, UK (die App ist nur auf Deutsch) |
| EU: Händlerstatus (DSA) | **Kein Händler** (kostenlos, privat, ohne Einnahmen; wie in der Play Console, Roadmap 15). Ändert sich das, werden Adresse, Telefon und E-Mail öffentlich |
| Vorbestellung | aus |

## 3. App-Datenschutz („Nutrition Label“)
**„Keine Daten erfasst“** (*Data Not Collected*). Begründung, nachprüfbar in `docs/datenschutz.md`:
- Kein Server, kein Konto, kein Tracking, keine Analyse- oder Werbe-SDKs.
- Diagnose-Logs, Fehlermeldungen und Vorschläge schickt die Nutzerin selbst per Mail, freiwillig, selten und nicht Teil der Kernfunktion. Apple nimmt solche optionalen Rückmeldungen ausdrücklich von der Angabe aus, wenn klar ist, wer sie bekommt (steht im Mail-Dialog und in der Datenschutzerklärung).
- Sicherung und geteiltes Bild gehen nur dorthin, wohin die Nutzerin sie selbst schickt; ich erhalte nichts.
- Absturzberichte und Zahlen aus App Store Connect sammelt Apple, nicht die App.

Muss neu geprüft werden, sobald Sync über den NAS kommt (Roadmap 12).

## 4. Version 1.0
**Werbetext (170)**, jederzeit ohne neue Prüfung änderbar:
> Dein Logbuch fürs Tauchen: Tauchgänge vom Tauchcomputer, aus FIT-Dateien oder Apple Health holen, Profile ansehen und als Bild teilen. Ohne Konto, ohne Werbung.

(160 Zeichen)

**Beschreibung (4000):**
> DiveDown ist ein Tauch-Logbuch für dich, deine Familie und deine Freunde. Alles bleibt auf deinem iPhone: kein Konto, kein Server, keine Werbung, kein Tracking.
>
> TAUCHGÄNGE ÜBERNEHMEN
> • Per Bluetooth direkt vom Tauchcomputer (getestet mit dem Suunto EON Core)
> • Aus FIT-Dateien, zum Beispiel aus der Suunto-App oder von Garmin
> • Aus Apple Health: Tauchgänge deiner Apple Watch mit Tiefe, Wassertemperatur und Puls
> • Oder von Hand eintragen
> Schon importierte Tauchgänge erkennt DiveDown und lädt nur die neuen.
>
> TAUCHGÄNGE ANSEHEN
> • Profil mit Tiefe, Temperatur, Flaschendruck, Puls und Luftverbrauch
> • Tauchgänge miteinander vergleichen
> • Statistik über alle Tauchgänge
> • Tauchplatz mit Vorschlägen aus einem eingebauten Katalog mit rund 5.400 Plätzen weltweit, auch offline
> • Blei, Sichtweite, Strömung, Notizen, Bewertung und deine Ausrüstung pro Tauchgang
>
> TEILEN UND SICHERN
> • Einen Tauchgang als Bild teilen, auf Wunsch mit einem Foto als Hintergrund, zum Beispiel für eine Instagram-Story. Ort und Kameradaten des Fotos kommen nicht mit.
> • Das ganze Logbuch als Datei sichern und wiederherstellen
>
> DATENSCHUTZ
> DiveDown liest aus Apple Health nur, schreibt nichts hinein, und speichert alles lokal. Daten verlassen dein Gerät nur, wenn du selbst eine Sicherung, ein Bild oder eine Fehlermeldung verschickst.
>
> DiveDown ist ein privates Open-Source-Projekt unter der GPL-3.0. Der Quellcode liegt auf GitHub: https://github.com/wessleph/DiveDown
> Der Tauchplatz-Katalog enthält Daten von OpenStreetMap (ODbL).
>
> DiveDown ersetzt keinen Tauchcomputer und keine Tauchausbildung. Plane deine Tauchgänge nicht mit der App.

**Stichwörter (100 Bytes, ohne Leerzeichen nach dem Komma, keine Marken):**
`Tauchen,Logbuch,Tauchgang,Tauchcomputer,Scuba,Freediving,Tauchprofil,Dive,Tauchplatz,Luftverbrauch`
(98 Bytes; „Name“ und Kategorie zählen ohnehin mit. Keine Markennamen wie Suunto, Garmin, Apple Watch: Apple lehnt das nach Richtlinie 2.3.7 ab.) ⚠️ „Freediving“ nur lassen, wenn Apnoe-Tauchgänge sinnvoll angezeigt werden.

**Neuerungen:** bei 1.0 nicht nötig.

**Support-URL:** ⚠️ Apple verlangt eine Webseite mit Kontakt. Vorschlag: neue Seite `docs/support.md` → https://wessleph.github.io/DiveDown/support/ (Kontakt-Mail aus der Datenschutzerklärung, Hinweis auf „Fehler melden“ in der App, Link auf GitHub-Issues).
**Marketing-URL:** leer oder https://github.com/wessleph/DiveDown

**Copyright:** `2026 Philipp Wessler`

**Screenshots:** nur 6,9 Zoll nötig (1320 × 2868), Apple verkleinert für kleinere iPhones. Quelle: Artefakt `app-store-screenshots` aus `screenshots.yml` (T45), Reihenfolge 01–05. Kein iPad (T44).

**Build:** der aktuelle aus TestFlight (Stand 2026-12-01: Build 192 aus `39dc248`).

## 5. Hinweise für Apples Prüfung (App Review Information, Englisch)
- Anmeldung nötig: **Nein**.
- Kontakt: Name, Telefon, Mail des Projektinhabers (nur für Apple sichtbar).
- ⚠️ **Demo-Video:** Apps, deren Kern an fremder Hardware hängt, fragt Apple oft danach (Richtlinie 2.1). Vorschlag: kurze Bildschirmaufnahme vom iPhone, wie ein Tauchgang vom EON Core geladen wird, als nicht gelistetes Video verlinken.
- Notizen:

> DiveDown is a free, offline dive log. No account, no server, no tracking.
>
> How to test without a dive computer: on first start enter any name and tap "Los geht’s". In the logbook tap the button "Manuell eintragen" (manual entry) to log a dive (the app is in German only). The logbook, dive profile, statistics and "share dive as image" all work with manually entered dives.
>
> Bluetooth: used only to download dives from a dive computer (tested with Suunto EON Core). A screen recording of a download is here: <LINK>.
>
> Apple Health (HealthKit): read-only. DiveDown imports underwater dives recorded by an Apple Watch (depth, water temperature, heart rate). It never writes to Apple Health and stores everything on the device. Without such dives in Health the import shows "no dives found".
>
> FIT files: dives exported from the Suunto or Garmin apps can be opened via the Files app.
>
> Source code (GPL-3.0): https://github.com/wessleph/DiveDown

Vor dem Einreichen die Wege in den Notizen („Los geht’s“, Knopf „Manuell eintragen“ im Logbuch) gegen den aktuellen Build prüfen.

## 6. Einreichen
1. Screenshots hochladen, Build wählen, Abschnitte 1–5 ausfüllen.
2. *Versionsfreigabe:* ⚠️ **manuell** (empfohlen: nach der Freigabe durch Apple selbst veröffentlichen, z. B. zu Weihnachten) oder automatisch.
3. *Zur Prüfung einreichen.* Die Prüfung dauert meist 1–2 Tage; rund um die Feiertage länger (Roadmap, harte Termine).
