# UI-Spezifikation: DiveDown 1.0

> Phase 30 · Stand: 2026-11-22 · Status: **abgenommen (2026-11-18)**, Mockups: https://claude.ai/artifact/7LP8HdXzTK33X75euzkU9X
> **Änderung 2026-12-23 (Variante B vom Nutzer gewählt 2026-12-22, Umsetzung abgenommen 2026-12-23):** Leiste unten aufgeräumt, „+“ im Logbuch, Statistik neu, Einstellungen im Profil (§2, §5.2, §5.5, §5.11, §5.15, §5.17), T80.
> **Änderung 2026-12-17b (abgenommen 2026-12-17):** Tauchpartner (§5.3, §5.4, §5.11, §5.15, §5.17), T78, ADR 0011.
> **Änderung 2026-12-17 (abgenommen 2026-12-17):** imperiale Einheiten (§3, §5.1, §5.4, §5.11, §6), T76, T77, ADR 0010.
> **Änderung 2026-12-04 (abgenommen 2026-12-04):** Englisch und Spanisch, Zeile „Sprache“ (§3, §5.11, §5.13, §5.14, §5.16, §9), T74, ADR 0009.
> **Änderung 2026-12-03 (abgenommen 2026-12-03):** Rundgang bei der ersten Nutzung (§5.17, Verweise in §2, §5.1, §5.11), T69.
> **Änderung 2026-11-22c (abgenommen 2026-11-22):** Sichern/Wiederherstellen für einen Taucher, Texte ergänzt (§5.2, §5.12).
> **Änderung 2026-11-22b (abgenommen 2026-11-22):** ein Taucher pro App, Einstellungen neu (§2, §5.2, §5.5, §5.9, §5.11).
> **Änderung 2026-11-22 (abgenommen 2026-11-22):** neuer Stil „Riff“ nach dem Rundgang am Handy (§1, §5.2, §5.3, §6). Entwurf: https://claude.ai/artifact/GUDfte5Mocx1SPnTG478RQ
> Grundlage: `design.md`, `security.md` (§10 Checkliste Phase 30), `docs/roadmap.md` (Muss-Umfang 1–9)
> DiveMate und Submersion dienen nur als Ablauf-Vorbild. Layout, Farben, Icons und Texte gestalten wir selbst.

## 1. Visueller Stil

**Leitidee „Riff“ (seit 2026-11-22, ersetzt „Tiefe“):** hell und freundlich wie klares Wasser über dem Riff, abgerundete Karten, eine kräftige runde Schrift.
Der Tiefenverlauf bleibt das zentrale Motiv (Sparkline im Logbuch, Profil im Detail). Farbe trägt Bedeutung und ist keine Dekoration.
Gewählt aus zwei Entwürfen („Tiefsee“ dunkel, „Riff“ hell) am 2026-11-22. Der helle Modus ist der Hauptmodus, der dunkle folgt derselben Logik.

| Token | Hell | Dunkel | Verwendung |
|---|---|---|---|
| `surface` | `#F2F8F8` | `#0D1E22` | Hintergrund |
| `surfaceRaised` | `#FFFFFF` | `#15292F` | Karten, Kacheln, Werte-Feld unter dem Diagramm |
| `surfaceTint` | `#DDEFF0` | `#123139` | nur Fläche (Verlauf im Detail-Kopf); darauf nur Text in `onSurface` |
| `outline` | `#D6E7E8` | `#21393F` | Kartenränder, Trennlinien, Gitter |
| `onSurface` | `#13303A` | `#E3F1F2` | Text |
| `onSurfaceMuted` | `#4A666E` (bis 2026-11-29 `#55727A`) | `#9BB5BA` | Nebentext |
| `primary` | `#0A6D72` (bis 2026-11-29 `#0B7A80`; Kontrast auf `surfaceTint` ≥ 4,5 : 1, T50.11) | `#4CC9CE` | Aktionen, aktive Navigation, Nummern; die Tiefenkurve (`depth`) bleibt `#0B7A80` |
| `accent` | `#B9412A` | `#FF8D6E` | Koralle: Knopf „Manuell eintragen“, Luft im Diagramm |
| `depth` | = `primary` | = `primary` | Tiefenkurve, Sparkline |
| `temperature` | `#A35C00` | `#F2B14C` | Temperaturkurve (Bernstein) |
| `pressure` | = `accent` | = `accent` | Flaschendruck / Luft |
| `sac` | `#6D4BC4` | `#B49BFF` | SAC-Kurve (nur mit gemessenem Druck) |
| `ndl` | `#3B5BCC` | `#8FA8FF` | NDL-Band |
| `warning` | `#9A5B00` | `#F5B83D` | Hinweise, mögliches Duplikat |
| `error` | `#B42318` | `#FF8A80` | Fehler |

- **Kontrast nachgerechnet (WCAG 2.1, 2026-11-22):** Alle Text- und Kurvenfarben erreichen auf `surface` und `surfaceRaised` **mindestens 4,5:1**, in beiden Themes. Knappste Werte hell: `primary` 4,76:1 und `temperature` 4,78:1 auf `surface`. Weiß auf `primary` 5,11:1, Weiß auf `accent` 5,45:1; dunkel `surface` auf `primary` 8,61:1 und auf `accent` 7,58:1. Auf `surfaceTint` liegt nur `onSurface`.
- **Design:** eigenes Theme auf Basis von Material 3 (`ColorScheme` aus den Tokens), kein Standard-Blau oder -Lila. Die App folgt der Systemeinstellung (hell/dunkel), änderbar in den Einstellungen.
- **Schrift:** **Manrope** (SIL Open Font License 1.1, GPL-3-verträglich), als Datei in der App mitgeliefert, nichts wird aus dem Netz geladen. Gewichte 500, 600, 700, 800. Ziffern mit **gleicher Breite** (`FontFeature.tabularFigures`).
  Skala: Titel 30 sp/800 · Nummer im Detail 44 sp/800 · Kennzahl 21 sp/800 · Tiefe in der Liste 28 sp/800 · Tauchplatz 16–19 sp/700 · Text 14–16 sp/500 · Nebentext 12,5 sp/500 · kleine Abschnittsüberschriften 12 sp/700 in Großbuchstaben mit 1 sp Laufweite.
- **Icons:** Material Symbols Rounded. Das App-Icon ist eigenes Design.
  **Seit 2026-11-23: Variante D „Brille mit Clownfisch“** (ersetzt die „Tiefenkurve“ vom 2026-11-18, T29): Einglas-Maske mit Rahmen `#13303A`, Glas und Band `primary` `#0B7A80` auf `surface` `#F2F8F8`; im Glas spiegelt sich ein Clownfisch (`#F26B1D`, weiße, dunkel umrandete Streifen), dazu ein Lichtstreifen und drei Luftblasen in `primary`. Vorlagen in `assets/icon/` (Raster 160, als 1024 px):
  - `divedown_icon.svg`: iOS und Größen ab 60 px
  - `divedown_icon_small.svg`: unter 60 px, ohne Umrisse, Lichtstreifen und kleinste Blase
  - `divedown_icon_android_foreground.svg`: Vordergrund des adaptiven Android-Icons, Motiv auf 76 % verkleinert, Hintergrund `#F2F8F8`; in der App als Vektor `res/drawable/ic_launcher_foreground.xml` plus einfarbige Ebene (Silhouette mit ausgespartem Glas) für Themen-Icons

  Die PNG-Größen (iOS, alte Android-Launcher) zeichnet `tool/render_app_icons.py` (Pillow, nur auf dem PC) aus denselben Pfaden; sie sind eingecheckt.
- **Ecken** 20 dp für Karten, 14 dp für Kacheln, Chips und Knöpfe ganz rund. Karten haben einen Rand in `outline` statt Schatten, nur der Knopf „Manuell eintragen“ hat einen Schatten. **Abstände** im 8-dp-Raster, **Touch-Ziele mindestens 48 dp**. Hauptaktionen bekommen 56 dp, damit man sie auch mit nassen Fingern trifft.
- **Bedeutung nie nur durch Farbe:** Jede Kurve hat zusätzlich ein Icon bzw. Label in der Legende, Fehler zusätzlich ein Icon und Text.

## 2. Navigation

```
Start (erste Nutzung) → Taucher anlegen → Rundgang (§5.17)
                         │
┌────────────────────────▼─────────────────────────────┐
│  Untere Navigationsleiste                             │
│  [ Logbuch ]      [ Statistik ]          [ Profil ]   │
└──────────────────────────────────────────────────────┘
Logbuch → Tauchgang-Detail → (Bearbeiten | Profil Vollbild)
Logbuch → „+“ oben rechts → Blatt „Tauchgang hinzufügen“ (§5.5)
          → Tauchcomputer | Apple Health (nur iOS) | FIT-Datei | Manuell eintragen
Statistik → Rekord → Tauchgang-Detail
Profil → Tauchscheine · Ausrüstung · Tauchpartner
Profil → Zahnrad oben rechts → Einstellungen (§5.11)
```

- *(geändert 2026-12-23, T80)* Unten stehen nur Orte, keine Aktionen. Die Titel der drei Tabs stehen links, 30 sp, 800. Unterseiten behalten den Zurück-Pfeil und den normalen Titel.

- **Ein Taucher pro App (Entscheidung 2026-11-22):** Mehrere Taucher werden nicht gebraucht. Es gibt keinen Taucher-Wechsel, kein Anlegen oder Löschen weiterer Taucher. Der beim ersten Start angelegte Taucher lässt sich in den Einstellungen umbenennen. Das Datenmodell behält `diverId` (ADR 0004), damit ein späterer Ausbau möglich bleibt.
- Geteilte Dateien („Teilen → DiveDown“) öffnen direkt die **FIT-Vorschau** (§5.6).

## 3. Einheiten
Einstellung: **Metrisch** (Standard) oder **Imperial**, ein Schalter für alles *(geändert 2026-12-17, T76, ADR 0010: nicht mehr einzeln umstellbar)*. Ohne Einstellung gilt metrisch.

| Wert | Metrisch | Imperial |
|---|---|---|
| Tiefe | `18,4 m` | `60 ft` (ganze Zahl) |
| Wassertemperatur | `21 °C` (Werte-Feld `21,4 °C`) | `70 °F` (Werte-Feld `70.5 °F`) |
| Flaschendruck | `200 → 60 bar` | `2901 → 870 psi` |
| Luftverbrauch | `17,6 l/min` | `0.62 cuft/min` |
| Bisher verbraucht | `696 l` | `24.6 cuft` |
| Umgebungsdruck | `2,8 bar` | `2.8 ata` |
| Blei | `6 kg` | `13.2 lb` |
| Flaschengröße | `12 l` | `12 l`; mit bekanntem Arbeitsdruck `80 cuft` *(T77)* |

Dauer, Puls und Gas sind in beiden gleich. Vorgelesen wird „60 Fuß“ / „60 feet“ / „60 pies“.
Gespeichert wird immer in SI (ADR 0004). Formatierung zentral (`UnitFormatter`), Dezimaltrennzeichen und Datumsmuster nach App-Sprache *(T74)*: DE `18,4 m` · `14.11.2026`, EN `18.4 m` · `14 Nov 2026`, ES `18,4 m` · `14/11/2026`. Eingaben nehmen Komma und Punkt an. Gas: „Luft“ / „Air“ / „Aire“.

## 4. Gemeinsame Zustände (gelten für alle Bildschirme)
| Zustand | Darstellung |
|---|---|
| **Laden < 300 ms** | nichts anzeigen, damit nichts flackert |
| **Laden > 300 ms** | Skeleton-Platzhalter in der Form des Inhalts, kein Vollbild-Spinner |
| **Fehler (unerwartet)** | Karte mit Icon, kurzer Ursache, **„Erneut versuchen“** und **„Logs an Entwickler senden“** (öffnet §5.13) |
| **Offline** | **Kein eigener Zustand.** Version 1.0 braucht kein Netz, also zeigt die App auch keinen Offline-Hinweis. |
| **Sync ausstehend/Konflikt** | Entfällt in v1.0 (kein Sync). Kommt mit dem Sync-Feature. |
| **Speicher voll** | Dialog: „Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.“ Die Daten bleiben unverändert. |
| **Tastatur offen** *(neu 2026-11-26, T36)* | Die Hauptaktion einer Seite („Speichern“, „Mail vorbereiten“) bleibt über der Tastatur sichtbar und antippbar. Wischen über die Seite schließt die Tastatur (unter iOS gibt es bei mehrzeiligen Feldern keine Taste dafür). |
| **Große Schrift (bis 200 %)** | Layouts brechen um statt abzuschneiden. Passt ein Knopf nicht mehr neben seinen Satz, rückt er darunter (Sicherungs-Erinnerung, „Zuletzt bei …“, „Noch keine Ausrüstung …“; T58). Kennzahlen-Raster wird einspaltig. |

## 5. Bildschirme

### 5.1 Erster Start: Taucher anlegen
**Ablauf:** Begrüßung → Name (Pflicht) → optional Farbe/Avatar-Initialen → **Einheiten** → fertig → **Rundgang** (§5.17, T69) → leeres Logbuch.
- Texte: Titel „Willkommen bei DiveDown“ · „Wer taucht? Den Namen kannst du später in den Einstellungen ändern.“ *(geändert 2026-11-27, T38: ein Taucher pro App)* · Feld „Name“ · Knopf **„Los geht’s“**
- **Einheiten** *(T76)*: Überschrift „Einheiten“, Segmentknopf „Metrisch“ / „Imperial“ zwischen Name und Knopf. Vorausgewählt nach der Region des Geräts: US, LR, MM → Imperial, sonst Metrisch. Gespeichert wird erst mit „Los geht’s“.
- Hinweis klein: „Alle Daten bleiben auf diesem Gerät.“
- Zustände: Name leer → Knopf deaktiviert, mit Hinweis „Bitte gib einen Namen ein.“

### 5.2 Logbuch (Liste)
**Kopf** (Änderung 2026-11-22): Titel „Logbuch“. Kein Avatar (ein Taucher pro App, §2).
*(geändert 2026-12-23, T80)* Rechts neben der Suche **„+“** in `accent` (vorgelesen „Tauchgang hinzufügen“), öffnet das Blatt aus §5.5. Es ersetzt den schwebenden Knopf; nichts verdeckt mehr die Liste. Die zwei Kacheln **entfallen**, die Zahlen stehen in der Statistik (§5.15). Bis dahin galt:
Darunter **zwei Kacheln** für den aktiven Taucher: **Anzahl Tauchgänge** und **Zeit unter Wasser** (Summe der Dauer; ab 10 h als „61 h“, darunter als „7 h 40 min“). Kein „tiefster Tauchgang“ (Wunsch vom 2026-11-22).

**Inhalt pro Eintrag** als Karte (`surfaceRaised`, Rand `outline`, 20 dp Ecken):
1. oben links die **Tauchgangsnummer** `#42`, 15 sp, extra fett, in `primary`
2. darunter der **Tauchplatz-Name**: 16 sp, 600, einzeilig, sonst mit „…“ abgeschnitten. Ohne Tauchplatz in `onSurfaceMuted` kursiv „Ohne Tauchplatz“.
3. darunter klein: Quelle als Icon (Tauchcomputer / Datei / Watch / Hand) · Datum · Startzeit · Dauer
4. rechts über zwei Zeilen: **max. Tiefe** groß (28 sp, 800, Einheit klein in `onSurfaceMuted`)
5. unten über die ganze Breite das **Mini-Tiefenprofil** (Sparkline, 34 dp hoch, Fläche `depth` mit 18 % Deckkraft). Manuell erfasste Tauchgänge ohne Samples zeigen das geschätzte Rechteckprofil gestrichelt.

Monatsüberschrift fett in `onSurfaceMuted` mit etwas Laufweite, neuester oben. Bei großer Schrift (über 130 %) steht die Tiefe unter dem Text statt daneben. *(Der FAB „Manuell eintragen“ entfällt, T80.)*

| Zustand | Darstellung / Text |
|---|---|
| leer | Illustration (eine einfache Welle) · „Noch keine Tauchgänge“ · „Importiere vom Tauchcomputer oder trage einen Tauchgang von Hand ein.“ · Knöpfe **„Importieren“** und **„Manuell eintragen“** |
| ladend | 6 Skeleton-Zeilen |
| Erfolg | Liste |
| zu viele Daten (> 500) | Lazy-Liste, Monatsüberschriften bleiben beim Scrollen oben, Schnellscroll-Leiste mit Jahr und Monat |
| nach Import | Die Liste scrollt zum neuesten importierten Eintrag. Neue Einträge haben 3 s lang den Hintergrund `surfaceTint`, einen 4 dp breiten Rand links in `primary` und das Etikett **„Neu“** neben der Nummer; danach blenden sie in 600 ms auf normal über (mit „Animationen reduzieren“ ohne Überblendung). Vorgelesen: „Neu importiert“. Snackbar: „3 Tauchgänge importiert“. *(Ausgestaltet 2026-11-23, T32.)* |
| Sicherungs-Erinnerung (> 30 Tage) | Dezente Karte oben: „Letzte Sicherung vor 34 Tagen.“ bzw. ohne Sicherung „Noch keine Sicherung.“ · **„Jetzt sichern“** (öffnet „Logbuch sichern“) · ✕ „Erinnerung ausblenden“ (für 7 Tage). Gezählt wird ab der letzten Sicherung, ohne Sicherung ab dem ersten Start der App; ohne Tauchgänge keine Karte. |

**Nummern** *(abgenommen 2026-12-03, T72; ersetzt die Regeln vom 2026-11-22 in §5.4, §5.9 und §5.11)*: Die App nummeriert alle Tauchgänge selbst, **nach Datum und Startzeit**, der älteste bekommt die Startnummer (Standard 1), ohne Lücken und ohne doppelte Nummern.
- Neu gezählt wird sofort nach: Eintragen, Importieren, Bearbeiten (wenn sich Datum oder Zeit ändert), Löschen, „Rückgängig“ und Ändern der Startnummer. Dazu bei jedem App-Start; damit stimmen die Nummern auch nach dem Update und nach „Logbuch wiederherstellen“. Es gibt dabei keine Rückfrage.
- Gleiche Startzeit: die kleinere bisherige Nummer zuerst, ein neuer Tauchgang zuletzt.
- §5.4: Das Feld „Nr.“ und der Hinweis auf eine doppelte Nummer entfallen.
- §5.9: Die Vorschau zeigt die Nummern, die die ausgewählten Tauchgänge wirklich bekommen; sie ändern sich mit der Auswahl.
- §5.11: „Nummerierung beginnt bei“ bleibt, mit der bisherigen Frage „Nummern verschieben? …“. „Nummern nach Datum neu vergeben“ entfällt.
- Scheitert das Löschen: „Löschen fehlgeschlagen. Der Tauchgang ist noch da. Versuch es erneut.“, sonst wie „Speichern fehlgeschlagen“ (§4).
- Scheitert „Rückgängig“ *(T73)*: unten „Der Tauchgang ist noch gelöscht. Versuch es erneut.“ mit „Rückgängig“, 10 Sekunden. Scheitert das Ändern von Startnummer oder Namen: Dialog „Änderung nicht gespeichert. Versuch es erneut.“ Voller Speicher: Text aus §4.
- Scheitert das Zählen beim App-Start, öffnet die App trotzdem mit den alten Nummern.

### 5.3 Tauchgang-Detail
**Aufbau (Hochformat, Änderung 2026-11-22):**
1. **Kopf** auf einem Verlauf von `surfaceTint` nach `surface`: **Nummer groß** (`#42`, 44 sp, 800, `primary`; vorgelesen als „Tauchgang 42“) · darunter **Tauchplatz** (19 sp, 700; leer → Link „Tauchplatz hinzufügen“) · darunter klein Datum, Uhrzeit, Taucher, Quelle mit Modell und Kurzkennung (z. B. „Suunto EON Core ••3F7A“; bisher stand dort nur „Tauchcomputer“)
2. **Kennzahlen-Raster**, 3 Spalten gleicher Höhe: max. Tiefe · Dauer · Ø-Tiefe · Wasser (min. Temperatur) · Gas (z. B. „EAN32“) · Flasche (Volumen, darunter klein Start → Ende in bar). Darunter über die volle Breite **Ø-SAC** mit Herkunft: „gemessen“ oder „geschätzt aus 200 → 60 bar“.
3. **Profil-Diagramm** (§6) mit Chips darüber und dem **Werte-Feld** darunter, Knopf „Vollbild“
4. **Ereignisse** als kompakte Liste: Zeit · Kennzeichen · deutscher Text. Warnungen tragen ein **Warn-Dreieck** in `error` und werden als „Warnung: Aufstieg zu schnell“ vorgelesen, alle anderen einen Punkt in `primary` (Farbe nie als einziges Merkmal, §7; T52.3). Gleiche Ereignisse innerhalb von 60 s werden zusammengefasst („Sicherheitsstopp 3×“). Jeder Ereignistyp hat einen deutschen Text (z. B. `deepstop` → „Tiefenstopp“), unbekannte Typen „Ereignis“ plus Code.
5. **Ausrüstung** *(neu 2026-11-23, T31)*: Abschnitt mit kleiner Überschrift „AUSRÜSTUNG“. Erste Zeile **„Blei 6 kg“** (fehlt der Wert: „Blei —“), darunter die zugeordneten Teile als Chips mit Icon der Art. Gelöschte Teile erscheinen weiter, in `onSurfaceMuted` und mit dem Zusatz **„(gelöscht)“**, auch im Formular (T52.4). Ohne Blei und ohne Teile entfällt der Abschnitt.
5b. **Tauchpartner** *(neu 2026-12-17, T78)*: Abschnitt „TAUCHPARTNER“ nach der Ausrüstung, Chips mit Icon der Rolle: zuerst Guides („Omar · Guide“), dann Buddys („Anna“), jeweils nach Namen. Gelöschte mit „(gelöscht)“ wie bei der Ausrüstung. Ohne Eintrag entfällt er.
5a. **Bedingungen** *(neu, T40)*: Abschnitt „BEDINGUNGEN“ mit „Sicht gut (10–20 m) · Strömung leicht“ und darunter den Arten „Wrack · Nacht“; ohne Angaben entfällt er.
6. Flaschen (falls mehrere), Notizen, Bewertung (1–5 Sterne)
- Aktionen in der App-Leiste: **Teilen** (§5.16, seit T43), **Bearbeiten**, Menü: „Löschen“

| Zustand | Darstellung |
|---|---|
| keine Samples (manuell) | Statt Diagramm: vereinfachtes Rechteckprofil aus Tiefe und Dauer, gestrichelt, Hinweis „Geschätztes Profil“ |
| kein Druck | Kennzahl „Druck“ zeigt „—“, SAC zeigt „—“ und ein Info-Icon: „Für den Luftverbrauch werden Flaschendruck und Flaschengröße benötigt.“ |
| Druck, aber keine Flaschengröße | SAC „—“ und der Link **„Flaschengröße eintragen“** |
| Apple Watch | Kein Druck, kein SAC. Dafür eine Pulskurve als zuschaltbare Ebene. |
| Löschen | Dialog: „Tauchgang löschen?“ · **„Löschen“** (rot) / „Abbrechen“. Danach Snackbar mit **„Rückgängig“** für 5 s (Soft Delete macht das möglich). Geändert am 2026-11-20: Der Satz „Das kann nicht rückgängig gemacht werden.“ ist entfallen, weil er der Snackbar widersprach. |

### 5.4 Manuell eintragen / Bearbeiten
Felder: **Nr.** *(entfällt, T72, siehe §5.2)* (vorbelegt mit der nächsten freien Nummer, änderbar), **Tauchplatz** (Freitext mit Vorschlägen: zuerst eigene Namen, dann der mitgelieferte Katalog mit „Name · Region, Land“. Eine Zeile „‚…‘ als neuen Tauchplatz verwenden“ gibt es immer, siehe ADR 0006), Datum*, Startzeit*, Dauer* (min), max. Tiefe*, Ø-Tiefe, Wassertemp., Flasche (Volumen, Start-/Enddruck, O₂-Anteil), **Blei (kg)**, **Ausrüstung**, Wassertyp (Salz/Süß), Notizen, Bewertung.
- **Blei** *(neu 2026-11-23, T31)*: Zahlenfeld in kg (0–40, Komma erlaubt, auf 0,5 gerundet angezeigt), Fehlertext „Blei muss zwischen 0 und 40 kg liegen.“. Gibt es einen früheren Tauchgang am selben Platz mit Blei (ADR 0007), steht unter dem Feld „Zuletzt bei Elphinstone: 6 kg“ mit dem Textknopf **„Übernehmen“**; die Zeile verschwindet, wenn das Feld schon diesen Wert hat. Sie aktualisiert sich, sobald der Tauchplatz geändert wird.
- **Ausrüstung** *(neu 2026-11-23, T31)*: alle nicht gelöschten Teile als Filter-Chips (48 dp hoch, mit Icon der Art), mehrfach wählbar. Neuer Tauchgang: die Standard-Teile sind vorausgewählt. Bearbeiten: die zugeordneten Teile; ein inzwischen gelöschtes, aber zugeordnetes Teil erscheint als ausgewählter Chip in `onSurfaceMuted` und kann abgewählt werden. Ohne Ausrüstung: „Noch keine Ausrüstung. Lege sie in den Einstellungen an.“ mit Link **„Ausrüstung anlegen“**.
- **Tauchpartner** *(neu 2026-12-17, T78, ADR 0011)*, unter der Ausrüstung: Überschrift „Tauchpartner“, die Gewählten als Chips mit „✕“ (vorgelesen „Anna, Buddy, entfernen“), darunter das Feld „Name hinzufügen“ (höchstens 60 Zeichen). Beim Antippen erscheinen unter dem Feld die bis zu 5 zuletzt Dabeigewesenen, beim Tippen die Namen, die den Text enthalten; schon Gewählte nie. Gibt es den Namen noch nicht, folgen „‚Omar‘ als Buddy anlegen“ und „‚Omar‘ als Guide anlegen“. Eingabetaste: gleichnamigen Eintrag wählen, sonst Buddy anlegen. Steht beim Speichern noch ein Name im Feld, gilt er wie mit der Eingabetaste bestätigt. Gespeichert werden neue Personen erst mit dem Tauchgang.
`*` = Pflicht.
- Validierung inline, mit denselben Grenzen wie die Plausibilitätsprüfung (security.md G1):
  „Tiefe muss zwischen 0 und 350 m liegen.“ · „Der Enddruck muss kleiner als der Startdruck sein.“ · „Das Datum darf nicht in der Zukunft liegen.“
- **Imperial** *(T76)*: Beschriftung „Max. Tiefe (ft)“, „Ø-Tiefe (ft)“, „Wassertemp. (°F)“, „Startdruck (psi)“, „Enddruck (psi)“, „Blei (lb)“; die Flaschengröße steht im nächsten Punkt. Tiefen mit höchstens einer Nachkommastelle. Dieselben Grenzen, umgerechnet: Tiefe 0–1148 ft, Druck 0–5801 psi, Temperatur 23–113 °F, Blei 0–88 lb. Sichtweite: „schlecht (< 15 ft)“ · „mittel (15–30 ft)“ · „gut (30–65 ft)“ · „sehr gut (> 65 ft)“. Wechselt man die Einheiten, während ein Formular offen ist, behält dieses Formular seine bisherigen, bis es geschlossen wird.
- **Flaschengröße bei Imperial** *(T77, abgenommen 2026-12-17)*: „Flasche (cuft)“ und darunter „Arbeitsdruck (psi)“. Ist noch keine Größe bekannt, steht dort 3000 als Vorschlag; ohne Größe zählt er nicht, auch nicht als Änderung. Sind nur Liter bekannt (z. B. aus einem Import), heißt das Feld weiter „Flasche (l)“ und der Arbeitsdruck bleibt leer; trägt man ihn ein, zeigt die App die Größe danach in cuft. Fehler am Arbeitsdruck: „Bitte ausfüllen.“ bzw. „Arbeitsdruck muss zwischen 1 und 5.801 psi liegen.“; über 30 l umgerechnet am Feld Flasche: „Flaschengröße und Arbeitsdruck passen nicht zusammen.“; bei 0 „Die Flaschengröße muss größer als 0 sein.“ Eine unveränderte Flasche wird nicht neu geprüft, auch metrisch. Metrisch gibt es kein Feld für den Arbeitsdruck; ändert man dort die Größe, wird er gelöscht.
- Zahlenfelder mit Ziffern-Tastatur.
- Speichern: **„Speichern“** (Pflichtfelder fehlen → Fokus springt zum ersten Fehler).
- Verlassen mit Änderungen: „Änderungen verwerfen?“ · **„Verwerfen“** / „Weiter bearbeiten“

**Bedingungen** *(neu, abgenommen 2026-11-27, T40)*, alle optional, unter dem Wassertyp:
- **Sichtweite** (Chips, eine Stufe, nochmal Antippen hebt sie auf): „schlecht (< 5 m)“ · „mittel (5–10 m)“ · „gut (10–20 m)“ · „sehr gut (> 20 m)“
- **Strömung** (Chips, eine Stufe): „keine“ · „leicht“ · „mittel“ · „stark“
- **Tauchgangsart** (Chips, mehrere möglich): Riff · Wrack · Steilwand · Höhle · Nacht · See · Ausbildung · Drift
- Vorschlag wie beim Blei: Ist noch keines der drei gewählt und gibt es am selben Platz (Katalog-ID oder Name ohne Groß-/Kleinschreibung) einen früheren Tauchgang mit Bedingungen, steht darunter „Zuletzt bei Elphinstone: Sicht gut · Strömung leicht · Riff“ · **„Übernehmen“** (setzt alle drei).
- Ersetzt ein Import den Tauchgang, bleiben die Bedingungen (wie Notizen und Blei).

### 5.5 Tauchgang hinzufügen (Quelle wählen)
*(geändert 2026-12-23, T80)* **Blatt von unten** über dem Logbuch, Titel **„Tauchgang hinzufügen“**. Eine Karte mit den Quellen als Zeilen, in dieser Reihenfolge: **Tauchcomputer**, **Apple Health** (nur iOS), **FIT-Datei**. Darunter als ruhiger Textknopf **„Manuell eintragen“** (§5.4). Texte wie unten. Schließen: daneben tippen, nach unten ziehen oder zurück; danach steht man im Logbuch. Zurück aus einer Quelle führt wieder auf das Blatt. Bei wenig Platz scrollt der Inhalt.

Bis dahin eine eigene Seite „Importieren“ mit drei großen Karten (je 88 dp hoch):
1. **Tauchcomputer** · „Per Bluetooth übertragen“ · Untertitel mit bekannten Geräten: „Zuletzt: EON Core, vor 3 Tagen“
2. **FIT-Datei** · „Datei aus der Suunto-App oder Garmin“ · darunter klein: **„So exportierst du aus der Suunto-App“** (öffnet eine kurze Anleitung in 3 Schritten)
3. **Apple Health** · „Tauchgänge der Apple Watch“ (nur iOS, unter Android ausgeblendet)

Oben: kein Hinweis auf den Taucher (ein Taucher pro App, §2).

### 5.6 Tauchcomputer: Suche und Auswahl
**Ablauf:** Rechte prüfen → Scan startet automatisch (max. 30 s) → Liste der gefundenen Geräte → antippen → Download (§5.7).

Pro Gerät: Name · Modell (falls erkannt) · Kennzeichnung **„Bekannt“**, wenn es bereits gekoppelt war.
*(Änderung 2026-11-20: Die Signalstärke entfällt in 1.0, weil das Plugin keinen RSSI-Wert an Dart weitergibt. Sie käme mit einer Änderung der Pigeon-Schnittstelle.)*
Vor der Suche ein kleiner Hinweis: „Aktiviere Bluetooth am Tauchcomputer: EON Core → Einstellungen → Verbindungen → Koppeln.“ Die Hilfe ist pro Modell hinterlegt, zunächst nur für die EON Core.
*(T81, 2026-12-23)* Darunter: „Suunto Ocean und Nautic (experimentell): Schließe die Suunto-App ganz und bewege die Uhr kurz.“ In der Liste steht bei diesen Uhren: „Experimentell: Prüfe die Tauchgänge nach der Übertragung.“

| Zustand | Text / Aktion |
|---|---|
| Bluetooth aus | „Bluetooth ist ausgeschaltet.“ · **„Bluetooth einschalten“** (Android: System-Dialog; iOS: Hinweis auf Kontrollzentrum) |
| Berechtigung noch nicht erteilt | Vorab-Erklärung: „DiveDown braucht Bluetooth, um Tauchgänge von deinem Tauchcomputer zu laden. Es werden keine anderen Geräte gespeichert.“ · **„Weiter“** → System-Dialog |
| Berechtigung verweigert | „Ohne Bluetooth-Berechtigung kann DiveDown keine Tauchcomputer finden.“ · **„Einstellungen öffnen“** |
| Suche läuft | Animiertes Radar-Icon (mit „Bewegung reduzieren“ nur statisch), „Suche nach Tauchcomputern …“ und Knopf „Stopp“ |
| nichts gefunden (30 s) | „Kein Tauchcomputer gefunden.“ + Checkliste: „Ist Bluetooth am Tauchcomputer aktiv?“ · „Liegt der Tauchcomputer nah am Handy?“ · „Schließe die Suunto-App ganz. Sie hält sonst die Verbindung zum EON Core, auch im Hintergrund.“ · „Suunto Ocean oder Nautic: Ist die Uhr mit einem anderen Handy verbunden? Schalte dort Bluetooth aus.“ (T81) · **„Erneut suchen“** |
| Gerät nicht unterstützt | Eintrag ausgegraut: „Dieses Modell wird nicht direkt unterstützt.“ Bei einer **Suunto Ocean**, die sich als „S19 hhhh LE“ meldet (T81), zusätzlich: „Nutze den Import per FIT-Datei.“ → **„Zur FIT-Anleitung“** |
| PIN nötig | Dialog: „**EON Core (••3F7A)** fragt nach einem Code. Gib den Code ein, der auf dem Tauchcomputer angezeigt wird.“ · Feld (Ziffern) · **„Bestätigen“** / „Abbrechen“ (60 s Zeitlimit, danach „Zeit abgelaufen. Bitte erneut verbinden.“) |
| **Seriennummer weicht ab** (security A1) | Nach der Übertragung, **vor** der Vorschau. Warnung: „Dieses Gerät meldet eine andere Seriennummer als dein gespeicherter ‚EON Core‘. Wenn du das Gerät nicht kennst, brich ab.“ · **„Abbrechen“** (primär) / „Als neues Gerät verwenden“ |

### 5.7 Tauchcomputer: Übertragung
- Fortschrittsbalken (bestimmt, wenn das Plugin `DownloadProgress` liefert, sonst unbestimmt) und „**3 neue Tauchgänge** gefunden …“
- Hinweis: „Halte den Tauchcomputer in der Nähe. Das kann einige Minuten dauern.“
- *(T81)* Bei Suunto Ocean und Nautic stattdessen: „Fragt das Handy nach einem Code, gib den Code ein, den die Uhr zeigt. Öffne währenddessen nicht die Suunto-App.“ und „Lass die Uhr neben dem Handy und DiveDown geöffnet. Bei vielen Tauchgängen kann es über 30 Minuten dauern.“
- Bildschirm bleibt während der Übertragung an.
- Knopf **„Abbrechen“**

| Zustand | Text / Aktion |
|---|---|
| keine neuen Tauchgänge | „Alles auf dem neuesten Stand. Keine neuen Tauchgänge auf dem Tauchcomputer.“ · **„Fertig“** |
| Verbindung abgebrochen | „Die Verbindung wurde unterbrochen.“ Sind schon Tauchgänge da, kommt zusätzlich: „**2 Tauchgänge** wurden übertragen.“ (Die Gesamtzahl ist unbekannt: der Fortschritt des Plugins zählt Bytes, nicht Tauchgänge. Er treibt den Balken.) · **„Übertragene prüfen“** · **„Erneut verbinden“** · „Logs senden“ |
| Kopplung gescheitert oder veraltet (T81) | „Die Kopplung mit dem Tauchcomputer hat nicht geklappt.“ + „Verbinde noch einmal und gib den Code ein, den der Tauchcomputer zeigt. Klappt es wieder nicht, entferne ihn in den Bluetooth-Einstellungen des Handys und versuche es erneut. Eine Suunto-Uhr musst du danach vielleicht auch in der Suunto-App neu koppeln.“ · **„Erneut verbinden“** |
| Fehler bei Suunto Ocean / Nautic (T81) | zusätzlich **„Zur FIT-Anleitung“**; kam noch kein Tauchgang an, auch der Hinweis aus §5.6 |
| Abbruch durch Nutzer | „Übertragung abgebrochen.“ Bereits übertragene Tauchgänge gehen in die Vorschau. |
| unbekannter Fehler | wie §4 Fehler, mit Fehlercode klein darunter |
| Erfolg | weiter zur Vorschau (§5.9) |

### 5.8 FIT-Datei
**Ablauf:** Datei wählen (System-Dialog) bzw. per „Teilen“ empfangen → Prüfen (Header, Größe) → Vorschau (§5.9).

| Zustand | Text |
|---|---|
| Prüfen läuft | „Datei wird gelesen …“ (unbestimmt, max. 30 s) |
| zu groß (> 10 MB) | „Die Datei ist zu groß (max. 10 MB).“ |
| keine FIT-Datei / beschädigt | „Diese Datei konnte nicht gelesen werden. Ist es eine FIT-Datei aus der Suunto- oder Garmin-App?“ · „Logs senden“ |
| FIT, aber kein Tauchgang | „Die Datei enthält keinen Tauchgang (sondern z. B. Laufen oder Radfahren).“ |
| Zeitüberschreitung | „Das Lesen hat zu lange gedauert. Die Datei ist möglicherweise beschädigt.“ |
| Anleitung Suunto | 3 Schritte mit Text: 1. „Öffne die Suunto-App und wähle den Tauchgang.“ 2. „Tippe auf ⋯ → ‚Exportieren‘ bzw. ‚Teilen‘ und wähle FIT.“ 3. „Wähle DiveDown oder speichere die Datei und öffne sie hier.“ *(Die Schritte werden mit der echten Suunto-App geprüft, bevor wir sie festlegen.)* |

### 5.9 Import-Vorschau (für alle Quellen)
Liste der gefundenen Tauchgänge, alle vorausgewählt (Checkbox, 48 dp). Pro Eintrag: Datum, Uhrzeit, max. Tiefe, Dauer, Sparkline.
Oben: Quelle. Bei Dateien zusätzlich der Dateiname (security A2).
Die Vorschau zeigt die **Nummern, die die Tauchgänge bekommen** (z. B. „#43“). Unter der Liste steht die Aktion **„Tauchplatz für Ausgewählte setzen“**, weil Tauchcomputer, FIT und Apple Health keinen Tauchplatz-Namen mitliefern. Vorschläge kommen aus bereits verwendeten Namen und dem Tauchplatz-Katalog (ADR 0006).
Die Aktion öffnet ein Blatt von unten: Titel „Tauchplatz für 2 Tauchgänge“, das Tauchplatz-Feld mit Vorschlägen wie in §5.4, Knopf **„Übernehmen“** (gesperrt, solange das Feld leer ist) und, wenn ein ausgewählter Tauchgang schon einen Platz hat, **„Tauchplatz entfernen“**. Danach steht der Platz mit Ort-Icon unter Tiefe und Dauer des Eintrags. Ohne Auswahl ist die Aktion gesperrt. Ersetzt ein geänderter Tauchgang einen vorhandenen, bleibt dessen Platz; der neue füllt nur einen leeren. *(Ergänzt 2026-11-23, T25.)*
Knopf unten: **„3 Tauchgänge importieren“**, die Zahl passt sich an die Auswahl an.

| Zustand | Darstellung |
|---|---|
| mögliches Duplikat | Eintrag mit `warning`-Markierung: „Ähnlicher Tauchgang vorhanden (12.08., 18,4 m, 47 min)“. Standardmäßig **nicht** ausgewählt, mit der Aktion **„Vergleichen“**: Blatt „Tauchgänge vergleichen“ mit Spalten „Neu“ und „Im Logbuch“ (Datum, Startzeit, Quelle, max. Tiefe, Dauer, Ø-Tiefe, Wassertemp.; abweichende Werte fett) und beiden Profilen in einem Diagramm (neu `depth` als Fläche, vorhandener als `accent`-Linie, gemeinsame Achsen; die Spaltenköpfe mit Farbmuster sind die Legende). Unten **„Importieren“** (wählt aus) und **„Nicht importieren“** (wählt ab). *(Ausgestaltet 2026-11-23, T26.)* |
| ähnlich wie ein früherer Tauchgang derselben Liste | „Ähnlicher Tauchgang in dieser Liste“ mit `warning`-Markierung, nicht ausgewählt, ohne „Vergleichen“. Ähnelt er auch einem im Logbuch, gilt „mögliches Duplikat“ *(T73)* |
| mögliches Duplikat, Vergleichs-Tauchgang noch nicht geladen oder nicht mehr da | „Ähnlicher Tauchgang vorhanden“ ohne Klammer, nie „Gleiche Kennung …“ *(T53.4)* |
| exaktes Duplikat (gleiche Quelle + ID, gleicher Inhalt) | ausgegraut: „Bereits im Logbuch“, nicht auswählbar |
| gleiche ID, anderer Inhalt | wie mögliches Duplikat, Text: „Gleiche Kennung, aber abweichende Daten“. Bestätigt: Messwerte kommen aus dem Import, Angaben zur Flasche (Größe, Arbeitsdruck, Gas) bleiben wie Platz und Notizen *(T79, abgenommen 2026-12-17)* |
| ungültige Werte verworfen | Info-Zeile unter der Quelle: „Bei 1 Tauchgang wurden unplausible Messwerte entfernt.“ Gezählt werden Tauchgänge der Vorschau (außer „Bereits im Logbuch“), bei denen Messpunkte oder Druckwerte entfernt wurden; nur umsortierte zählen nicht. Ohne solche Tauchgänge keine Zeile. *(Ergänzt 2026-12-01, T53.3.)* |
| Vorlesen | Das Kästchen nennt Datum, Uhrzeit, Tiefe und Dauer seines Tauchgangs. Im Vergleich wird jede Zeile als Ganzes gelesen („Max. Tiefe: Neu 18,4 m, Im Logbuch 18,0 m, abweichend“), das Diagramm mit Tiefe und Dauer beider Tauchgänge *(T61)* |
| nichts ausgewählt | Knopf deaktiviert: „Nichts ausgewählt“ |
| Speichern läuft | Knopf zeigt Fortschritt. Zurück ist erst danach möglich. |
| Erfolg | Zurück zum Logbuch, Snackbar (§5.2) |

### 5.10 Apple Health (nur iOS)
**Ablauf** *(geändert 2026-11-26, T6)*: Vorab-Erklärung und Zeitraum auf einer Seite (Standard: „Seit letztem Import (ab …)“ bzw. „Letzte 12 Monate“) → **„Tauchgänge suchen“** → beim ersten Mal die Health-Berechtigung (System) → Suche → Vorschau (§5.9). Die Berechtigung kommt erst beim Suchen, damit der Nutzer vorher sieht, wozu sie dient, und ein Schritt entfällt; iOS zeigt den Dialog ohnehin nur einmal.
- Vorab-Text: „DiveDown liest Tauchgänge deiner Apple Watch aus Apple Health: Tiefe, Wassertemperatur und Puls. DiveDown schreibt nichts in Apple Health.“

| Zustand | Text |
|---|---|
| ~~Berechtigung verweigert~~ | *Entfällt (abgenommen 2026-11-26, T6):* iOS teilt einer App nicht mit, ob der Lesezugriff verweigert wurde, es kommen dann einfach keine Daten. Der Hinweis wandert in „keine Tauchgänge“. |
| keine Tauchgänge | „Keine Tauchgänge im gewählten Zeitraum gefunden.“ + Hinweis: „Tauchgänge werden von der Apple Watch Ultra mit der App ‚Tiefe‘ oder einer Tauch-App aufgezeichnet.“ · *neu:* „Fehlt der Zugriff? Erlaube ihn in der Health-App → Profil → Apps → DiveDown.“ |
| iOS 15 und 16 *(neu, abgenommen 2026-11-26; iOS 17 statt 16 seit dem CI-Lauf vom selben Tag)* | Kachel „Apple Health“ deaktiviert, darunter „Benötigt iOS 17 oder neuer.“ (Tiefe und Wassertemperatur gibt es ab iOS 16, den Trainingstyp „Tauchen“ erst ab iOS 17) |
| Hinweis Tiefe | klein: „Apple Health erfasst Tiefen nur bis ca. 40 m.“ |

### 5.11 Einstellungen
*(geändert 2026-12-23, T80)* Erreichbar über das **Zahnrad** oben rechts im Profil, kein eigener Tab mehr. Unter **Geräte** steht ohne bekannten Tauchcomputer zusätzlich der Knopf **„Tauchcomputer verbinden“** (öffnet §5.6, zurück führt wieder in die Einstellungen).
Gruppen:
Gruppen als Abschnitte mit kleiner Überschrift in Großbuchstaben (Stil „Riff“, §1). Neu gefasst am 2026-11-22.
1. **Taucher** (ein Taucher pro App, §2):
   - **Name**: zeigt den Namen, Antippen öffnet einen Dialog „Name ändern“ (Pflichtfeld, wie §5.1) · **„Speichern“** / „Abbrechen“.
   - **„Nummerierung beginnt bei“**: zeigt die Startnummer, Antippen öffnet einen Dialog mit Zahlenfeld (1–9999). Gibt es schon Tauchgänge, fragt die App vorher: „Nummern verschieben? Aus #1–#42 werden #101–#142.“ · **„Verschieben“** / „Abbrechen“. Alle Nummern des Tauchers verschieben sich um die Differenz.
   - *(entfällt, T72, siehe §5.2)* **„Nummern nach Datum neu vergeben“**: Dialog „Alle Tauchgänge nach Datum neu nummerieren? Der älteste bekommt #101.“ (die Startnummer) · **„Neu nummerieren“** / „Abbrechen“. Danach Snackbar „73 Tauchgänge neu nummeriert“. Nur sichtbar, wenn die Reihenfolge der Nummern nicht schon der Reihenfolge nach Datum entspricht. Importe vergeben weiterhin die nächste freie Nummer, neu nummeriert wird nur auf Wunsch (Entscheidung 2026-11-22).
2. **Ausrüstung** *(neu 2026-11-23, T30, ADR 0007)*: Liste der Teile, sortiert nach Art (Reihenfolge wie unten) und Bezeichnung. Pro Zeile Icon der Art, **Bezeichnung**, darunter klein die Art und gegebenenfalls das Etikett **„Standard“**. Antippen öffnet „Ausrüstung bearbeiten“. Letzte Zeile **„+ Ausrüstung hinzufügen“**. Ohne Teile: „Noch keine Ausrüstung. Standard-Teile werden neuen Tauchgängen automatisch zugeordnet.“
   - **Formular** (eigene Seite, Titel „Ausrüstung hinzufügen“ bzw. „Ausrüstung bearbeiten“): **Art*** als Auswahl ohne Vorgabe (Anzug · Jacket · Atemregler · Tauchcomputer · Flasche · Maske · Flossen · Lampe · Sonstiges; Fehler „Bitte eine Art wählen.“), **Bezeichnung*** (z. B. „Scubapro Hydros Pro“, höchstens 60 Zeichen, Fehler „Bitte eine Bezeichnung eingeben.“), **Notiz**, Schalter **„Standard“** mit Untertitel „Neue Tauchgänge bekommen dieses Teil automatisch.“ · **„Speichern“**. Verlassen mit Änderungen wie §5.4.
   - **Löschen** (nur beim Bearbeiten, Menü): „Hydros Pro löschen? Bei bisherigen Tauchgängen bleibt es eingetragen.“ · **„Löschen“** (rot) / „Abbrechen“.
2a. **Tauchpartner** *(neu 2026-12-17, T78, ADR 0011)*: Abschnitt „TAUCHPARTNER“, Liste nach Namen mit Icon, darunter klein „Buddy“ oder „Guide“. Antippen öffnet die Seite „Tauchpartner bearbeiten“: **Name*** (höchstens 60 Zeichen; Fehler „Bitte einen Namen eingeben.“, „Diesen Tauchpartner gibt es schon.“), Segmentknopf **„Buddy“ / „Guide“**, **„Speichern“**; Menü „Löschen“: „Anna löschen? Bei bisherigen Tauchgängen bleibt der Name stehen.“ · **„Löschen“** (rot) / „Abbrechen“. Ohne Einträge: „Noch keine Tauchpartner. Du legst sie beim Tauchgang an.“
3. **Geräte:** bekannte Tauchcomputer als Liste: „Suunto EON Core ••CC2D“, darunter „Zuletzt: 13.11.2026“ (Datum des neuesten Tauchgangs von diesem Gerät, sonst „Noch keine Tauchgänge“). Menü „Vergessen“ → Dialog „EON Core vergessen? Beim nächsten Übertragen werden alle Tauchgänge erneut gelesen; Duplikate werden erkannt.“ · **„Vergessen“** / „Abbrechen“. Die Tauchgänge bleiben. Ohne Geräte: „Noch kein Tauchcomputer verbunden.“
4. **Darstellung:** „System“ / „Hell“ / „Dunkel“ als Segmentknopf, sofort wirksam und gemerkt.
   **„Sprache“** *(neu 2026-12-04, T74)*: Zeile unter dem Segmentknopf, zeigt die Wahl („Wie Gerät“, „Deutsch“, „English“, „Español“); Antippen öffnet einen Dialog mit diesen vier Möglichkeiten. Sofort wirksam und gemerkt. Die Sprachnamen stehen immer in der eigenen Sprache. „Wie Gerät“ folgt der Gerätesprache, sonst Englisch.
   **„Einheiten“** *(neu 2026-12-17, T76; in v1.0 entfallen)*: Zeile unter „Sprache“, zeigt „Metrisch“ oder „Imperial“; Antippen öffnet einen Dialog mit beiden, darunter klein „m, bar, °C, kg“ bzw. „ft, psi, °F, lb“. Sofort wirksam und gemerkt.
5. **Daten:** „Logbuch sichern“, „Logbuch wiederherstellen“ (§5.12) – erscheinen mit T11.
6. **Hilfe:** **„Rundgang ansehen“** (§5.17, erste Zeile, T69), **„Fehler melden“** und **„Verbesserung vorschlagen“** (§5.14, ab 2026-11-24), „Diagnose-Logs teilen“ (§5.13) – erscheint mit T10.
7. **Über DiveDown:** *(geändert 2026-12-03, T71: Zeilen kleiner, Schrift 14 sp; reine Angaben höchstens 40 dp, antippbare Zeilen 48 dp hoch; Überschrift wie bisher; ohne Build-Nummer)* „Version 1.0.0“ · „libdivecomputer 0.9.0“ · „Lizenz: GPL-3.0-or-later“ · „Open-Source-Lizenzen“ (Lizenzseite, mit ODbL-Hinweis und Manrope-Lizenz) · „Datenschutzerklärung“ und „Quellcode“ öffnen den Browser (`url_launcher`; die App selbst braucht dafür kein Internet-Recht): https://wessleph.github.io/DiveDown/datenschutz/ und https://github.com/wessleph/DiveDown

### 5.12 Logbuch sichern / wiederherstellen
Einstieg: Einstellungen, Abschnitt **DATEN** mit „Logbuch sichern“ und „Logbuch wiederherstellen“ (§5.11).

**Sichern:** Info: „Erstellt eine Datei mit allen Tauchgängen. Speichere sie z. B. in „Dateien“ oder schicke sie dir per Mail.“ Dateiname „DiveDown-Sicherung-2026-11-22.divedown“.
Warnung (`warning`): „Die Datei ist nicht verschlüsselt und enthält Gesundheitsdaten (Puls).“ · **„Sicherung erstellen“** → System-Teilen-Dialog → „Sicherung erstellt“.

**Wiederherstellen:** Datei wählen (bis 200 MB) → Prüfen → Zusammenfassung: „Sicherung vom 20.12.2026 · 128 Tauchgänge“ → Dialog: „Dein aktuelles Logbuch wird ersetzt. Vorher wird automatisch eine Kopie angelegt.“ · **„Wiederherstellen“** / „Abbrechen“ → Fortschritt → „Wiederhergestellt“.

| Zustand | Text |
|---|---|
| Wiederherstellen läuft | Dialog mit Kreis und „Logbuch wird wiederhergestellt …“, wird vorgelesen. Er erscheint, bevor die Arbeit beginnt, und lässt sich nicht schließen; danach verschwindet er in jedem Fall *(T57)* |
| keine/fehlerhafte Sicherungsdatei | „Diese Datei ist keine gültige DiveDown-Sicherung.“ |
| Prüfsumme falsch | „Die Sicherung ist beschädigt und kann nicht verwendet werden.“ |
| neuere App-Version | „Diese Sicherung stammt aus einer neueren DiveDown-Version. Bitte aktualisiere die App zuerst.“ |
| Datei über 200 MB | „Die Datei ist zu groß für eine DiveDown-Sicherung.“ |
| Fehler beim Ersetzen, altes Logbuch und Kopie nicht lesbar | „Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch kann nicht gelesen werden. Lösche die App nicht und melde dich beim Entwickler.“ · „Logs an Entwickler senden“ *(T67.7)* |
| Fehler beim Ersetzen, altes Logbuch auch nicht zurückgeholt | „Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch konnte nicht zurückgeholt werden. Eine Kopie liegt noch auf diesem Gerät. Lösche die App nicht und melde dich beim Entwickler.“ · „Logs an Entwickler senden“ *(T64.8)* |
| Fehler beim Ersetzen | „Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch ist unverändert.“ · „Logs senden“ kommt mit T10 |

### 5.13 Diagnose-Logs teilen
Info: „Hilf bei der Fehlersuche: Schicke das Protokoll an den Entwickler. Es enthält keine Orte, Namen oder Gesundheitswerte.“
**Vorschau** (scrollbar, Monospace, die ersten 200 Zeilen und „… 1.240 weitere Zeilen“) · **„Teilen“** (öffnet den System-Dialog) · klein: „Am besten per Mail.“
- leer: „Noch keine Einträge im Protokoll.“

### 5.14 Feedback: Fehler melden, Verbesserung vorschlagen *(neu 2026-11-24, T35)*
Die App hat keine Internet-Berechtigung (security.md §4): Sie **sendet nichts selbst**, sondern bereitet einen **Mail-Entwurf** an `divedown-app@proton.me` vor, den die Mail-App des Handys öffnet. Der Nutzer sieht ihn vor dem Senden und kann ihn ändern oder verwerfen.

**„Fehler melden“** (eigene Seite, Titel „Fehler melden“):
- Textfeld **„Was ist passiert?“*** (mehrzeilig, Hinweis „z. B. Beim Übertragen vom EON Core bricht die App nach drei Tauchgängen ab.“; leer → „Bitte beschreibe kurz, was passiert ist.“)
- Schalter **„Diagnose-Protokoll anhängen“** (Standard an), darunter klein „Enthält keine Orte, Namen oder Gesundheitswerte.“ und der Link **„Protokoll ansehen“** (öffnet §5.13)
- Knopf **„Mail vorbereiten“**. Kleiner Text darunter: „Deine Mail-App öffnet sich mit der Nachricht an divedown-app@proton.me. Gesendet wird erst, wenn du dort auf Senden tippst.“
- Mail: Betreff „DiveDown: Fehler“, Text = Beschreibung, darunter eine Trennlinie und die Gerätedaten wie im Kopf des Diagnose-Protokolls (App-Version und Build, Betriebssystem, Modell, libdivecomputer). Mit Protokoll hängt die Datei `DiveDown-Diagnose-<Datum>.txt` an (wie bei „Diagnose-Logs teilen“).

**„Verbesserung vorschlagen“** (eigene Seite, Titel „Verbesserung vorschlagen“):
- Textfeld **„Deine Idee“*** (mehrzeilig, Hinweis „z. B. Ich würde gern die Sichtweite pro Tauchgang eintragen.“; leer → „Bitte beschreibe deine Idee kurz.“)
- Knopf **„Mail vorbereiten“** mit demselben kleinen Text. Mail: Betreff „DiveDown: Verbesserungsvorschlag“, Text = Idee plus Gerätedaten, kein Anhang.

| Zustand | Darstellung |
|---|---|
| keine Mail-App | Dialog „Keine Mail-App gefunden“ · „Schreib an divedown-app@proton.me.“ · **„Adresse kopieren“** (Snackbar „Adresse kopiert“) / „Schließen“ |
| Protokoll leer | Schalter ausgeblendet, Mail ohne Anhang |
| zurück aus der Mail-App | Die Seite bleibt mit dem Text offen (man weiß nicht, ob gesendet wurde) |

### 5.15 Statistik *(neu, abgenommen 2026-11-27, T39)*
*(geändert 2026-12-23, T80)* Eigener Tab **„Statistik“**. Reihenfolge: Weltkarte · drei Kacheln (Tauchgänge, unter Wasser, Länder) · **REKORDE** als eine Karte mit Icon, Tauchgang und Wert je Zeile · danach die Abschnitte 2 bis 4 je auf einer Karte. Punkt 1 „ÜBERBLICK“ entfällt damit, seine Regeln gelten weiter. Würde in einer Kachel ein Wort umbrechen (schmales Display, große Schrift), stehen die Kacheln untereinander, bei den Rekorden steht der Wert dann unter dem Namen.
 Alles wird beim Öffnen aus den Tauchgängen auf dem Gerät berechnet, offline, nichts davon gespeichert.
1. **ÜBERBLICK:** Tauchgänge · Zeit unter Wasser · **Tiefster Tauchgang** · **Längster Tauchgang** · **Kältestes Wasser** · **Länder** (aus den Katalog-Tauchplätzen; ausgeblendet, solange kein Tauchgang an einem Katalog-Platz liegt, T51.3). Die drei Rekorde zeigen den Wert groß und darunter „#42 · SS Thistlegorm“; Antippen öffnet den Tauchgang. Gleichstand: der frühere Tauchgang. Kältestes Wasser nur aus Tauchgängen mit Temperatur.
2. **PRO JAHR:** waagrechte Balken (Länge = Anzahl, `primary`), daneben Jahr und Zahl als Text; vorgelesen „2026: 12 Tauchgänge“.
3. **TAUCHPLÄTZE:** die 5 meistbesuchten mit „12×“. Gleiche Namen ohne Groß-/Kleinschreibung und Leerzeichen am Rand zählen zusammen; angezeigt wird die Schreibweise des neuesten Tauchgangs. Gleichstand: zuletzt besucht zuerst. Tauchgänge ohne Platz zählen nicht.
3a. **TAUCHPARTNER** *(neu 2026-12-17, T78)*: die 5 häufigsten mit „3×“, Guides als „Omar · Guide“. Gleichstand: zuletzt dabei zuerst. Gelöschte zählen mit und tragen „(gelöscht)“. Ohne Tauchpartner entfällt der Abschnitt.
4. **LUFTVERBRAUCH:** Ø-SAC der letzten 10 Tauchgänge mit Flaschendruck und Flaschengröße, als Linie (älteste links, `sac`), darunter „Ø 17,6 l/min · zuletzt 16,9 l/min“. Mit weniger als zwei solchen Tauchgängen statt der Linie: „Für den Verlauf braucht es mindestens zwei Tauchgänge mit Flaschendruck und Flaschengröße.“
5. **Leer:** „Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.“

### 5.16 Tauchgang teilen *(neu 2026-11-27, T43, Entwurf A mit Anpassungen)*
Ein Tauchgang wird als **Bild** geteilt, z. B. als Instagram-Story: eigenes Foto aus der Galerie im Hintergrund, darüber eine **Karte mit den Tauchangaben**. Die App erzeugt nur das Bild und übergibt es dem **Teilen-Menü des Systems**; welche App es bekommt (Instagram, WhatsApp, Mail …), wählt der Nutzer dort. Kein SDK von Instagram bzw. Meta, keine Internet-Berechtigung.

**Einstieg:** Im Tauchgang-Detail (§5.3) in der App-Leiste ein Icon **Teilen** (`share`), vorgelesen „Tauchgang teilen“. Öffnet die Seite **„Tauchgang teilen“** ohne Tab-Leiste.

**Seite „Tauchgang teilen“:**
1. **Vorschau** im Format **9:16**, so groß wie der Platz erlaubt, Ecken 14 dp. Hintergrund: das gewählte Foto, formatfüllend und mittig zugeschnitten; ohne Foto eine Fläche in `primary`.
2. **„Foto wählen“** öffnet die Fotoauswahl des Systems (Android Photo Picker, iOS PHPicker): **ein** Foto, **keine Berechtigung** für die Galerie. Mit Foto zusätzlich **„Foto entfernen“**. Das Foto bleibt nur im Speicher, solange die Seite offen ist, und wird nie in der App gespeichert.
3. **Größe:** Regler **50–100 %** in Schritten von 5, dazu Zusammenziehen mit zwei Fingern auf der Vorschau.
4. **Deckkraft:** Regler **0–100 %** in Schritten von 5. Wirkt nur auf den **weißen Hintergrund** der Karte, nie auf Schrift und Diagramm. **Unter 50 %** werden Schrift, Achsen und Kurve **weiß mit leichtem Schatten**, damit sie auf dem Foto lesbar bleiben.
5. **Position:** Karte mit dem Finger auf der Vorschau ziehen; sie bleibt immer ganz im Bild. Dazu die Knöpfe **„Oben“, „Mitte“, „Unten“** (waagrecht mittig), damit es auch ohne Ziehen geht (§7).
6. Hauptaktion **„Teilen“** (56 dp) unten, wie in §4.
Größe, Deckkraft und Position werden **gemerkt** (`app_meta` `share_card`, Text `scale,opacity,x,y`; die Position ist ein Anteil des freien Platzes im Bildrand, damit die Karte bei jeder Größe im Bild bleibt) und beim nächsten Teilen wieder verwendet. Standard: 100 %, 95 %, unten.
Aufteilung: Die Vorschau bekommt mindestens 55 % der Höhe (wenigstens 200 dp), die Bedienelemente darunter scrollen, ihre Beschriftungen stehen darüber. Zwei Finger überall auf der Vorschau ändern die Größe. Laden: Ladekreis; Tauchgang nicht gefunden: „Diesen Tauchgang gibt es nicht mehr.“ Ohne Platz und Nummer heißt die Karte „Tauchgang“.

**Die Karte** (Stil „Riff“, Ecken 12 dp, Hintergrund `surfaceRaised` mit der eingestellten Deckkraft, Schrift Manrope; immer im hellen Stil, auch im dunklen Modus, weil sie Teil eines Bildes ist):
- **Tauchplatz** (fehlt er: „Tauchgang #42“), darunter **Datum · #Nummer** („14.11.2026 · #42“)
- **Drei Kennzahlen:** max. Tiefe (`depth`) · Dauer · Wasser (min. Temperatur, `temperature`). Ohne Temperatur nur zwei Spalten.
- **Profil-Diagramm mit Achsen** wie §6, vereinfacht: Tiefenkurve in `depth` (Linie, Fläche darunter leicht gefüllt). **Y-Achse** Tiefe nach unten wachsend, 0 m oben, Gitterlinien und Beschriftung wie §6 (alle 10 m, bis 15 m alle 5 m), Einheit „m“ an der obersten Beschriftung. **X-Achse** Zeit in Minuten, 3–5 Marken in runden Schritten (z. B. 0, 15, 30, 45 min), Einheit „min“ an der letzten Marke. Achsen und Beschriftung in `onSurfaceMuted`. Keine weiteren Ebenen (kein Druck, Puls, NDL). Ohne Samples das geschätzte Rechteckprofil aus §5.3, gestrichelt, ohne Hinweistext.
- Unten rechts klein **„DiveDown“**.
- **Nie auf der Karte:** Koordinaten, Name des Tauchers, Notizen, Puls, NDL/Deko, Luftverbrauch, Seriennummer.

**Das Bild:** **1080 × 1920 px** PNG, unabhängig von der Bildschirmgröße gezeichnet; Karte und Schrift skalieren mit (bei 100 % Größe ist die Karte 88 % der Bildbreite breit, Achsenbeschriftung 30 px). Es wird **neu erzeugt**, deshalb gehen Metadaten des Fotos (Ort, Kamera, Zeit) nicht mit. Datei `DiveDown-<Datum>-<Nummer>.png` im Cache, beim nächsten Öffnen der Seite bzw. App-Start gelöscht. Geteilt wird nur das Bild, ohne Text.

| Zustand | Darstellung |
|---|---|
| Foto lässt sich nicht öffnen | Snackbar „Das Foto konnte nicht geöffnet werden.“, Vorschau bleibt wie vorher |
| Auswahl abgebrochen | nichts ändert sich |
| Bild wird erzeugt | Knopf „Teilen“ zeigt einen Fortschrittskreis, ist gesperrt |
| Teilen gescheitert | Snackbar „Teilen hat nicht geklappt. Versuch es noch einmal.“ |
| zurück aus dem Teilen-Menü | Seite bleibt offen (man weiß nicht, ob geteilt wurde) |

**Barrierefreiheit:** Die Vorschau wird vorgelesen als „Vorschau: Tauchangaben auf Foto“ bzw. „… auf farbiger Fläche“; die Karte als „Tauchangaben, Position unten, Größe 100 %“. Regler lesen ihren Wert vor („Deckkraft 60 Prozent“). Ziehen und Zusammenziehen sind nie der einzige Weg (Knöpfe und Regler).

### 5.17 Rundgang *(neu, abgenommen 2026-12-03, T69)*
Ein paar Seiten zum Durchwischen stellen einmal alle Funktionen vor. In der App heißt das **„Rundgang“**.

**Entscheidungen (2026-12-03):** Seiten statt Hinweisen an den Knöpfen · nach dem Anlegen des Tauchers · überspringbar · später in den Einstellungen wieder zu sehen · nach einem Update erscheint nichts von selbst.

**Zwei Einstiege:**
| | Erste Nutzung | Einstellungen |
|---|---|---|
| Weg | „Los geht’s“ (§5.1) → Rundgang | HILFE → **„Rundgang ansehen“** → Rundgang |
| Knopf oben rechts (Seiten 1–5) | **„Überspringen“** | **„Schließen“** |
| Ende | leeres Logbuch | zurück zu den Einstellungen |

**„Einmal“:** Der Rundgang startet nur durch „Los geht’s“. Dafür wird **nichts gespeichert**. Wird die App mitten im Rundgang beendet, öffnet sie beim nächsten Mal das Logbuch. Ebenso nach einem Update oder nach „Logbuch wiederherstellen“.

**Aufbau jeder Seite** (ohne Tab-Leiste, Stil „Riff“):
1. Oben links **„Zurück“** (Pfeil, ab Seite 2), oben rechts „Überspringen“ bzw. „Schließen“ (auf Seite 6 keiner von beiden).
2. Mitte, scrollbar: großes Icon auf einer Fläche in `surfaceTint` (nur Schmuck, nicht vorgelesen), Titel, darunter Punkte mit Icon, fettem Stichwort und ein bis zwei kurzen Sätzen. Höchstens 560 dp breit.
3. Unten, immer sichtbar: **„1 von 6“** und der Knopf **„Weiter“** (56 dp), auf Seite 6 **„Fertig“**.

Blättern geht durch Wischen oder mit „Weiter“ und „Zurück“. Die Zurück-Taste von Android blättert eine Seite zurück; auf Seite 1 wirkt sie wie „Überspringen“ bzw. „Schließen“. Die Tastatur von „Willkommen“ ist zu.

**Texte:**
| Seite | Titel | Punkte |
|---|---|---|
| 1 | **Tauchgänge eintragen** | **Tauchcomputer** *(T80)*: „Tippe im Logbuch oben rechts auf das Plus und übertrage deine Tauchgänge per Bluetooth.“ · **Apple Health** (nur iPhone): „Importiere Tauchgänge deiner Apple Watch. Benötigt iOS 17 oder neuer.“ · **FIT-Datei:** „Importiere Dateien aus der Suunto-App oder von Garmin.“ · **Von Hand** *(T80)*: „Tippe im Logbuch oben rechts auf das Plus und dann auf ‚Manuell eintragen‘.“ Reihenfolge wie im Blatt hinter dem Plus *(T82)*. |
| 2 | **Logbuch und Statistik** | **Logbuch:** „Hier stehen alle deine Tauchgänge, der neueste oben. Tippe auf einen Tauchgang, um alle Angaben zu sehen.“ · **Statistik** *(T80)*: „Unter ‚Statistik‘ siehst du deine Offline-Weltkarte, Rekorde, Jahre und Tauchplätze.“ |
| 3 | **Dein Tauchprofil** | „Bei Tauchgängen mit aufgezeichneten Messwerten kannst du mehr sehen:“ **Werte:** „Tippe auf die Kurve, um Tiefe und andere Werte zu diesem Zeitpunkt zu sehen.“ · **Ebenen:** „Blende Temperatur, Flaschendruck, Luftverbrauch oder Puls ein, wenn es diese Werte gibt.“ · **Vollbild:** „Tippe auf ‚Vollbild‘. Mit zwei Fingern vergrößerst du die Kurve.“ · klein: „Alle Werte sind nur zur Anzeige.“ |
| 4 | **Tauchgang teilen** | **Bild erstellen:** „Öffne einen Tauchgang und tippe oben auf das Teilen-Symbol.“ · **Eigenes Foto:** „Wähle ein Foto als Hintergrund und schiebe die Karte mit den Tauchangaben an die richtige Stelle.“ · **Teilen:** „Du entscheidest, mit welcher App du das Bild verschickst.“ |
| 5 | **Ausrüstung und Tauchpartner** *(bis T78: „Deine Ausrüstung“)* | **Anlegen:** „Trage deine Ausrüstung in den Einstellungen ein.“ · **Standard:** „Teile mit ‚Standard‘ kommen automatisch in neue Tauchgänge.“ · **Blei:** „Trage dein Blei beim Tauchgang ein. Beim nächsten Mal am selben Platz siehst du, wie viel es war.“ · **Tauchpartner** *(neu 2026-12-17, T78)*: „Trage beim Tauchgang ein, wer dabei war. Neue Personen legst du dort als Buddy oder Guide an.“ |
| 6 | **Sichern und Hilfe** | **Sichern:** „Deine Daten liegen nur auf diesem Gerät. Tippe in den Einstellungen (Zahnrad unter ‚Profil‘) regelmäßig auf ‚Logbuch sichern‘.“ *(T80)* · **Wiederherstellen:** „Mit ‚Logbuch wiederherstellen‘ holst du eine Sicherung zurück, auch auf einem neuen Handy.“ · **Hilfe:** „In den Einstellungen unter HILFE kannst du einen Fehler melden, eine Verbesserung vorschlagen oder diesen Rundgang noch einmal ansehen.“ |

**Zustände:**
| Zustand | Darstellung |
|---|---|
| leer, ladend, Fehler, offline | entfallen: feste Texte, kein Netz, keine Datenbank |
| Apple Health | Punkt nur auf dem iPhone und nur, wenn der Import (§5.5) die Kachel zeigt, also auch unter iOS 15 und 16. Bis das bekannt ist, fehlt der Punkt |
| Datei „Teilen → DiveDown“ während des Rundgangs | wie bisher die FIT-Vorschau; der Rundgang ist beendet |
| Speichern bei „Los geht’s“ scheitert | wie bisher Dialog auf „Willkommen“, kein Rundgang |
| doppelt auf „Los geht’s“, „Weiter“, „Zurück“ oder „Fertig“ getippt (auch Zurück-Taste) | keine doppelte Seite, kein Fehler. Nach dem Blättern zählt 400 ms lang kein weiterer Tipp darauf; „Überspringen“, „Schließen“ und Wischen gehen immer *(T70)* |

**Barrierefreiheit und Platz:** bis 200 % Schrift und ab 320 dp kein Überlauf, nichts abgeschnitten; der Text scrollt, „Weiter“ bleibt sichtbar. Jede Seite beginnt oben. Knöpfe mindestens 48 dp groß, 8 dp Abstand. Nur die sichtbare Seite wird vorgelesen; beim Blättern wird „Seite 2 von 6“ angesagt. Der Titel ist als Überschrift markiert, jeder Punkt wird als ein Element vorgelesen. Mit „Bewegung reduzieren“ wechselt „Weiter“ ohne Animation. Hell und dunkel mit den Farben aus §1. Quer und Tablet sind nicht eigens gestaltet, laufen aber nicht über.

Namen von Knöpfen im Text stimmen mit den echten Knöpfen überein (T69.14). Neue Pakete, Rechte oder gespeicherte Daten braucht der Rundgang nicht; `design.md`, `security.md` und die Datenschutzerklärung bleiben deshalb unverändert.

## 6. Profil-Diagramm
- **X-Achse:** Zeit (min). **Y-Achse:** Tiefe, **nach unten wachsend** (0 m oben), Gitter alle 10 m (bis 15 m max. Tiefe alle 5 m), bei Imperial alle 20 ft (bis 50 ft alle 10 ft, über 160 ft alle 50 ft; Achse mindestens 20 ft) auf runden Fuß-Werten, auch im Teilen-Bild *(T76)*, Beschriftung in `onSurfaceMuted`.
- Tiefenkurve in `depth` als Fläche mit Verlauf (oben 5 %, unten 42 % Deckkraft) und Linie 2 dp.
- **Zuschaltbare Ebenen** (Chips über dem Diagramm, Zustand wird gemerkt) *(geändert 2026-11-27, T37: „NDL“ entfällt, weil die meisten Tauchcomputer keine Nullzeit mitschicken und der Chip dann nichts tut; „Luft“ heißt „Flaschendruck“, „SAC“ heißt „Luftverbrauch“)*: **Temperatur** (rechte Achse, `temperature`) · **Flaschendruck** (rechte Achse, `pressure`, gestrichelt und „Flaschendruck (geschätzt)“ wenn geschätzt; pro Flasche eine Linie) · **Luftverbrauch** (SAC, eigene Achse, Stufenlinie über 1-min-Abschnitte, **nur mit gemessenem Druck**; geschätzt wäre sie eine waagrechte Linie ohne Aussage) · **Puls** (nur bei Watch, eigene Achse in `accent`; Watch-Tauchgänge haben keine Luft-Kurve; ist an, wenn es keine Luft gibt; Werte-Feld „Puls 95 /min“, T6.11).
  Immer höchstens **zwei rechte Achsen** gleichzeitig. Jede rechte Achse zeigt ihren kleinsten und größten Wert, Druck, Luftverbrauch und Puls mit Einheit („203 bar“/„0 bar“, „24,3 l/min“/„0 l/min“, „140 /min“). Die Beschriftungen passen neben das Diagramm und überlappen sich nicht (T55.1–T55.3). Bei einer dritten schaltet die älteste automatisch ab, mit kurzem Hinweis.
- **Ereignisse** auf der Kurve: Warnungen als **Dreieck** in `error`, sonst als Punkt in `primary` (T52.1), beide mit einem **Rand in `surface`**, damit sie sich von der Kurve abheben (T54.3). Tippt man höchstens 16 dp waagrecht neben ein Ereignis, springt der Zeitpunkt auf das Ereignis, und das Werte-Feld zeigt oben eine Zeile mit dem Text, bei Warnungen mit Warn-Dreieck (z. B. „⚠ Aufstieg zu schnell“). Weiter weg getippt gibt es keine Ereignis-Zeile (T52.2). Mehrere Ereignisse am selben Messpunkt stehen untereinander, jede Art einmal (T54.5). Gezoomt zählen nur Ereignisse im sichtbaren Ausschnitt (T54.6), nur sie werden gezeichnet (T56.5).
- **Antippen/Ziehen (Wunsch vom 2026-11-22):** senkrechte Linie und Punkt auf der Kurve. Das **Werte-Feld unter dem Diagramm** zeigt immer die Werte dieses Moments; vor dem ersten Tippen steht die Linie beim tiefsten Punkt.
  Werte: **Zeit · Tiefe · Temperatur · NDL · Umgebungsdruck · Luft jetzt** (l/min in dieser Tiefe) und darunter zwei eigene Zeilen über die volle Breite: **„Noch in der Flasche“** (z. B. „ca. 142 bar“) und **„Bisher verbraucht“** (z. B. „ca. 696 l“, Liter an der Oberfläche). Bei Schätzung folgt eine kleine Zeile „Luftwerte geschätzt aus Start- und Enddruck (200 → 60 bar, 12 l)“.
  - **Gemessen**, wenn der Tauchcomputer Druck-Samples liefert: Druck aus den Samples, verbraucht = (Startdruck − Druck) × Volumen, „Luft jetzt“ aus dem SAC der laufenden Minute × Umgebungsdruck.
  - **Geschätzt**, wenn nur Start- und Enddruck bekannt sind (z. B. EON Core ohne Sender, Druck von Hand eingetragen): Der Gesamtverbrauch (Start − Ende) × Volumen wird nach **Zeit × Umgebungsdruck** (1 + Tiefe/10 bar) auf den Tauchgang verteilt. „Luft jetzt“ = Ø-SAC × Umgebungsdruck. Gekennzeichnet durch die kleine Zeile im Werte-Feld und „Luft (geschätzt)“ am Chip.
  - **Ohne Druckangaben** steht im Werte-Feld statt der Luftwerte der Link **„Start- und Enddruck eintragen“** (öffnet Bearbeiten). Ohne Flaschengröße: „Flaschengröße eintragen“.
- **Vollbild/Querformat:** Pinch-Zoom und Verschieben auf der Zeitachse, Doppeltipp setzt zurück.
  *(Ausgestaltet 2026-11-23, T27.)* Knopf **„Vollbild“** neben „Als Tabelle anzeigen“, nur bei Tauchgängen mit Messpunkten. Die Vollbild-Seite liegt über der Tab-Leiste, dreht ins **Querformat** und blendet die Systemleisten aus (Wischen vom Rand holt sie kurz zurück). Oben: **„Schließen“** (X) und „#42 · Tauchplatz“, daneben die Ebenen-Chips in einer Zeile, die sich seitlich schieben lässt; das Diagramm behält so auch auf kleinen Displays mindestens 150 dp (T64.1). Links das Diagramm über die volle Höhe, rechts das Werte-Feld (scrollbar). Ein Finger tippt/zieht wie bisher den Zeitpunkt; **zwei Finger** zoomen (mind. 2 min sichtbar) und verschieben; **Doppeltipp** zeigt den ganzen Tauchgang. Gezoomt steht über dem Diagramm der Ausschnitt, z. B. „11:40 – 35:00“. Die Tiefenachse bleibt fest. Beim Schließen kehren Ausrichtung und Systemleisten zurück.
- **Barrierefreiheit:** Das Diagramm hat ein Semantics-Label mit Zusammenfassung („Tiefenprofil: max. 24,1 m nach 4 min, Dauer 60 min“). Das Werte-Feld ist eine Live-Region. Darunter liegt der Link **„Als Tabelle anzeigen“** (Minutenwerte mit Spaltenköpfen; nur Spalten, für die es Werte gibt, auch Puls; T55.4, T55.5). Kein Wert und kein Spaltenkopf bricht um; wird die Tabelle breiter als das Display, lässt sie sich seitlich schieben (T56.1). Eine Zeile wird als Ganzes vorgelesen: „Zeit 1:00, Tiefe 10,0 m, …“ (T56.2).
- Nicht verbindliche Werte: Unter dem Werte-Feld steht „Werte vom Tauchcomputer, nur zur Anzeige.“, bei Schätzung ergänzt um „Luft ist geschätzt, weil kein Flaschendruck aufgezeichnet wurde.“ (Constitution §5)

## 7. Barrierefreiheit (Pflicht)
- Kontrast WCAG AA: Text ≥ 4,5:1, Kurven und Icons ≥ 3:1. Gilt für beide Themes und alle Tokens in §1.
- Touch-Ziele ≥ 48 dp, Hauptaktionen 56 dp, Abstand zwischen Zielen ≥ 8 dp.
- Dynamische Schrift bis 200 % ohne abgeschnittene Texte.
- Screenreader (VoiceOver/TalkBack): Jedes Icon-Element hat ein Label. Listenzeilen werden als ein Element vorgelesen („12. August, 18,4 Meter, 47 Minuten, vom Tauchcomputer“).
- Mit „Bewegung reduzieren“ entfallen Radar-Animation und Hervorhebungs-Animationen.
- Nichts wird nur über Farbe ausgedrückt (§1).

## 8. Layouts
| Format | Layout |
|---|---|
| Smartphone hoch (Standard) | wie beschrieben, einspaltig |
| Smartphone quer | Detail: Diagramm links (60 %), Kennzahlen rechts. Vollbild-Diagramm bevorzugt quer. Listen einspaltig mit breiterer Sparkline. |
| Tablet (≥ 840 dp) | Liste und Detail nebeneinander (Logbuch links 360 dp, Detail rechts). Navigation als seitliche Leiste statt unten. |
| Kleine Displays (< 360 dp) | Kennzahlen-Raster einspaltig |

## 9. Texte und Ton
- Du-Form, kurz, ohne Fachjargon. Fehlertexte sagen **was passiert ist** und **was du tun kannst**.
- Einheitliche Begriffe: „Tauchgang“ (nicht Dive), „Tauchcomputer“, „Logbuch“, „Flasche“, „Luftverbrauch (SAC)“, „Sicherung“.
- Alle Texte kommen aus `app_de.arb`, `app_en.arb` und `app_es.arb`, nichts ist hart im Code *(T74)*. Deutsch ist die Vorlage.
- Englisch: „you“, kurz und freundlich; Begriffe „dive“, „dive computer“, „logbook“, „tank“, „air consumption (SAC)“, „backup“.
- Spanisch: Tú-Form, Wortwahl wie in Spanien (gilt auch für es-MX usw.); „inmersión“, „ordenador de buceo“, „bitácora“, „botella“, „consumo de aire (SAC)“, „copia de seguridad“.
- Dateinamen: `DiveDown-Sicherung-…` / `DiveDown-Backup-…` / `DiveDown-Copia-…`, `DiveDown-Diagnose-…` / `DiveDown-Diagnostics-…` / `DiveDown-Diagnostico-…` (ohne Akzente). Der Betreff der Feedback-Mail folgt der App-Sprache, der technische Teil darunter bleibt gleich.
