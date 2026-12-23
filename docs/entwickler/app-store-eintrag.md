# App-Store-Eintrag (Version 1.0 bis 1.4)

Vorlage für App Store Connect → *DiveDown* → *Distribution*. Entscheidung: öffentlich und kostenlos (ADR 0008, Nachtrag 2026-11-29). Hauptsprache **Deutsch**; nur die Hinweise für Apples Prüfung sind auf Englisch. Ab Version 1.1 zusätzlich Englisch und Spanisch: Abschnitt 8.
Längen in Klammern: Grenze von Apple. Felder mit ⚠️ entscheidet der Projektinhaber.

## 1. App-Informationen (gilt für alle Versionen)
| Feld | Wert |
|---|---|
| Name (30) | `DiveDown` (in App Store Connect schon angelegt) |
| Untertitel (30) | `Tauch-Logbuch, ganz offline` (27) |
| Hauptkategorie | **Sport** |
| Zweite Kategorie | **Gesundheit und Fitness** (entschieden 2026-12-01; passt wegen Apple Health) |
| Datenschutz-URL | https://wessleph.github.io/DiveDown/datenschutz/ |
| Inhaltsrechte | *Ja, enthält Inhalte Dritter* (Tauchplatz-Katalog aus OpenStreetMap, ODbL, mit Quellenangabe in der App) und *Ja, ich habe die Rechte* |
| Altersfreigabe | alle Fragen **Nein / Keine** (keine Gewalt, kein Glücksspiel, kein Austausch mit anderen, keine Werbung, kein Webzugang, keine medizinischen Behandlungsinfos) → voraussichtlich **4+**. Das Logbuch zeigt Messwerte, gibt aber keine Ratschläge; deshalb auch bei „Medizinische oder Behandlungsinformationen“ *Nein* |
| Lizenzvertrag | Apples Standard-EULA (ADR 0008) |

## 2. Preis und Verfügbarkeit
| Feld | Wert |
|---|---|
| Preis | **Kostenlos** |
| Länder | **alle** (entschieden 2026-12-01). Version 1.0 war nur auf Deutsch; ab 1.1 App und Eintrag auf Deutsch, Englisch und Spanisch (Abschnitt 8) |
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
`Tauchen,Logbuch,Tauchgang,Tauchcomputer,Scuba,Tauchprofil,Dive,Tauchplatz,Luftverbrauch`
(87 Bytes; „Name“ und Kategorie zählen ohnehin mit. Keine Markennamen wie Suunto, Garmin, Apple Watch: Apple lehnt das nach Richtlinie 2.3.7 ab.) „Freediving“ gestrichen (2026-12-02): Die App hat nichts für Apnoe.

**Neuerungen:** bei 1.0 nicht nötig.

**Support-URL:** https://wessleph.github.io/DiveDown/support/ (`docs/support.md`: Kontakt-Mail, „Fehler melden“ in der App, GitHub-Issues, häufige Fragen)
**Marketing-URL:** leer oder https://github.com/wessleph/DiveDown

**Copyright:** `2026 Philipp Wessler`

**Screenshots:** nur 6,9 Zoll nötig (1320 × 2868), Apple verkleinert für kleinere iPhones. Quelle: Artefakt `app-store-screenshots` aus `screenshots.yml` (T45), Reihenfolge 01–05. Kein iPad (T44).

**Build:** der aktuelle aus TestFlight (Stand 2026-12-02: Build 238 aus `c129739`).

## 5. Hinweise für Apples Prüfung (App Review Information, Englisch)
- Anmeldung nötig: **Nein**.
- Kontakt: Name, Telefon, Mail des Projektinhabers (nur für Apple sichtbar).
- **Demo-Video:** keins (2026-12-01: kein iPhone zur Hand). Stattdessen bekommt Apple eine FIT-Beispieldatei, damit sich ein Import ohne Hardware prüfen lässt. Fragt Apple trotzdem nach einem Video (Richtlinie 2.1, „Information Needed“), ein iPhone aus der Familie mit TestFlight leihen und das Laden vom EON Core aufnehmen.
- Notizen:

> DiveDown is a free, offline dive log. No account, no server, no tracking.
>
> How to test without a dive computer: on first start enter any name and tap "Los geht’s". A short tour of six pages follows; tap "Überspringen" (skip) at the top right. In the logbook tap the button "Manuell eintragen" (manual entry) to log a dive (the app is in German only). The logbook, dive profile, statistics and "share dive as image" all work with manually entered dives.
>
> Bluetooth: used only to download dives from a dive computer (tested with Suunto EON Core). Without a dive computer the app finds no device; this is expected.
>
> Apple Health (HealthKit): read-only. DiveDown imports underwater dives recorded by an Apple Watch (depth, water temperature, heart rate). It never writes to Apple Health and stores everything on the device. Without such dives in Health the import shows "no dives found".
>
> FIT files: dives exported from the Suunto or Garmin apps can be imported. Sample file to test the import without hardware (download in Safari, then Import > "FIT-Datei" and pick it in Files): https://github.com/wessleph/DiveDown/raw/main/test/fixtures/fit/005_oc-trimix-two-deco-gases.fit
>
> Source code (GPL-3.0): https://github.com/wessleph/DiveDown

Vor dem Einreichen die Wege in den Notizen („Los geht’s“, „Überspringen“, Knopf „Manuell eintragen“ im Logbuch) gegen den aktuellen Build prüfen.

## 6. Einreichen
1. Screenshots hochladen, Build wählen, Abschnitte 1–5 ausfüllen.
2. *Versionsfreigabe:* **manuell** (entschieden 2026-12-01): nach der Freigabe durch Apple selbst veröffentlichen, z. B. zu Weihnachten.
3. *Zur Prüfung einreichen.* Die Prüfung dauert meist 1–2 Tage; rund um die Feiertage länger (Roadmap, harte Termine).

## 7. Stand
- 2026-12-02: Version 1.0 mit Build 238 eingereicht, „Waiting for Review“ (laut Projektinhaber). Versionsfreigabe manuell. Altersfreigabe 4+. Am iPhone nicht geprüft; ein Tester prüft Build 238 in TestFlight vor der Veröffentlichung.
- Screenshots: Lauf 46972066518, zweiter Versuch (beim ersten kam der Simulator-Build nicht zustande). Vor dem Hochladen den Alphakanal entfernt; hochgeladen im Media Manager unter 6,9 Zoll.
- 2026-12-03: Apple hat Version 1.0 (Build 238) genehmigt, vom Projektinhaber veröffentlicht, Status „Ready for Distribution“ (laut Projektinhaber). Ein Test auf dem iPhone ist nicht gemeldet.
- 2026-12-04: Version 1.1 mit Build 249 (`4f9caca`, iOS-Release-Lauf 47408389129) eingereicht, „Waiting for Review“ (laut Projektinhaber). Eintrag auf Deutsch, Englisch (U.K., Australia, Canada) und Spanisch (Spain, Mexico) mit den Texten aus Abschnitt 8 und den Bildern aus Screenshot-Lauf 47395993730 (Alphakanal entfernt). **English (U.S.) fehlt:** Der Bild-Upload scheiterte dort ohne Fehlermeldung, bei allen anderen Sprachen ging er mit denselben Dateien. Mit der nächsten Version erneut versuchen. Build 249 vor dem Einreichen nicht auf einem iPhone geprüft (nicht gemeldet).
- 2026-12-22: Version 1.3 mit Build 272 (`fce7725`, iOS-Release-Lauf 50564883777) ist im App Store veröffentlicht (laut Projektinhaber). Tag der Einreichung und der Freigabe nicht gemeldet.
- 2026-12-23: Version 1.3.1 mit Build 276 (`1360c46`, iOS-Release-Lauf 51207951157) ist bei Apple eingereicht (laut Projektinhaber). Am selben Tag vor der Freigabe zurückgezogen und durch 1.4 ersetzt; 1.3.1 war nie im Store.
- 2026-12-23: Version 1.4 mit Build 282 (`b510d1b`, iOS-Release-Lauf 51323119819, CI-Lauf 51322821896 grün) ist bei Apple eingereicht (laut Projektinhaber). Am selben Tag kurz zurückgezogen, um die Notizen für Apples Prüfung auf Abschnitt 11 zu aktualisieren (sie standen noch auf dem Stand vor 1.3.1), und wieder eingereicht. Freigabe noch offen. Vor dem Einreichen nicht geprüft: Ocean am iPhone, Tauchgang einer echten Ocean, EON Core mit dem geänderten `hdlc.c`.

## 8. Version 1.1: Eintrag auf Deutsch, Englisch und Spanisch (T75)
Seit 1.1 zeigt die App Deutsch, Englisch oder Spanisch, je nach Sprache des iPhones; sonst Englisch (ADR 0009). Der Eintrag im App Store bekommt dieselben drei Sprachen. **Hauptsprache bleibt Deutsch.** Ein Land ohne passende Sprache des Eintrags zeigt nach Apples Regeln eine der vorhandenen, notfalls die Hauptsprache. Deshalb Englisch in vier und Spanisch in zwei Varianten mit gleichem Text anlegen (Englisch Australien und Kanada ergänzt 2026-12-04). Die spanischen Texte soll eine Person mit Spanisch als Muttersprache gegenlesen (ADR 0009); die App sagt „ordenador de buceo“ wie in Spanien.

### 8.1 Sprachen anlegen (App Store Connect, englische Oberfläche)
1. *Apps* → *DiveDown* → links unter *General* **App Information**. Oben rechts im Sprachmenü (zeigt „German“) **Add Language** wählen.
2. Nacheinander anlegen: **English (U.S.)**, **English (U.K.)**, **English (Australia)**, **English (Canada)**, **Spanish (Spain)**, **Spanish (Mexico)**.
3. In jeder Sprache auf der Seite *App Information* **Name** und **Subtitle** eintragen (8.3, 8.4), dazu die *Privacy Policy URL* (gleiche URL). **Save**.
4. Links unter *iOS App* die Version **1.1** öffnen (bzw. mit **+** neben *iOS App* anlegen). Oben rechts wieder die Sprache wählen und je Sprache ausfüllen: **Promotional Text**, **Description**, **Keywords**, **Support URL**, **Marketing URL**, **What’s New in This Version**.
5. Screenshots je Sprache unter *Previews and Screenshots* → **iPhone 6.9" Display** hochladen (8.6). Ohne eigene Bilder nimmt Apple die der Hauptsprache, also die deutschen.
6. Dann wie in Abschnitt 6: Build wählen, *App Review Information* mit den Notizen aus 8.5, **Add for Review** → **Submit for Review**.

Längen geprüft per Skript (Zeichen; Stichwörter in Bytes, „á“ zählt zwei). Grenzen: Name und Untertitel 30, Werbetext 170, Beschreibung 4000, Stichwörter 100 Bytes, Neuerungen 4000.

### 8.2 Deutsch (ergänzt Abschnitt 4)
Name, Untertitel, Werbetext und Stichwörter wie in Abschnitt 4. In der Beschreibung unter „TAUCHGÄNGE ANSEHEN“ eine Zeile ergänzen:
> • Auf Deutsch, Englisch und Spanisch, passend zur Sprache deines iPhones

**Neuerungen (What’s New):**
> • DiveDown spricht jetzt auch Englisch und Spanisch. Die App folgt der Sprache deines iPhones; in den Einstellungen unter „Sprache“ kannst du sie selbst wählen.
> • Tauchgänge werden automatisch nummeriert. Die Nummer des ersten Tauchgangs stellst du in den Einstellungen ein.
> • Ein kurzer Rundgang zeigt alle Funktionen. Er erscheint nach dem ersten Start, und du kannst ihn jederzeit in den Einstellungen unter „Rundgang ansehen“ öffnen.
> • Schlägt eine Änderung fehl, sagt die App es jetzt.

### 8.3 English (U.S., U.K., Australia, Canada)
| Feld | Wert |
|---|---|
| Name | `DiveDown` |
| Subtitle | `Scuba dive log, fully offline` |

**Promotional Text:**
> Your scuba logbook: get dives from your dive computer, FIT files or Apple Health, view profiles and share them as an image. No account, no ads.

**Description:**
> DiveDown is a scuba dive log for you, your family and your friends. Everything stays on your iPhone: no account, no server, no ads, no tracking.
>
> GET YOUR DIVES IN
> • Straight from your dive computer over Bluetooth (tested with the Suunto EON Core)
> • From FIT files, for example from the Suunto app or from Garmin
> • From Apple Health: dives from your Apple Watch with depth, water temperature and heart rate
> • Or enter them by hand
> DiveDown recognises dives it already has and only loads the new ones.
>
> LOOK AT YOUR DIVES
> • Profile with depth, temperature, tank pressure, heart rate and air consumption
> • Compare dives with each other
> • Statistics across all your dives
> • Dive site with suggestions from a built-in catalogue of about 5,400 sites worldwide, offline too
> • Weights, visibility, current, notes, rating and your equipment for each dive
> • In English, German and Spanish, following the language of your iPhone
>
> SHARE AND BACK UP
> • Share a dive as an image, with a photo as background if you like, for example for an Instagram story. The photo’s location and camera data are not passed on.
> • Back up your whole logbook as a file and restore it
>
> PRIVACY
> DiveDown only reads from Apple Health, never writes to it, and stores everything locally. Data only leaves your device when you send a backup, an image or an error report yourself.
>
> DiveDown is a private open-source project under the GPL-3.0. The source code is on GitHub: https://github.com/wessleph/DiveDown
> The dive site catalogue contains data from OpenStreetMap (ODbL).
>
> DiveDown does not replace a dive computer or dive training. Do not plan your dives with the app.

**Keywords:** `logbook,diving,diver,dive computer,dive profile,dive site,air consumption,divelog,underwater,nitrox`

**What’s New in This Version:**
> • DiveDown now speaks English and Spanish as well as German. The app follows the language of your iPhone; you can also choose it in Settings under “Language”.
> • Dives are numbered automatically. Set the number of your first dive in Settings.
> • A short tour shows all functions. It starts after the first launch, and you can open it any time in Settings under “Take the tour”.
> • If a change fails, the app now tells you.

**Support URL / Marketing URL:** wie in Abschnitt 4 (die Seiten sind deutsch).

### 8.4 Español (Spain und Mexico)
| Feld | Wert |
|---|---|
| Name | `DiveDown` |
| Subtitle | `Bitácora de buceo sin conexión` |

**Promotional Text:**
> Tu bitácora de buceo: inmersiones desde el ordenador de buceo, archivos FIT o Apple Health. Ve los perfiles y compártelos como imagen. Sin cuenta, sin anuncios.

**Description:**
> DiveDown es una bitácora de buceo para ti, tu familia y tus amigos. Todo se queda en tu iPhone: sin cuenta, sin servidor, sin anuncios, sin seguimiento.
>
> TRAE TUS INMERSIONES
> • Directamente desde el ordenador de buceo por Bluetooth (probado con el Suunto EON Core)
> • Desde archivos FIT, por ejemplo de la app de Suunto o de Garmin
> • Desde Apple Health: inmersiones de tu Apple Watch con profundidad, temperatura del agua y pulso
> • O añádelas a mano
> DiveDown reconoce las inmersiones que ya tiene y solo carga las nuevas.
>
> MIRA TUS INMERSIONES
> • Perfil con profundidad, temperatura, presión de la botella, pulso y consumo de aire
> • Compara inmersiones entre sí
> • Estadísticas de todas tus inmersiones
> • Punto de inmersión con sugerencias de un catálogo integrado de unos 5.400 puntos en todo el mundo, también sin conexión
> • Lastre, visibilidad, corriente, notas, valoración y tu equipo en cada inmersión
> • En español, inglés y alemán, según el idioma de tu iPhone
>
> COMPARTE Y GUARDA
> • Comparte una inmersión como imagen, si quieres con una foto de fondo, por ejemplo para una historia de Instagram. La ubicación y los datos de la cámara de la foto no se comparten.
> • Guarda toda tu bitácora en un archivo y restáurala
>
> PRIVACIDAD
> DiveDown solo lee de Apple Health, nunca escribe en ella, y guarda todo en el dispositivo. Los datos solo salen de tu dispositivo cuando tú mismo envías una copia de seguridad, una imagen o un informe de error.
>
> DiveDown es un proyecto privado de código abierto bajo la GPL-3.0. El código fuente está en GitHub: https://github.com/wessleph/DiveDown
> El catálogo de puntos de inmersión contiene datos de OpenStreetMap (ODbL).
>
> DiveDown no sustituye a un ordenador de buceo ni a una formación de buceo. No planifiques tus inmersiones con la app.

**Keywords:** `inmersión,buzo,ordenador de buceo,submarinismo,perfil,punto de inmersión,consumo de aire,nitrox`

**What’s New in This Version:**
> • DiveDown ahora también habla inglés y español. La app sigue el idioma de tu iPhone; también puedes elegirlo en Ajustes, en «Idioma».
> • Las inmersiones se numeran automáticamente. El número de tu primera inmersión se ajusta en Ajustes.
> • Un breve recorrido muestra todas las funciones. Aparece tras el primer inicio y puedes abrirlo cuando quieras en Ajustes, en «Ver el recorrido».
> • Si un cambio falla, la app ahora te lo dice.

**Support URL / Marketing URL:** wie in Abschnitt 4.

### 8.5 Notizen für Apples Prüfung ab 1.1 (ersetzen den Absatz „How to test“ in Abschnitt 5)
> How to test without a dive computer: the app follows the device language (English, German or Spanish; otherwise English). On first start enter any name and tap "Let’s go". A short tour of six pages follows; tap "Skip" at the top right. In the logbook tap "Add manually" to log a dive. The logbook, dive profile, statistics and "share dive as image" all work with manually entered dives. If the device is set to Spanish or German, the labels are in that language; Settings > "Language" switches the app to English.

Bei den FIT-Dateien heißt der Weg auf Englisch Import > "FIT file". Der Rest von Abschnitt 5 bleibt. Vor dem Einreichen die Wege gegen den aktuellen Build prüfen.

### 8.6 Screenshots
Workflow `screenshots.yml` (von Hand starten): ein Build, je fünf Bilder in `build/screenshots/de`, `en` und `es` im Artefakt `app-store-screenshots`. Das Demo-Logbuch nennt die Ausrüstung in der jeweiligen Sprache, die Tauchplätze bleiben, wie sie im Katalog stehen. Vor dem Hochladen wie bei 1.0 den Alphakanal entfernen. Die englischen Bilder in alle vier englischen Sprachen, die spanischen in beide spanischen.

## 9. Version 1.2 (Texte abgenommen 2026-12-17)
Beschreibung, Werbetext, Stichwörter und Screenshots bleiben wie bei 1.1. Neu ist nur **What’s New in This Version**. Englisch in alle englischen Sprachen, Spanisch in beide spanischen; **English (U.S.)** dabei nachholen (Abschnitt 7). Die spanischen Texte soll eine Person mit Spanisch als Muttersprache gegenlesen.

**Deutsch:**
> • Neu: Tauchpartner. Trage zu jedem Tauchgang ein, wer als Buddy oder Guide dabei war. Die Statistik zeigt, mit wem du am häufigsten tauchst.
> • Neu: Imperiale Einheiten. In den Einstellungen unter „Einheiten“ wählst du zwischen Metrisch (m, bar, °C, kg) und Imperial (ft, psi, °F, lb, Flaschengröße in cuft).
> • Ersetzt ein Import einen vorhandenen Tauchgang, bleiben deine Angaben zur Flasche erhalten.
> • Importierte Tauchgänge mit sehr großen Flaschen lassen sich wieder bearbeiten.

**English:**
> • New: dive partners. Add who was with you on each dive, as a buddy or guide. The statistics show who you dive with most often.
> • New: imperial units. In Settings under “Units”, choose between Metric (m, bar, °C, kg) and Imperial (ft, psi, °F, lb, tank size in cuft).
> • When an import replaces an existing dive, what you entered about the tank is kept.
> • Imported dives with very large tanks can be edited again.

**Español:**
> • Nuevo: compañeros de buceo. Anota en cada inmersión quién te acompañó, como compañero o guía. Las estadísticas muestran con quién buceas más a menudo.
> • Nuevo: unidades imperiales. En Ajustes, en «Unidades», elige entre Métrico (m, bar, °C, kg) e Imperial (ft, psi, °F, lb, tamaño de la botella en cuft).
> • Si una importación reemplaza una inmersión existente, se conservan tus datos de la botella.
> • Las inmersiones importadas con botellas muy grandes se pueden volver a editar.

## 10. Version 1.3 (Stand 2026-12-20)
Beschreibung, Werbetext, Stichwörter, Screenshots und App-Datenschutz („Keine Daten erfasst“) bleiben für bestehende Sprachen wie bei 1.1/1.2 (Werbetext und englische Beschreibung wurden für 1.3 zusätzlich geschärft). Neu sind **What’s New in This Version** (Englisch in alle vier englischen Sprachen, Spanisch in beide spanischen), das eingebaute Apple-Datenschutzmanifest (`PrivacyInfo.xcprivacy`) sowie die nachgeholte Lokalisierung **English (U.S.)**:

- **English (U.S.) – Namensbesonderheit:** Der exakte Name `DiveDown` ist im US-Store bereits durch ein anderes Konto belegt (`STATE_ERROR.DUPLICATE_NAME.DIFFERENT_ACCOUNT`). Daher verwendet **English (U.S.)** unter *App Information* den Store-Namen **`DiveDown: Scuba Dive Log`** (24 Zeichen) und den Untertitel **`100% offline, no subscription`** (29 Zeichen). Alle anderen Sprachen und der App-Name auf dem iPhone-Homescreen bleiben `DiveDown`.
- **Aktualisierter Werbetext (optional, 162 / 159 / 160 Zeichen):**
  - DE: `Gemacht fürs Tauchboot, nicht für die Cloud: 100 % offline, kein Abo, kein Konto. Tauchcomputer, Apple Watch & FIT in einem Logbuch – und deine Daten gehören dir.`
  - EN: `Built for the dive boat, not the cloud: 100% offline, no subscription, no account. Dive computer, Apple Watch & FIT in one logbook – and your data stays yours.`
  - ES: `Hecha para el barco de buceo, no para la nube: 100 % sin conexión, sin suscripción ni cuenta. Ordenador, Apple Watch y FIT en una bitácora: tus datos son tuyos.`

**Deutsch:**
> • Neu: Suche & Filter im Logbuch nach Tauchplatz, Notizen, Tauchpartner, Jahr, Tauchgangsart und Bewertung.
> • Neu: Offener Daten-Export. Exportiere dein Logbuch als CSV-Tabelle oder im offenen UDDF-Standard (inkl. Tiefenprofilen).
> • Neu: Oberflächenpause und Vor-/Zurück-Blättern direkt in der Tauchgangs-Detailansicht.
> • Neu: Tauchplätze mit Koordinaten direkt auf der Karte öffnen sowie eine Offline-Weltkarte aller betauchten Orte in der Statistik.
> • Neu: Eigener „Profil“-Tab mit deiner Tauchschein-Wallet (samt optionalem Kartenbild, z. B. aus der PADI-App, und Nummer im Offline-Vollbild), deiner Ausrüstung und deinen Tauchpartnern – und aufgeräumte Einstellungen.
> • Neu: Tauchpartner und Ausrüstung beim Mehrfach-Import gesammelt für mehrere Tauchgänge übernehmen.
> • Aktualisierte Tauchcomputer-Treiber (libdivecomputer) sowie zahlreiche Verbesserungen bei Stabilität, Luftverbrauchsberechnung, Apple Health und Sicherungen.

**English:**
> • New: search and filter the logbook by site, notes, dive partner, year, dive type and rating.
> • New: open data export. Export your logbook as a CSV spreadsheet or in the open UDDF standard (including depth profiles).
> • New: surface interval and previous/next navigation right inside the dive details.
> • New: open dive sites with coordinates on Maps, plus an offline world map of all visited locations in Statistics.
> • New: dedicated “Profile” tab with your certification wallet (including an optional card image, e.g. from the PADI app, and number in an offline full-screen view), equipment and dive partners – plus streamlined Settings.
> • New: assign dive partners and equipment to multiple dives at once during import.
> • Updated dive computer drivers (libdivecomputer) plus numerous improvements to reliability, air consumption calculation, Apple Health and backups.

**Español:**
> • Nuevo: búsqueda y filtros en la bitácora por lugar, notas, compañero, año, tipo de inmersión y valoración.
> • Nuevo: exportación abierta de datos. Exporta tu bitácora como tabla CSV o en el estándar abierto UDDF (incluidos los perfiles de profundidad).
> • Nuevo: intervalo en superficie y navegación anterior/siguiente directamente en el detalle de cada inmersión.
> • Nuevo: abre lugares de buceo con coordenadas en Mapas y consulta un mapa mundial sin conexión en Estadísticas.
> • Nuevo: pestaña «Perfil» dedicada con tus titulaciones (incluida una imagen opcional de la tarjeta, p. ej. de la app de PADI, y el número a pantalla completa sin conexión), tu equipo y tus compañeros, además de unos Ajustes más ordenados.
> • Nuevo: asigna compañeros y equipo a varias inmersiones a la vez durante la importación.
> • Controladores de ordenadores de buceo actualizados (libdivecomputer) y numerosas mejoras de estabilidad, consumo de aire, Apple Health y copias de seguridad.

## 11. Version 1.3.1 (eingereicht und zurückgezogen am 2026-12-23)
Beschreibung, Werbetext, Stichwörter und App-Datenschutz bleiben wie bei 1.3. Neu sind **What’s New in This Version** und die Notizen für Apples Prüfung. **Screenshots:** Logbuch, Statistik und Import sehen anders aus; neue Bilder über den Workflow `screenshots.yml` erzeugen (Abschnitt 8.6).

**Deutsch:**
> • Aufgeräumt: Unten stehen jetzt Logbuch, Statistik und Profil.
> • Neu: Über das Plus im Logbuch überträgst du Tauchgänge vom Tauchcomputer, aus Apple Health oder aus einer FIT-Datei oder trägst sie von Hand ein.
> • Die Statistik hat einen eigenen Tab und zeigt Weltkarte, Rekorde und Jahre übersichtlicher.
> • Die Einstellungen findest du jetzt über das Zahnrad im Profil.

**English:**
> • Tidied up: the bar at the bottom now has Logbook, Statistics and Profile.
> • New: tap the plus in the logbook to transfer dives from your dive computer, Apple Health or a FIT file, or to add them manually.
> • Statistics has its own tab, with a clearer view of your world map, records and years.
> • Settings are now behind the gear in your profile.

**Español:**
> • Más ordenada: abajo están ahora la bitácora, las estadísticas y el perfil.
> • Nuevo: con el signo más de la bitácora transfieres inmersiones desde tu ordenador de buceo, Apple Health o un archivo FIT, o las añades a mano.
> • Las estadísticas tienen su propia pestaña y muestran con más claridad el mapa mundial, los récords y los años.
> • Los ajustes se abren ahora con el engranaje del perfil.

**Notizen für Apples Prüfung** (ersetzen den Absatz in 8.5):
> How to test without a dive computer: the app follows the device language (English, German or Spanish; otherwise English). On first start enter any name and tap "Let’s go". A short tour of six pages follows; tap "Skip" at the top right. In the logbook tap the plus at the top right, then "Add manually" to log a dive. The logbook, dive profile, statistics and "share dive as image" all work with manually entered dives. If the device is set to Spanish or German, the labels are in that language; Profile > gear at the top right > "Language" switches the app to English.

Im Absatz „FIT files“ heißt der Weg jetzt: `Logbook > plus at the top right > "FIT file"`.

## 12. Version 1.4 (eingereicht am 2026-12-23)
Beschreibung, Werbetext, Stichwörter, App-Datenschutz und die Notizen für Apples Prüfung wie in Abschnitt 11. Die Beschreibung nennt weiter nur den EON Core als getestet. Die **Screenshots** von 1.3.1 passen weiter. Neu ist **What’s New in This Version**.

**1.3.1 und 1.4:** Apple prüft immer nur eine Version. 1.3.1 wurde deshalb zurückgezogen und durch 1.4 ersetzt. Unter den folgenden Texten stehen im Store auch die vier Punkte aus Abschnitt 11.

**Deutsch:**
> • Neu: Suunto Ocean und Suunto Nautic per Bluetooth. Diese Übertragung ist noch neu. Klappt sie bei dir nicht, importiere den Tauchgang wie bisher als FIT-Datei und melde uns den Fehler über die Einstellungen.

**English:**
> • New: Suunto Ocean and Suunto Nautic over Bluetooth. This transfer is still new. If it does not work for you, import the dive as a FIT file as before and report the problem in Settings.

**Español:**
> • Nuevo: Suunto Ocean y Suunto Nautic por Bluetooth. Esta transferencia es todavía nueva. Si no te funciona, importa la inmersión como archivo FIT, como hasta ahora, y avísanos del error desde Ajustes.
