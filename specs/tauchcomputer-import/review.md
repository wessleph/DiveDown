# Review: Tauchgang als Bild teilen (T43)

Datum: 2026-11-27 · Phase 60 (unabhängiges Review durch einen frischen Agenten, der die Implementierung nicht kennt)

## Umfang

- Die zwei lokalen Commits `origin/main..HEAD`: `f5128cc` (fehlschlagende Tests, Stubs, Spec-Texte) und `def7459` (Umsetzung), 35 Dateien.
- Geprüft gegen: `ui-spec.md` §5.16 (dazu §1, §4, §5.3, §6, §7), `security.md` G7, `tasks.md` T43 (T43.1 bis T43.12; T43.13 ist die offene Handprüfung am S25/iPhone und kein Befund), `docs/datenschutz.md` §4 Punkt 4, `docs/constitution.md`.
- Gelesen: `share_card.dart`, `share_card_painter.dart`, `share_dive_screen.dart`, `share_photo.dart`, `system_file_picker.dart`, `share_folder.dart`, `providers.dart`, `router.dart`, `dive_detail_screen.dart`, `drift_app_settings.dart`, `android_manifest_policy.dart`, `app_de.arb` und die T43-Tests. Generierte l10n-Dateien nicht zeilenweise.

## Selbst ausgeführt

| Befehl | Ergebnis |
|---|---|
| `flutter analyze` | „No issues found!“ |
| `dart format --output=none --set-exit-if-changed lib test tool integration_test` | 189 Dateien, 0 geändert, Exit 0 |
| `flutter test` (volle Suite) | „All tests passed!“, 606 Tests grün |
| Stub-Suche (`TODO`, `FIXME`, `UnimplementedError`, `return null`) in den hinzugefügten Zeilen von `lib/` und `tool/` | Keine Treffer. Keine hartkodierten Leerantworten. |
| Abhängigkeiten, Berechtigungen | `pubspec.yaml`, `pubspec.lock`, `android/`, `ios/` unverändert; `tool/android_manifest_policy.dart` verbietet zusätzlich `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED`. Kein Netzzugriff. |
| Wegwerf-Probe EXIF (Scratch, nicht im Repo): JPEG 400 × 200, links rot, rechts blau, EXIF-Orientierung 6, durch `decodeSharePhoto` | Ergebnis 200 × 400, oben rot, unten blau, also **richtig gedreht und nicht verzerrt**; ohne EXIF 400 × 200 unverändert. Die Engine wendet die Orientierung beim Dekodieren mit `targetWidth/targetHeight` an. |
| Wegwerf-Probe Größe (Scratch): JPEG 6000 × 2400 | dekodiert als 4800 × 1920 (siehe N1) |
| Wegwerf-Probe Layout (Kopie des Repos im Scratch, `pumpTestApp`, Seite „Tauchgang teilen“, 360 × 640 dp) | Schriftgröße 1,0: Vorschau 144 × 256 dp; 1,5: 87 × 154; 2,0: 41 × 72; 3,0: Vorschau 0 × 0 und **„RenderFlex overflowed by 328 pixels on the bottom“** (siehe W1) |

## Ergebnis in Kürze

Keine kritischen Befunde. Die Sicherheitszusagen aus G7 halten: Das Bild wird mit `PictureRecorder` neu gezeichnet und als PNG kodiert, nichts außer den Pixeln des Fotos geht über; die Karte bekommt ihre Texte nur aus `ShareCardContent`, das ausschließlich Platz, Nummer, Datum, Tiefe, Dauer, Wassertemperatur und Profil kennt; das Foto liegt nur als `ui.Image` im Zustand der Seite und wird beim Entfernen, Ersetzen und Schließen freigegeben; keine neue Abhängigkeit, keine neue Berechtigung, im Protokoll steht nur „share image created“ bzw. der Typ des Fehlers. Vorschau und PNG nutzen denselben `ShareCardPainter`, die Geometrie (`cardRect`, `dragged`) ist über Anteile des freien Platzes gerechnet, die Karte kann das Bild deshalb bei keiner Größe verlassen. Die Farben stimmen mit `theme.dart` überein, die Karte bleibt im dunklen Modus hell.

Es gibt drei wichtige Befunde: Die Seite ist bei kleinem Telefon und großer Schrift kaum bzw. nicht benutzbar (Überlauf bei 3,0), sie hat keinen Lade- und Fehlerzustand, und mehrere Zeilen von T43 sind durch Tests nicht wirklich abgedeckt (Foto-Ausschnitt, 50-MB-Grenze, Zusammenziehen, gesperrter Knopf). Dazu sieben kleinere Punkte.

Geprüft und in Ordnung:

- **EXIF-Drehung:** siehe Probe oben. Ein Hochformatfoto der Kamera (Orientierung 6) kommt aufrecht an. HEIC ist damit nicht belegt (ob die Engine HEIC dekodiert, hängt vom Gerät ab; bei Misserfolg erscheint ohne Absturz „Das Foto konnte nicht geöffnet werden.“); das bleibt bei T43.13.
- **Speicher:** Das Foto wird bei `dispose`, `_removePhoto` und Ersetzen freigegeben; ein nach dem Schließen der Seite eintreffendes Foto wird in `_pickPhoto` sofort freigegeben (`share_dive_screen.dart:60-63`). Deskriptor und Puffer werden im `finally` freigegeben, ebenso das `ui.Image` des PNG. `renderShareImage` zeichnet vor dem ersten `await` (`share_card_painter.dart:353-358`); ein Schließen der Seite während des Erzeugens kann das Foto deshalb nicht mehr unter dem Bild wegnehmen.
- **Doppeltipp auf „Teilen“:** `_busy` wird synchron vor dem ersten `await` gesetzt (`share_dive_screen.dart:86`), der Knopf ist danach gesperrt.
- **Geometrie:** Ziehen rechnet `delta / k / freeX`, bei `freeX <= 0` bleibt der Wert; `copyWith` klemmt auf 0 bis 1. Zusammenziehen nimmt `_pinchBase * d.scale`, `onScaleStart` setzt die Basis neu, auch wenn ein zweiter Finger später dazukommt. Karte 88 % der Breite, Achsenschrift 30 px, Größe 50 bis 100 % in 5er-Schritten (`divisions: 10`), Deckkraft 0 bis 100 % in 5er-Schritten (`divisions: 20`), „Teilen“ 56 dp, Ecken 14 dp: wie in §5.16.
- **Datenschutzerklärung:** §4 Punkt 4 beschreibt das Verhalten richtig und sagt, dass kein Zugriff auf die Galerie nötig ist.

## Kritisch

Keine.

## Wichtig

### W1. Seite ist bei kleinem Telefon und großer Schrift kaum benutzbar, bei 3,0 fach Überlauf
`lib/features/logbook/share_dive_screen.dart:118-128` (Column mit `Expanded` für die Vorschau und nicht scrollbaren Reglern darunter), `:223` (`SizedBox(width: 88)` für die Beschriftung der Regler)

Verstoß gegen ui-spec §7 (große Schrift, Seiten bleiben bedienbar) und §4. Gemessen mit `pumpTestApp` bei 360 × 640 dp: Schriftgröße 1,0 gibt der Vorschau 144 × 256 dp (noch benutzbar, aber klein), 2,0 nur 41 × 72 dp, 3,0 einen RenderFlex-Überlauf von 328 px und eine Vorschau mit Größe 0 (die iOS-Stufen der Bedienungshilfen gehen über 2,0 hinaus). Die Beschriftungen „Deckkraft“ und „Position“ stehen in einer festen Breite von 88 dp und laufen bei großer Schrift aus dem Feld. Der Hauptknopf bleibt erreichbar, aber ein Nutzer mit großer Schrift sieht die Vorschau nicht mehr. Die Tests laufen nur mit 400 × 1000 dp und Schriftgröße 1.

Vorschlag: Inhalt (Vorschau mit fester Mindesthöhe, z. B. `min(Breite * 16/9, 0,5 * Höhe)`, und Regler) in ein `SingleChildScrollView`/`ListView` legen, nur „Teilen“ bleibt unten fixiert; die Beschriftung der Regler **über** den Regler setzen (oder `Flexible` statt fester 88 dp), die Positionsknöpfe in einem `Wrap`. Test: `pumpTestApp(size: Size(360, 640), textScale: 1 / 2 / 3)`, danach ist `tester.takeException()` `null` und die Vorschau mindestens 120 dp breit bzw. die Seite scrollt.

### W2. Kein Lade- und Fehlerzustand der Seite
`lib/features/logbook/share_dive_screen.dart:111` und `:115` (`ref.watch(diveDetailProvider(...)).value?.dive`, sonst `SizedBox.shrink()`)

ui-spec §4 verlangt für jede Seite Laden, Leer und Fehler mit Ausweg. Hier zeigt die Seite bei Laden, bei einem Datenbankfehler und bei einem inzwischen gelöschten Tauchgang nur die App-Leiste und eine leere Fläche, ohne Text, Fortschrittskreis, „Erneut versuchen“ oder Hinweis für Screenreader. Es ist derselbe Mangel wie W2 im Review zur Statistik-Seite.

Vorschlag: `AsyncValue.when` mit Fortschrittskreis (mit Semantics-Label), Fehlertext plus „Erneut versuchen“ (`ref.invalidate(diveDetailProvider(id))`) und für „nicht gefunden“ einen Text mit Knopf „Zurück“, wie die Detailseite. Test mit einem Repository, das wirft, und mit einer unbekannten ID.

### W3. Mehrere Zeilen von T43 sind nicht durch einen Test abgedeckt, der die Erwartung wirklich prüft
Tests: `test/features/logbook/share_image_test.dart`, `test/data/platform/share_photo_loader_test.dart`, `test/features/logbook/share_dive_test.dart`

Gegen `tasks.md` T43 und ui-spec §5.16/§4/§7:

1. **T43.5 „mit Foto Pixel aus dem Foto (formatfüllend, mittig)“:** Der Test benutzt ein **einfarbiges** 400 × 300 Foto und prüft nur den Pixel (20, 20) (`share_image_test.dart:79-100`). Ein falscher Ausschnitt (nicht mittig, gestreckt statt zugeschnitten, vertauschte Seiten) würde bestehen. Vorschlag: ein Foto aus drei senkrechten Streifen (z. B. 3000 × 1000, rot/grün/blau) und Pixel links, Mitte und rechts im PNG prüfen: bei „mittig zugeschnitten“ muss das ganze Bild grün sein; bei einem Hochformatfoto mit drei waagrechten Streifen entsprechend. Der Metadaten-Teil des Tests ist ohnehin schwach: Ein `ui.Image` trägt keine Chunks, der Test sichert nur, dass das Kodieren nichts hinzufügt. Das ist richtig, aber kein Beweis für „Pixel aus dem Foto“.
2. **T43.6 „> 50 MB → `tooLarge` ohne Dekodieren“:** Der Test reicht dem Lader ein `PickFailed(tooLarge)` vom Fake (`share_photo_loader_test.dart:27-34`) und prüft nur die Abbildung. Die eigene Prüfung `bytes.length > maxSharePhotoBytes` in `decodeSharePhoto` (`share_photo.dart:48`) und die Einstellung `SystemFilePicker(maxBytes: maxSharePhotoBytes, imagesOnly: true)` in `providers.dart:200` (nur so greifen die 50-MB-Grenze und der Bildfilter, security G7) haben keinen Test. Vorschlag: `decodeSharePhoto(Uint8List(51 * 1024 * 1024))` ergibt `tooLarge`; `ref.read(sharePhotoPickerProvider)` ist ein `SystemFilePicker` mit `maxBytes == maxSharePhotoBytes` und `imagesOnly`.
3. **T43.9 Zusammenziehen:** ui-spec §5.16 Punkt 3 verlangt Zusammenziehen mit zwei Fingern. Es gibt keinen Test; der Zweig `pointerCount > 1` (`share_dive_screen.dart:194-196`) wird nie durchlaufen. Der Ziehen-Test prüft nur „nach oben“ bei 100 % Größe. Vorschlag: zwei `TestGesture`s auf der Karte auseinanderziehen bzw. zusammenführen und `_cardLabel` („Größe 50 %“) prüfen; Ziehen nach rechts unten bei 50 % Größe prüft, dass die Karte ganz im Bild bleibt.
4. **ui-spec §4 „Bild wird erzeugt: Knopf zeigt Fortschrittskreis, ist gesperrt“:** nirgends getestet. Vorschlag: Fake-Renderer mit `Completer`, `pump()`, dann `CircularProgressIndicator` gefunden, und ein zweiter Tipp auf „Teilen“ ruft den Renderer nur **einmal** auf.
5. **ui-spec §7 „Regler lesen ihren Wert vor“:** Es wird nur das Label der Karte geprüft, nicht `semanticFormatterCallback` der Regler („Deckkraft 60 Prozent“). Vorschlag: `tester.getSemantics(_opacity).value` prüfen.
6. **EXIF-Orientierung:** von mir geprüft (siehe oben), im Repo aber durch nichts abgesichert, obwohl T43.13 („Foto richtig gedreht“) sich darauf verlässt. Vorschlag: ein kleines JPEG mit Orientierung 6 als Testdatei und ein Test, der die Maße 200 × 400 statt 400 × 200 erwartet.

## Nice-to-have

### N1. Panoramafotos können sehr viel Speicher belegen
`lib/data/platform/share_photo.dart:57-65`

Nur die **kürzere** Seite wird auf 1920 begrenzt. Ein JPEG 6000 × 2400 wird zu 4800 × 1920 (37 MB RGBA, gemessen), ein Panorama 20000 × 2000 zu 19200 × 1920 (rechnerisch 147 MB), obwohl das Bild nur einen 1080 px breiten Ausschnitt braucht. Unter 50 MB Dateigröße sind solche Fotos möglich; security G7 (Dienstgüte) nennt die Begrenzung auf die „nötige Größe“. Vorschlag: zusätzlich die längere Seite begrenzen (z. B. auf 4096), Test mit 6000 × 1500.

### N2. Codec wird bei einem Fehler in `getNextFrame` nicht freigegeben
`lib/data/platform/share_photo.dart:62-69`

`codec.dispose()` steht nur auf dem Erfolgspfad. Bei einem Foto mit lesbarem Kopf, aber kaputten Daten wirft `getNextFrame`, und der Codec bleibt bis zur Garbage Collection liegen. `on Exception` fängt außerdem keine `Error`s. Vorschlag: `codec` im `try/finally` freigeben, `on Object` (wie in `_share`).

### N3. `TextPainter` werden nie freigegeben
`lib/features/logbook/share_card_painter.dart:311-328`

`_layoutText` erzeugt pro `paint` etwa zwanzig `TextPainter` (jeder mit nativem Absatz), die nie `dispose()` bekommen; beim Ziehen sind das bis zu 60 Durchläufe pro Sekunde. Kein Absturz, aber unnötiger Druck auf die Speicherbereinigung und im Leak-Tracking von Flutter ein Befund. Vorschlag: nach dem Zeichnen `painter.dispose()` aufrufen.

### N4. Zeitachse bei Tauchgängen unter einer Minute
`lib/domain/share/share_card.dart:119-132`, `lib/features/logbook/share_card_painter.dart:223`

Bei Dauer unter 60 s ist `marks == [0]`; die einzige Marke heißt „0“ ohne Einheit „min“ (Bedingung `i > 0`), ui-spec §5.16 verlangt die Einheit an der letzten Marke. Bei `durationS == 0` ohne Samples ist `timeScaleS == 0` und `x(t)` rechnet `t / 0` (NaN); Skia ignoriert das, das Profil fehlt aber. Beides ist selten (das Formular verlangt eine Dauer), kostet aber nichts: `timeScaleS = max(1, end)`, Beschriftung „0 min“ bei nur einer Marke, Test in `share_card_test.dart`.

### N5. Gespeicherte Lage kann Änderungen des Nutzers überschreiben, Schreibfehler sind ungefangen
`lib/features/logbook/share_dive_screen.dart:36-41`, `:54`

`initState` lädt die Lage asynchron und setzt sie, sobald sie ankommt, ohne zu prüfen, ob der Nutzer schon etwas verändert hat; bei einer langsamen Datenbank springt die Karte zurück, und kurz ist die Standardlage zu sehen. `_save` und das Lesen haben kein `catchError`, ein Datenbankfehler wäre ein unbehandelter Fehler. Vorschlag: die Lage vor dem ersten Aufbau über einen `FutureProvider` laden (Ladezustand siehe W2), `_save` mit `unawaited(...catchError(...))` und nur ein Protokolleintrag.

### N6. Datei im Cache wird nicht beim Öffnen der Seite gelöscht
`lib/features/logbook/share_dive_screen.dart` (`initState`), `lib/app/providers.dart:187-197`

Spec §5.16 und G7: „beim nächsten Öffnen der Seite bzw. App-Start gelöscht“. Umgesetzt sind App-Start (`lib/main.dart:59`) und das nächste Teilen (`prepareShareFile`, `share_folder.dart:18`). Das PNG mit dem Foto des Nutzers kann so, solange der Prozess lebt, im Cache liegen. Das „bzw.“ lässt die Umsetzung zu; wer G7 streng liest, ruft `clearShareFolder(await getTemporaryDirectory())` in `initState` der Seite auf (nicht in `dispose`, die Ziel-App liest die Datei eventuell noch).

### N7. Zusammenziehen nur auf der Karte, Titel „Tauchgang #0“
`lib/features/logbook/share_dive_screen.dart:176-201`, `lib/features/logbook/share_card_painter.dart:157`

Die Geste hängt nur an der Karte; ui-spec §5.16 Punkt 3 sagt „auf der Vorschau“. Zwei Finger neben der Karte tun nichts (die Regler sind der Ausweg, deshalb nicht wichtig). Außerdem fällt der Titel bei fehlendem Platz **und** fehlender Nummer auf „Tauchgang #0“ (`content.number ?? 0`); die Nummer wird beim Speichern vergeben, der Fall ist kaum erreichbar, „#0“ wäre aber falsch. Vorschlag: Geste auf die ganze Vorschau legen; bei `number == null` den Titel „Tauchgang“ ohne Nummer.

## Was im Chat erklärt wurde und ins Repo gehört

Aus dem Chat war nichts bekannt; aus dem Code ergeben sich diese Punkte, die in die Spec gehören:

- **EXIF-Drehung und Fotogröße:** Die Annahme „die Engine dreht Kamerafotos beim Dekodieren richtig“ trägt T43.13, steht aber nirgends. In `security.md` G7 bzw. `tasks.md` T43.6 ergänzen (mit dem Test aus W3.6) und die Grenze für die längere Seite (N1) festhalten.
- **Karte bleibt im Bild über Anteile:** Die Lage ist ein Anteil des freien Platzes (nicht ein Pixelwert); das steht im Code und in `tasks.md`, in ui-spec §5.16 steht nur „gemerkt“. Eine Zeile zum Format `scale,opacity,x,y` dort reicht.
- **HEIC:** Ob Android HEIC dekodiert, ist offen; das Ergebnis von T43.13 in `ui-spec.md` §5.16 bei „Foto lässt sich nicht öffnen“ nachtragen.

## Befunde behoben (2026-11-27)

Vom Nutzer freigegeben: W1–W3, N1–N5, N7. N6 bleibt (laut G7 zulässig). Zu jedem Befund zuerst ein Test, rot gesehen bzw. als Absicherung sofort grün:

- [x] **W1** (rot: „RenderFlex overflowed by 328 pixels“ bei 360 × 640 und Schrift 3×): Die Vorschau behält mindestens 55 % der Höhe (wenigstens 200 dp), die Bedienelemente darunter scrollen, Beschriftungen stehen über Regler und Knöpfen. „Teilen“ bleibt unten sichtbar. Test `review W1`.
- [x] **W2** (rot: Text fehlt): Ladekreis während des Ladens, „Diesen Tauchgang gibt es nicht mehr.“ bei fehlendem Tauchgang oder Fehler. Test `review W2`.
- [x] **W3** Tests ergänzt: Ausschnitt mit drei Streifen (Mitte bleibt, Strecken oder Linksschnitt fiele auf), 50 MB direkt in `decodeSharePhoto`, Picker nur Bilder und 50 MB, EXIF-Orientierung 6 mit Fixture `test/fixtures/photos/orientation6.jpg` (kommt 200 × 400, oben rot), gesperrter Knopf mit Fortschrittskreis, vorgelesene Reglerwerte: alle sofort grün (Absicherung). Zusammenziehen auf dem Foto über der Karte: rot (nur auf der Karte möglich), siehe N7.
- [x] **N1** (rot: 4800 × 1920): auch die längere Seite höchstens 4096 px; gleicher Faktor für beide Seiten.
- [x] **N2**: Codec wird immer freigegeben, jede Ausnahme oder jeder Fehler beim Dekodieren gilt als „nicht lesbar“ (kein eigener Test, abgedeckt durch „kaputte Datei“).
- [x] **N3**: `TextPainter` werden nach dem Zeichnen freigegeben.
- [x] **N4** (rot: Achse 45 s): Zeitachse mindestens 2 min, dadurch drei Marken mit „min“ und keine Division durch 0.
- [x] **N5**: Eine Änderung vor dem Laden der gemerkten Lage wird nicht mehr überschrieben; Lesen und Speichern fangen Fehler ab (kein Test, Zeitfenster im Test nicht stabil herstellbar).
- [x] **N7** (rot): Zwei Finger überall auf der Vorschau ändern die Größe; Titel ohne Platz und Nummer „Tauchgang“ statt „Tauchgang #0“ (rot wegen `UnimplementedError` in `shareCardTitle`).
- Repo-Hinweise oben: EXIF und Größengrenzen stehen jetzt in `security.md` G7, das Format der Lage in ui-spec §5.16; HEIC wird mit T43.13 nachgetragen.
- Gesamt: `flutter test` 618/618, `flutter analyze` ohne Befund, Format sauber.

---

# Review: SAC-Stufenkurve, Ebenen, Statistik, Bedingungen (T7.3, T37 bis T40)

Datum: 2026-11-27 · Phase 60 (unabhängiges Review durch einen frischen Agenten, der die Implementierung nicht kennt)

## Umfang

- Commits `origin/main..HEAD` (Merge-Basis `4812619`) auf `claude/nice-cori-n4f6mx`: T7.3, T7.6 (zurückgestellt), T37, T38, T39, T40 samt Test-Commits, dazu zwei Doku-Commits (Roadmap, Android-Verifizierung).
- Geprüft gegen: `tasks.md` (T7, T37 bis T40), `ui-spec.md` §1, §4, §5.1, §5.3, §5.4, §5.15, §6, §7, `design.md` §2 und §6, ADR 0004, `security.md` (Backup O1). `database.g.dart` nicht zeilenweise gelesen.

## Selbst ausgeführt

| Befehl | Ergebnis |
|---|---|
| `flutter analyze` | „No issues found!“ |
| `dart format --output=none --set-exit-if-changed lib test tool integration_test` | 179 Dateien, 0 geändert, Exit 0 |
| `flutter test` | „All tests passed!“, 568 Tests grün |
| Stub-Suche (`TODO`, `FIXME`, `UnimplementedError`, Festantworten) im neuen Code | Nur der alte, absichtliche `UnimplementedError` in `appDatabaseProvider` (`lib/app/providers.dart:55`). Keine Stubs. |
| Netzwerk, Abhängigkeiten | Kein neuer Netzzugriff, keine neue Abhängigkeit, `lib/domain/` ohne Flutter/Drift-Importe. |

## Ergebnis in Kürze

Keine kritischen Befunde. Die Migration ist sicher (v1→v3 und v2→v3 über `from < 2` und `from < 3`, nur `addColumn` mit nullbaren Spalten, nichts wird kopiert oder gelöscht), `schema_v2.sql` stimmt mit dem v2-Schema (`git show origin/main:lib/data/local/tables.dart`) überein, ein v2-Backup lässt sich in der v3-App einspielen (die Datei wird beim Öffnen migriert), ein v3-Backup wird von einer v2-App abgelehnt (`logbook_backup.dart:219`). Es gibt drei wichtige Befunde (veralteter Zustand der Ebenen nach Vollbild, Statistik ohne Lade-/Fehlerzustand, Roadmap widerspricht der Release-Anleitung) und einige Kleinigkeiten.

Geprüft und in Ordnung:

- **Alle `Dive(`-Konstruktoren:** `drift_dive_repository.dart:660` (`_fromRow`), `manual_dive_draft.dart:278` (`toDive`), `imported_dive.dart:119` (frischer Import, Bedingungen gehören nur dem Nutzer) und `import_service.dart` `_replace` setzen oder behalten die neuen Felder. `copyWith` bewahrt sie. Es gibt keinen Pfad, der sie unbeabsichtigt verliert.
- **Löschen über das Formular:** `toDive` baut ein frisches `Dive` mit `visibility: visibility` (null möglich); `copyWith` wird dort nicht benutzt. Test T40.2 („danach leer“) deckt es ab.
- **`lastConditionsAt`/`_newestAtSite`:** SQL entspricht Zeile für Zeile `lastWeightAt` (Mandant, `deleted_at IS NULL`, `excludeDiveId`, Katalog-ID oder Name mit `trim().lower()`, leerer Name ohne Katalog-ID → null, Sortierung `start_local desc, dive_number desc`). Die Bedingung „mindestens eines gesetzt“ ist richtig; `kinds` wird bei leerer Menge als NULL gespeichert, nie als leerer String.
- **SAC-Abschnitte:** Mathematik stimmt (Druck linear interpoliert und an den Enden geklemmt, Umgebungsdruck aus der mittleren Tiefe des Abschnitts mit Rückfall auf das nächste Sample, letzter Abschnitt je Minute gerechnet, Δp ≤ 0 → 0). Stufenlinie in `profile_chart.dart` ist stetig gezeichnet.
- **Gemerkte Ebenen:** unbekannte Namen (z. B. `ndl`) werden übersprungen, leere Liste bleibt leer, `null` = nie gewählt. Die Ersetzung Druck→Puls greift nur, wenn Druck gewählt, nicht verfügbar und Puls nicht schon gewählt ist.
- **Statistik:** Rekorde mit „früherer gewinnt bei Gleichstand“ (Sortierung aufsteigend nach der Wanduhr-`start`, strikt `>`/`<`), Jahre über `start.year` (Wanduhr, keine Zeitzonenverschiebung), Plätze zusammengeführt ohne Groß-/Kleinschreibung, gelöschte Tauchgänge fehlen (Repository-Test T39.8), Flaschen in **einer** Abfrage (`isIn`, kein N+1). Bei 500 Tauchgängen unkritisch.

## Kritisch

Keine.

## Wichtig

### W1. Ebenen-Wahl im Detail wird nach dem Vollbild veraltet angezeigt
`lib/features/logbook/profile_chart.dart` (`_chosen`, `_layersOn`, `_toggle`; `dive_detail_screen.dart:219` öffnet das Vollbild mit `context.push`)

Verstoß gegen ui-spec §6 („Zustand wird gemerkt“, T38, „gilt auch im Vollbild“): `_toggle` setzt zusätzlich zum Provider die lokale Liste `_chosen`, und `_layersOn` bevorzugt sie immer vor dem gemerkten Wert. Da das Vollbild per `push` über dem Detail liegt, bleibt der Detail-Chart (und sein `_chosen`) am Leben. Schaltet man im Detail eine Ebene und danach im Vollbild eine andere, zeigt der Detail-Chart nach dem Zurück die alte Auswahl, während Provider und Datenbank schon die neue haben. Ein Test dafür fehlt (T38.3 prüft nur „Tauchgang B öffnen“ und Neustart).

Fix: `_chosen` entfernen; `_toggle` schreibt nur in den Provider (der Zustand wird dort synchron gesetzt, `ProfileLayersSetting.set` setzt `state` vor dem `await`), `_layersOn` liest nur `ref.watch(profileLayersProvider)`. Falls die Wahl je Tauchgang kurz „ohne Provider“ gelten soll (Fehler beim Speichern), reicht ein Fallback auf den Provider-Wert. Test: Detail → Ebene ändern → Vollbild (push) → andere Ebene → zurück → Chips müssen die Vollbild-Wahl zeigen.

### W2. Statistik-Seite ohne Lade- und Fehlerzustand
`lib/features/logbook/statistics_screen.dart:26-35`

ui-spec §4 verlangt für jede Seite Laden, Leer und Fehler mit Ausweg. `ref.watch(statisticsDivesProvider).value` ist bei Laden und bei Fehler `null`; beide zeigen eine leere Fläche (`SizedBox.shrink()`), ohne Text, ohne „Erneut versuchen“ und ohne Hinweis für Screenreader. Ein DB-Fehler sähe aus wie eine leere Seite. Auch `visitedCountriesProvider` im Ladezustand lässt die Zeile „Länder“ ohne Hinweis weg.

Fix: `AsyncValue.when` mit `CircularProgressIndicator` (mit Semantics-Label) und einem Fehlertext plus „Erneut versuchen“ (`ref.invalidate(statisticsDivesProvider)`), wie in den anderen Listen-Seiten; Test mit einem Repository, das wirft.

### W3. Roadmap und Release-Anleitung widersprechen sich
`docs/roadmap.md:13` gegen `docs/entwickler/android-release-einrichtung.md` §8

Die Roadmap nennt die Identitätsprüfung weiter als offen („ab 27.11. … (ca. 3 Werktage), dann Release-Schlüssel“), die Anleitung hakt sie am selben Tag als abgeschlossen ab (letzter Commit „Record the confirmed Play Console identity“). Die Roadmap ist die Quelle für „Was kommt als Nächstes“. Außerdem steht in beiden Dokumenten „seit September 2026 …“ als Tatsache; das lässt sich aus dem Repo nicht prüfen (Quelle oder „Stand der Recherche“ ergänzen, wie im zweiten Absatz schon getan).

Fix: Roadmap-Zeile auf „Identitätsprüfung bestätigt; nächster Schritt Release-Schlüssel (T33), dann App registrieren“ ändern.

## Nice-to-have

- **N1. Fehlende Tests (kein Befund gegen den Code, aber Lücke in der Absicherung):** (a) kein Test, der eine `.divedown`-Sicherung mit `schemaVersion: 2` in der v3-App einspielt und öffnet (T11 prüft nur `db.schemaVersion + 1`, `logbook_backup_test.dart:174`, und die Migration geschieht in T40.1 nur mit einer SQL-Datei, nicht über `restore`); (b) kein Test für die direkte Kette v1→v3 mit Daten (T30.1 prüft v1→`latestSchemaVersion` mit Ausrüstung, nicht die neuen Spalten). Beides würde ich vor dem Release als je einen kleinen Test ergänzen, weil echte Nutzer v2 haben.
- **N2. Abgeschnittene/falsch platzierte Doc-Kommentare:** `lib/features/logbook/dive_detail_screen.dart:347-349` – der Kommentar „Lead and the pieces used …“ der `_EquipmentSection` steht jetzt über `_ConditionsSection`; `lib/app/providers.dart:300-302` – „Dives of the active diver, newest first. Invalidate after changes.“ steht über `statisticsDivesProvider` statt über `logbookProvider`. Kommentare an die richtigen Klassen verschieben.
- **N3. `statisticsDivesProvider` lädt das ganze Logbuch doppelt:** `lib/app/providers.dart:303-308` beobachtet `logbookProvider` nur als Auslöser; das lädt zusätzlich alle Sparkline-Profile (`_loadProfiles`), die die Statistik nie braucht. Besser einen eigenen kleinen Zähler/Versions-Provider invalidieren oder dort, wo das Logbuch invalidiert wird, auch die Statistik invalidieren.
- **N4. Gemerkte Ebenen gehen beim Umschalten verloren:** `profile_chart.dart` `_toggle` baut die neue Liste aus `_layersOn(...)`, das nur Ebenen dieses Tauchgangs enthält. Hat man „Puls“ gewählt und schaltet bei einem Tauchgang ohne Puls „Temperatur“ aus, wird „Puls“ aus der gemerkten Wahl gestrichen. Spec sagt dazu nichts Klares; wenn die Wahl „für alle Tauchgänge“ gilt, sollte `_toggle` nicht verfügbare gemerkte Ebenen mitschleppen.
- **N5. SAC-Stufen werden bei jedem Zeichnen neu berechnet:** `profile_chart.dart` ruft `SacCalculator().segments(dive)` im Painter bei jedem Frame (Ziehen des Cursors). `depthIn` filtert je Abschnitt alle Samples (O(Samples × Minuten)); bei 3600 Samples und 60 Minuten unkritisch, bei sehr langen Aufzeichnungen (100000 Samples erlaubt) spürbar. Ergebnis einmal beim Laden der Daten (`_loadData`) berechnen und dem Painter übergeben.
- **N6. Statistik-SAC ohne Samples:** `listWithTanksForDiver` lädt keine Samples; `SacCalculator.average` fällt dann bei fehlendem `avgDepthM` auf `SacMissing.depth` zurück (`sac_calculator.dart:50`). Die Importe setzen `avgDepthM` fast immer, aber ein von Hand erfasster Tauchgang ohne mittlere Tiefe fehlt im Luftverbrauch-Verlauf. Dokumentieren oder die mittlere Tiefe bei Bedarf aus der Maximaltiefe schätzen (nur wenn die Spec es will).
- **N7. Tote Farbe:** `DiveColors.ndl` (`lib/app/theme.dart:151`) hat keinen Verbraucher mehr; ui-spec §1 behält das Token ausdrücklich, daher nur zur Kenntnis.
- **N8. Kachel-Semantik im Logbuch:** `logbook_screen.dart:502` legt `Semantics(button: true, label: 'Statistik öffnen')` um beide Kacheln; die Kindtexte werden dazugemischt („Statistik öffnen, 12, Tauchgänge …“). Gewollt laut Spec, aber mit `excludeSemantics` oder `mergeAllDescendants` klarer.

## Korrekturen an bestehenden Tests – gerechtfertigt?

- `equipment_data_test.dart` (T30.1, `user_version` 2 → `AppDatabase.latestSchemaVersion`): gerechtfertigt, der Test prüft „läuft auf die neueste Version hoch“; mit der Konstante bricht er bei v4 nicht wieder.
- Fenster 2400 px in `equipment_dive_test.dart`: gerechtfertigt, das Formular ist um drei Chipreihen länger.
- `_site`-Unfocus-Helfer (Bedingungs-Test): gerechtfertigt, die Tastatur-/Vorschlagslogik des Tauchplatzfelds würde sonst die Chips verdecken; ändert keine Aussage.
- `heart_rate_test.dart`, `welcome_test.dart`, `profile_chart_test.dart`: reine Anpassungen an die in T37/T38 beschlossenen Texte.

## Szenarien ohne Test

Alle Szenarien T7.3, T37.1–3, T38.1–6, T39.1–8, T40.1–8 haben einen Test. Nicht abgedeckt (siehe W1, N1): Vollbild-Wechsel der Ebenen, v2-Sicherung wiederherstellen, v1→v3 mit Daten, Statistik-Fehlerzustand. Keine der Tests ist trivial grün (die Task-Notizen belegen je einen roten Lauf).

## Was gehört ins Repo (Frage 6 der Skill)

Beurteilbar nur aus dem Repo, nicht aus dem Chat: Die Entscheidungen zu T7.6 (zurückgestellt), T37 (NDL entfällt), der Schema-Sprung v3 und die Statistik-Regeln stehen in `tasks.md`/`ui-spec.md`. Es fehlt (a) ein Hinweis in `docs/adr/0004-lokales-datenmodell.md` bzw. `design.md`, dass das Schema auf v3 steht und die Spalten `visibility`, `current_strength`, `kinds` (Namen, `kinds` kommagetrennt) heißen – bisher nur in `tasks.md` und im Code, (b) die Regel „Schemaänderung = Fixture `schema_vN.sql` + Migrationstest“ als Konvention (steht nur im Kopf der Fixture-Datei), (c) die Quelle für die Android-Verifizierungsfrist.

---

# Review: Apple-Health-Import (T6) und Tastatur-Fix (T36)

Datum: 2026-11-26 · Phase 60 (unabhängiges Review durch einen frischen Agenten, der die Implementierung nicht kennt)

## Umfang

- Commits `0f08217..HEAD` auf `claude/nice-cori-n4f6mx`: `dddbd47`, `d18ed91`, `6ade8dc` (T36) sowie `3476172`, `75ee604`, `b9909a0` (T6).
- Geprüft gegen: `tasks.md` (T6, T36), `ui-spec.md` §1, §4, §5.3, §5.9, §5.10, §6, §7, `design.md` §2 und §4.3, `security.md` G3, §3, §4, ADR 0003 samt Nachtrag vom 2026-11-26, `docs/datenschutz.md`, `THIRD_PARTY.md`, Konstitution Regel 3.
- Die Swift-Datei wurde nur gelesen, nicht kompiliert (kein Mac). Sie wird erst vom iOS-Job in `ci.yml` (`flutter build ios --release --no-codesign` und Simulator-Build) übersetzt.

## Selbst ausgeführt (nicht aus den Notizen übernommen)

| Befehl | Ergebnis |
|---|---|
| `flutter analyze` | „No issues found!“ |
| `dart format --output=none --set-exit-if-changed lib test tool integration_test` | 171 Dateien, 0 geändert, Exit 0 |
| `flutter test` | „All tests passed!“, 530 Tests grün |
| Stub-Suche (`TODO`, `FIXME`, `UnimplementedError`, `return null`-Stubs, Festantworten) in `lib`, `test`, `tool`, `ios/Runner` | Einziger Treffer: `appDatabaseProvider` wirft absichtlich `UnimplementedError` (muss überschrieben werden, alt, unkritisch). Keine Stubs im neuen Code. |
| Netzwerk | Kein Netzwerkzugriff im neuen Code (nur MethodChannel und lokale DB), offline-first eingehalten. |

## Ergebnis in Kürze

Keine kritischen Befunde. Der Code entspricht der Spec in den geprüften Punkten (Lesen-nur, minimale Typen, keine Health-Werte im Log, Uhrzeit-als-UTC-Konvention, Duplikaterkennung, deutsche Texte, Zustände aus §5.10). Es gibt drei wichtige Befunde (ein UI-Hänger bei unerwarteten Fehlern, stille Fehler in der Swift-Seite, die als „ohne Tiefe“ erscheinen, und Samples hinter dem Workout-Ende) und einige Kleinigkeiten. Der größte Rest-Risikopunkt bleibt die nie kompilierte Swift-Datei und T6.14 am Gerät.

## Kritisch

Keine.

Bewusst geprüft und für in Ordnung befunden:

- **Swift-API-Nutzung** (`ios/Runner/HealthDiveChannel.swift`): `HKQuantityType(_:)` (iOS 15), `.underwaterDepth`/`.waterTemperature` (iOS 16, nur unter `@available(iOS 16.0, *)` bzw. `guard #available` genutzt), `HKWorkoutActivityType.underwaterDiving` (iOS 16), `HKQuantitySeriesSampleQuery(quantityType:predicate:quantityHandler:)` mit dem Sechs-Parameter-Handler `(query, quantity, DateInterval?, sample, done, error)` stimmt mit der API überein, `requestAuthorization(toShare: nil, read:)`, `HKMetadataKeyTimeZone`, `HKUnit.meter()/.degreeCelsius()/.minute()`. Ich sehe keinen sicheren Compilerfehler. `SWIFT_VERSION = 5.0` (pbxproj), damit gibt es keine Sendable-Strenge für die `FlutterResult`-Captures.
- **Threading:** `FlutterResult` wird in allen Pfaden über `DispatchQueue.main.async` genau einmal aufgerufen (Fehler, Erfolg, Authorization). `finished` schützt gegen doppelte Handler-Aufrufe je Serie. Die Serien laufen strikt nacheinander, `out` braucht daher keine Sperre.
- **Lebensdauer:** `AppDelegate` hält `healthDiveChannel` stark, der Handler hält `self` schwach, die Query-Closures halten `self` stark bis zum Ende. Keine Zyklen.
- **Kanalvertrag:** Namen (`io.github.wessleph.divedown/health`), Methoden (`availability`, `requestReadAccess`, `diveWorkouts`), Argumente `from`/`to` in ms, Felder `uuid`, `start`, `end`, `utcOffsetS`, `depth`, `temperature`, `heartRate` mit `[ms, Wert]` stimmen in `health_channel.dart` und Swift überein.
- **Zeit:** `start` = UTC-Zeitpunkt plus `utcOffsetS`, als UTC markiert (Konvention von `Dive.start`); `startInstant` echte UTC; `utcOffsetS` von der Plattform. Test T6.1 prüft Kairo (+7200) und Zürich (+3600).
- **Duplikate:** `sourceId` = Workout-UUID, `ImportService` vergleicht über `source` + `sourceId` (`import_service.dart:134`); Test T6.8 „Bereits im Logbuch“ deckt es ab.
- **Plausibilität:** Grenzen 350 m, 24 h, 100000 Samples. Ein Watch-Tauchgang mit 1 Hz über 1 h (3600 Samples, ≤ 40 m) wird nicht abgelehnt; der Fixture-Tauchgang hat 2821 Samples und läuft durch.
- **Signing:** `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements` an genau den drei Runner-Konfigurationen (Test T6.13 zählt 3). `Runner.entitlements` enthält nur `com.apple.developer.healthkit`. Die PlistBuddy-Syntax in `ios-release.yml:74-79` ist richtig (Doppelpunkt als Trenner, Punkte im Schlüsselnamen sind erlaubt; `! … >/dev/null 2>&1` bricht mit `exit 1` und `::error::` ab; `set -euo pipefail` ist wegen des `if !` unkritisch). Die Prüfung steht vor dem Kopieren des Profils. Der Workflow-Policy-Test (`test/tool/workflow_policy_test.dart`) ist Teil der 530 grünen Tests.
- **Datenschutz:** `docs/datenschutz.md` (Zeilen 27, 29, 35) nennt Apple Health, nur lesend, nur lokal, mit Erlaubnis. Das passt zu dem, was die App tut. DB-Ausschluss aus dem iCloud-Backup existiert bereits (`AppDelegate.swift:66-83`, `backup_exclusion.dart`).
- **Herkunft:** `health_dive_mapper.dart` trägt den Herkunftskopf (Submersion, Commit `4e638982`), `THIRD_PARTY.md` hat den Eintrag, der alte Abschnitt „Geplant“ ist entfernt. Regel 3 erfüllt.
- **Schichten:** `domain/import/health_import.dart` importiert nur `dive.dart` und `imported_dive.dart`, kein Flutter, Drift oder Plugin. `data/import/health/` übersetzt nur. `PlatformException` kommt aus `flutter/services.dart` in der Data-Schicht, das ist erlaubt.

## Wichtig

### W1. Unerwartete Fehler in der Suche lassen die Seite „suchend“ hängen
`lib/features/import/health_import_screen.dart:66-79`

`_search` fängt nur `HealthReadFailure`. Wirft `ref.read(activeDiverProvider.future)` (das `!` auf Zeile 71 bei fehlendem Taucher), `importService.preview(...)` (DB-Fehler) oder `mapHealthDive` (z. B. `StateError` bei `reduce` auf leerer Liste ist ausgeschlossen, aber `RangeError` bei kaputten Daten) etwas anderes, bleibt `_searching == true`: Der Knopf bleibt dauerhaft deaktiviert, der Timer `_slow` läuft nicht weiter, es erscheint weder Fehlertext noch „Erneut versuchen“. ui-spec §4 verlangt für Fehler immer einen Ausweg.

Fix: `try { … } on HealthReadFailure { … } catch (_) { result = null; }` bzw. `finally`-Block, der `_searching = false` setzt; dazu einen Test mit einem `HealthDiveSource`, der `StateError` wirft, und einen mit einem ImportService-Fehler.

### W2. Stille Teilfehler in `HealthDiveChannel.series` erscheinen als „ohne Tiefe“
`ios/Runner/HealthDiveChannel.swift:158-166`

Schlägt die Abfrage der Tiefe (z. B. `errorAuthorizationDenied`, `errorDatabaseInaccessible` bei gesperrtem Gerät) fehl, liefert `series` `[]`. Das Workout kommt dann ohne Tiefe in Dart an und wird als „1 Training ohne Tiefe übersprungen.“ gezählt (`mapHealthDive` gibt `null` zurück). Der Nutzer erfährt weder „Fehler“ noch „Zugriff fehlt“; schlimmer, bei gesperrtem Telefon (`protectedDataUnavailable`) wären alle Tauchgänge „ohne Tiefe“. Das Kommentar in Swift nennt es Absicht („so the others still arrive“), gilt aber sinnvoll nur für Temperatur und Puls, nicht für die Tiefe, ohne die es keinen Tauchgang gibt.

Fix: Fehler der Tiefenserie als `FlutterError("query_failed")` für den ganzen Aufruf weiterreichen (Temperatur und Puls dürfen weiter leer bleiben). Alternativ den Fehlerfall im Kanal-Vertrag als `depthFailed` markieren und in Dart `HealthReadFailure` werfen. In `tasks.md` T6.9 dokumentieren.

### W3. Samples hinter dem Workout-Ende werden nicht abgeschnitten
`lib/data/import/health/health_dive_mapper.dart:23-30`

Vor dem Start werden Tiefenwerte verworfen (T6.3), hinter dem Ende nicht. Die Swift-Abfrage nutzt `options: []` (alles, was das Fenster überlappt), dadurch können Werte aus überlappenden Serien nach `end` liegen. Folge: `samples.last.timeS > durationS`, Profil länger als die Dauer, `maxDepthM` aus Werten außerhalb des Tauchgangs. Auch `temps` (Zeile 49-52) filtert auf `[start, end]`, die Samples aber nicht (inkonsistent).

Fix: `if (ms < 0 || ms > durationS * 1000) continue;` und einen Test „Wert hinter dem Ende wird verworfen“ in `health_dive_mapper_test.dart`. T6.3 entsprechend ergänzen.

## Nice-to-have

### N1. Zeitzone des Telefons zum Importzeitpunkt statt zur Tauchzeit
`ios/Runner/HealthDiveChannel.swift:181-185`

Fehlt `HKMetadataKeyTimeZone`, gilt `TimeZone.current` (Zeitzone beim Import, nicht beim Tauchen). Wer nach einer Reise importiert, bekommt die Uhrzeit des Heimatlandes. Das ist in `tasks.md` T6.1 als Entscheidung festgehalten, aber im UI nirgends sichtbar. Vorschlag: im Vorschau-Hinweis oder in der Doku (`docs/`) erwähnen; Apples Workout-App setzt den Schlüssel üblicherweise, daher selten.

### N2. `ui-spec.md` §5.10 „Ablauf“ nicht an die Umsetzung angepasst
`specs/tauchcomputer-import/ui-spec.md:211`

Dort steht „Vorab-Erklärung → Health-Berechtigung (System) → Zeitraum wählen → Suche“. Umgesetzt (und in `tasks.md` „Umgesetzt“ begründet) ist: Erklärung + Zeitraum auf einer Seite, die Berechtigung kommt beim ersten Suchen. Die Spec sollte nachgezogen werden, damit der Ablauf nur an einer Stelle steht.

### N3. `tasks.md` T6 „Aufbau“ nennt Daten, die der Kanal nicht liefert
`specs/tauchcomputer-import/tasks.md` (Absatz „Aufbau“)

„Gerät (Name, Modell)“ wird laut T6.11 nicht gespeichert und vom Swift-Kanal nicht geliefert. Zeile streichen. Ebenso nennt der Absatz den Kanal `divedown/health`, tatsächlich `io.github.wessleph.divedown/health`.

### N4. Kachel „Benötigt iOS 16“ ohne Semantik für „deaktiviert“
`lib/features/import/import_screen.dart:148-180`

Eine Karte mit `onTap: null` wird für VoiceOver nicht als „nicht verfügbar“ angesagt; der Hinweistext steht aber im Baum und wird mitgelesen, damit ist Bedeutung nicht nur über Farbe getragen. Optional: `Semantics(enabled: false)` ergänzen.

### N5. Zeitraum während der Suche änderbar
`lib/features/import/health_import_screen.dart:174-196`

Die Radio-Zeilen bleiben während `_searching` aktiv; ein Wechsel ändert nur die Anzeige, nicht die laufende Suche. Vorschlag: `RadioGroup` während der Suche deaktivieren (kein Fehler, nur Irritation).

### N6. Schwache Assertions und fehlende Randfälle in den Tests
- `store_health_dive_source_test.dart` (T6.12): Die Verbotsliste enthält `'23.'` und `'24.'`; das schließt reale Werte wie `23,4` nicht aus. Besser: Log-Zeilen gegen ein striktes Muster `^fetch: \d+ workouts, \d+ dives, \d+ without depth, \d+ samples$` prüfen.
- `healthImportFrom`: Es gibt keinen Test für den 29. Februar (`DateTime.utc(year-1, 2, 29)` wird zum 1. März, harmlos, aber ungeprüft), für einen neuesten Health-Tauchgang in der Zukunft (z. B. falsche Uhr) und für `now` am Monatsende.
- `ios_health_config_test.dart` prüft Swift nur über Zeichenketten (`toShare: nil`, `HKWorkoutActivityType.underwaterDiving`). Ob Swift kompiliert, kann nur die CI sagen; das ist im Test-Kommentar ehrlich vermerkt, könnte aber in `tasks.md` T6.13 als „Kompilierung nur in CI“ stehen (steht im „Umgesetzt“-Block).
- Kein Test für das Zurücksetzen/Beibehalten der Ebenen im Profil bei Wechsel zwischen Tauchgängen (`profile_chart.dart:83-92`) und keiner dafür, dass bei Luft **und** Puls „Luft“ vorgewählt ist (`_setDefaultLayers`, Zeile 106-113). Nach ui-spec §6 ist Puls „an, wenn es keine Luft gibt“, die Logik stimmt, ist aber nur im Fall ohne Luft getestet.
- Kein Test, dass die Pulsachse (`profile_chart.dart:897-932`) bei gleichzeitig eingeschalteter Temperatur nicht überlappt; Layout ist (obere Hälfte Temperatur, untere Hälfte Puls) vernünftig, aber nur visuell prüfbar. Beim iPhone-Test T6.14 mit ansehen.

### N7. Pulsachse ohne Einheit
`lib/features/logbook/profile_chart.dart:918-931`

Die Achsenbeschriftung zeigt `$hi`/`$lo` ohne Einheit, Temperatur zeigt `°`. Die Zahl bleibt in `accent` farbig und im Wertefeld steht „/min“, ausreichend; ein „/min“ an der Achse wäre aber eindeutiger (Bedeutung nicht nur über Farbe, ui-spec §1).

### N8. `healthImportFrom` und Wandtakt-Konvention
`lib/domain/import/health_import.dart:112-124`

`since` ist Wanduhrzeit (als UTC markiert) minus 1 Tag und wird unverändert als echter Zeitpunkt an `diveWorkouts(from, …)` gegeben. Das ist durch die Tagesreserve (Versatz ≤ ±14 h) korrekt, aber nur durch den Kommentar in Zeile 119 begründet. Ein Test mit einem Versatz von +14 h (Tauchgang am Anfang des Tages) würde die Annahme festhalten.

## T36 (Tastatur-Fix)

Keine Befunde, die ein Eingreifen erfordern.

- `lib/app/bottom_action.dart` legt die Aktion in den `body`, der von Scaffold für die Tastatur verkleinert wird; Feedback, Ausrüstung und Gesundheitsimport nutzen es. `manual_dive_screen.dart:518` bleibt mit `bottomNavigationBar`, weil die Seite in der Tab-Leiste steht (T36.3, Absicherungstest grün). Wischen schließt die Tastatur auf allen vier Seiten (`keyboardDismissBehavior: onDrag`, Tests T36.5).
- T36.6 (Test am iPhone) steht in `tasks.md` korrekt als „offen“, nicht als erledigt.
- Hinweis: Die Tests (`keyboard_actions_test.dart`) simulieren die Tastatur über `viewInsets`; das echte Verhalten mit Home-Indikator-Padding (`SafeArea(top: false)` im Körper) prüft erst T36.6.

## Spec-Abgleich in Stichpunkten

| Punkt | Ergebnis |
|---|---|
| ui-spec §5.10 Zustände | Vorab-Text, Hinweis 40 m, „keine Tauchgänge“ + Zugriffshinweis, „iOS 15“-Kachel, Fehler mit „Erneut versuchen“, ruhiger Ladezustand erst nach 300 ms (§4): alle vorhanden |
| Deutsch | Alle neuen Texte im ARB auf Deutsch; Info.plist-Text deutsch; Fehlercodes erscheinen nicht in der UI |
| Touch-Ziele | Hauptknopf 56 dp, `RadioListTile` ≥ 48 dp, Kachel ≥ 48 dp |
| Bedeutung nicht nur über Farbe | Hinweise haben Icon und Text (`_Notice`), Puls-Chip mit Text |
| Große Schrift | Inhalt steckt in einer `ListView`, Knopf unten über `BodyWithBottomAction`; kein starres Layout |
| G3 | Nur Lesen (`toShare: nil`), vier Typen (Workouts, Tiefe, Wassertemperatur, Puls), kein `NSHealthUpdateUsageDescription`, keine Clinical Records |
| Log (§3) | Nur Zähler und Fehlercodes, keine UUID, keine Werte |
| T6-Szenarien ohne Test | T6.14 (am Gerät, steht offen). T6.2 testet Kanalverträge per Mock, nicht gegen die echte Swift-Seite |

## Was im Chat erklärt wurde und ins Repo gehört

Ich kann nur nach dem Repo urteilen, den Chat kenne ich nicht. Aus dem Repo erkennbar fehlt:

1. Die Anleitung für den Freund mit der Apple Watch Ultra (T6.14): welche App die Tauchgänge aufzeichnet, was beim Berechtigungsdialog zu erwarten ist (vier Typen, nur Lesen), was er zurückmelden soll. Vorschlag: kurzer Abschnitt in `docs/` oder in T6.14.
2. Der Hinweis, dass das Provisioning-Profil (`IOS_PROFILE_BASE64`) einmalig mit HealthKit neu erzeugt werden muss, bevor der nächste Release-Lauf grün wird. Die Fehlermeldung des Workflows verweist auf `docs/entwickler/ios-release-einrichtung.md`; dort steht HealthKit unter E3, aber nicht der Schritt „Profil neu erzeugen und Secret ersetzen“ für ein bestehendes Profil. Das gehört dazu.
3. Die Begründung der Entscheidung „Berechtigung beim ersten Suchen statt davor“ steht in `tasks.md`, aber nicht in der ui-spec (siehe N2).

## Gate

Keine kritischen Befunde. Vor dem Merge sollten W1 bis W3 behoben oder bewusst zurückgestellt werden. Das Release hängt zusätzlich an: CI-Kompilierung der Swift-Datei, neu erzeugtem Provisioning-Profil mit HealthKit und T6.14 am Gerät.

## Review T46 (Paket 1 aus review-antigravity.md), 2026-11-29

Gegenstand: `git diff fa9bc89..0bffc16` (Tests `d160708`, Umsetzung `0bffc16`), Befunde K1, K2, K4, K8, K9, K10. Frischer Reviewer, keine Quelldatei verändert.

### Ausgeführte Prüfungen
- `flutter analyze`: keine Befunde.
- `flutter test`: 642/642 grün (stimmt mit dem Stand in `tasks.md` T46 überein).
- Nicht ausgeführt (nicht möglich): Android-Build (Debug/Release), Kotlin-Unit-Test, Swift-Build. C++/Kotlin/Swift wurden nur gelesen. Die Dart-Tests `test/plugin/native_logging_test.dart` prüfen den Quelltext per String-Suche, sie kompilieren nichts.

### Kritisch
Keine. Keiner der sechs Befunde ist in einer Weise offen, die Datenverlust oder einen Datenschutzverstoß im Release-Log wahrscheinlich macht. Die folgenden "Wichtig"-Punkte sollten aber vor der Einreichung entschieden werden.

### Wichtig

1. **Speicher-voll-Erkennung greift in Produktion vermutlich nie** (`lib/app/storage_full.dart:7-11`, Datenbank mit `NativeDatabase.createInBackground` in `lib/app/startup.dart:34`).
   Befund: Drift reicht Fehler aus dem Hintergrund-Isolate als `DriftRemoteException` (mit `remoteCause`) an den Aufrufer (`drift-2.35.4/lib/src/remote/communication.dart:92-97, 223-233`). `isStorageFull` prüft nur `SqliteException` und `FileSystemException` direkt. Ein echtes `SQLITE_FULL` kommt also als `DriftRemoteException` an, der Nutzer sieht dann "Speichern fehlgeschlagen" statt "Nicht genug Speicherplatz". Die Tests (`test/features/save_failure_test.dart:44-47, 120`) werfen `SqliteException` direkt, das beweist den Produktionspfad nicht. Das generische Fenster bleibt sicher (kein Absturz, Seite bleibt bedienbar), aber ui-spec §4 ist für den häufigsten Fall nicht erfüllt.
   Fix: in `isStorageFull` `DriftRemoteException(:final remoteCause)` und `DriftWrappedException(:final cause)` rekursiv auspacken; Test mit `DriftRemoteException`-Hülle ergänzen (Konstruktor ist privat, ersatzweise einen Test gegen eine echte `createInBackground`-Datenbank mit eingeschränktem `PRAGMA max_page_count`).

2. **Rückkopieren im Fehlerzweig von `restore` kann selbst werfen** (`lib/data/backup/logbook_backup.dart:262-269`).
   Befund: `await previous.copy(live.path)` im `catch` steht ungeschützt. Scheitert `writeDatabase` wegen vollem Speicher (der wahrscheinlichste Fall) und das Zurückkopieren ebenfalls, fliegt die Ausnahme aus `restore` hinaus: die Live-Datei ist dann halb geschrieben, die DB ist geschlossen, `runRestore` (`lib/features/settings/backup_flows.dart:164-188`) fängt nichts, kein Neustart, kein Dialog. Die Originaldaten liegen noch in Datei `before-restore.sqlite` (`previousDatabaseName`), aber die Nutzerin sieht nichts davon. Dasselbe gilt, wenn `closeDatabase()` (Zeile 243) wirft. T46.7 deckt nur den ersten Kopierschritt ab.
   Fix: Rückkopieren in eigenes `try/catch` (Fehler loggen, `RestoreFailed` trotzdem zurückgeben; besser erst nach `.tmp` kopieren und dann `rename`), und in `runRestore` den Aufruf in `try/finally` legen, damit `restart()` immer läuft. Test: `writeDatabase` und Rückkopie scheitern.

3. **Neustart nach `RestoreFailed` erst nach "Logs an Entwickler senden"** (`lib/features/settings/backup_flows.dart:185-187`, `tell` Zeile 76-96).
   Befund: Öffnet die Nutzerin "Logs an Entwickler senden", wartet `tell` auf `await context.push(DiagnosticsScreen.path)`; `restart()` läuft erst nach der Rückkehr. Das ist in Bezug auf Datenverlust sicher (der Neustart überschreibt nichts, `restartAppProvider` öffnet nur die Datei neu, Diagnoseprotokoll liegt in einer Datei, nicht in der DB). Aber: Während der ganzen Zeit ist die DB geschlossen, und die darunterliegenden Seiten (Einstellungen, Logbuch) halten Drift-Streams auf die geschlossene DB. Navigiert die Nutzerin per Zurück-Geste in andere Bildschirme, bekommt sie `StateError`-Fehlerseiten; beendet sie die App währenddessen, passiert nichts Schlimmes (Datei ist intakt). Zusätzlich fehlt vor `ref.read(restartAppProvider)` (Zeile 185) nach dem `await ... log(...)` (Zeile 181) ein `context.mounted`-Check (Riverpod-`ref` nach Dispose wirft).
   Fix: `restart` vor dem ersten `await` im `RestoreFailed`-Zweig holen (wie im `Restored`-Zweig), und besser die Logs-Ansicht bewusst in Kauf nehmen: erst `restart()`, dann den Text als Dialog im neuen Baum zeigen (z. B. Flag im `AppStartupGate`), oder dokumentieren, dass die Seiten bis zur Rückkehr geschlossene DB sehen. Test ergänzen: "Logs senden" antippen, zurück, `restarts == 1`.

4. **`libdc_jni.cpp`: `ExceptionDescribe()` schreibt im Release weiter nach logcat** (`.../cpp/libdc_jni.cpp:32` in `clear_jni_exception`, ebenso Zeile 383).
   Befund: `ExceptionDescribe` gibt den Java-Stacktrace (Exception-Text, hier Keystore-/Alias-Namen) auf stderr/logcat aus und ist nicht durch `LOGCAT` geschützt. Das widerspricht T46.3 ("alle Ausgaben über LOGCAT") und security.md A4. Der Test `native_logging_test.dart:42-53` zählt nur `__android_log_print(`.
   Fix: `#ifndef DIVEDOWN_NO_LOGCAT env->ExceptionDescribe(); #endif` (nur Debug), Test um `ExceptionDescribe` erweitern.

5. **`BLE_SET_ACCESSCODE` meldet bei Fehlschlag `LIBDC_STATUS_IO`** (`libdc_jni.cpp:654-657`).
   Befund: Kotlin `set` verschluckt Keystore-Fehler jetzt selbst (`AccessCodeStore.kt:64-72`), `failed` tritt nur noch bei anderen Java-Ausnahmen ein. Dann bricht libdivecomputer den Download mit IO-Fehler ab, obwohl nur das Merken der PIN misslang (vorher: immer SUCCESS). Das Merken des Codes ist optional ("PIN wird erneut abgefragt").
   Fix: Status immer `LIBDC_STATUS_SUCCESS` (Fehler nur loggen) oder bewusst in der Spec so festlegen. Außerdem Zeile 650: `NewByteArray` kann `nullptr` liefern (nicht geprüft, schon vorher so), Meldung "stored" wird auch bei `failed` ausgegeben (nur Debug).

6. **Teilweise gescheiterter Import bleibt stumm** (`lib/features/import/import_preview.dart:31-39`).
   Befund: `savedIdsOrThrow` wirft nur, wenn nichts gespeichert wurde. Scheitern 3 von 10 Tauchgängen (z. B. Speicher voll mitten im Lauf), meldet die App "7 Tauchgänge importiert" und verlässt die Seite, die drei fehlenden fallen niemandem auf (`ImportService`, `lib/domain/import/import_service.dart:121-123`).
   Fix: Bei `failed.isNotEmpty` zusätzlich Hinweis ("3 konnten nicht gespeichert werden") im Snackbar; Test.

7. **Willkommen-Seite kann doppelte Taucherin anlegen** (`lib/features/onboarding/welcome_screen.dart:34-45`).
   Befund: `create(Diver)` gelingt, `setActiveDiverId` scheitert → Dialog, erneutes "Los geht's" legt eine zweite Taucherin an. Fix: Schritte getrennt behandeln oder `create` + `setActiveDiverId` in eine Transaktion bzw. beim Retry die bereits erzeugte `diver.id` wiederverwenden.

8. **Docs: security.md R5 widerspricht sich jetzt selbst** (`specs/tauchcomputer-import/security.md:142, 151`).
   Befund: Der Nachtrag sagt "öffentlich und kostenlos in den App Store", im gleichen Satz und in Zeile 142 steht weiter "Privat und nicht kommerziell" / "privates Familienprojekt". Die Mitigation "Privat" trägt für einen öffentlichen Eintrag nicht mehr, ADR 0008 nennt das selbst ("die öffentliche Listung macht die App sichtbarer"). Auch `docs/adr/0005-app-grundgeruest-und-build.md:75` ("öffentlicher Store-Eintrag bleibt offen") und der Kopf von ADR 0008 (Empfehlung: App Store erst nach Erlaubnis) sind überholt, der Nachtrag hebt das auf, die Empfehlung steht aber unverändert darüber.
   Fix: R5-Mitigation umformulieren ("Kostenlos, nicht kommerziell; Verteilung öffentlich" statt "Privat"), Zeile 142 anpassen, ADR 0005 Zeile 75 mit Verweis auf ADR 0008 aktualisieren.

### Nice-to-have

1. **Regex-Bewertung (K1), `lib/data/diagnostics/log_sanitizer.dart:62-74`:**
   - `_packetBytes` (`\bdata=[0-9A-Fa-f]+(?:\.\.\.\(\+\d+\))?`) passt exakt auf das Swift-Format (`BleIoStream.swift:652-661`: Kleinbuchstaben-Hex ohne Trenner, optional `...(+N)`, `<empty>` bleibt). Untermatch: `raw_data=` (Unterstrich ist Wortzeichen, `\b` greift nicht), `data: ff`, `data=0x…`, Hex mit Leerzeichen. Aktuell logt nur Swift `data=`, daher kein offener Leak; Android loggt keine Rohbytes (Kotlin/C geprüft). Übermatch: `data=5`, `data=ab` (beliebige Zahl/Kurzwort aus Hex-Zeichen) wird zu `[entfernt]`, harmlos. Fix optional: `\bdata\s*[=:]\s*(?:0x)?[0-9A-Fa-f]{2,}`.
   - `_uuid` ist formal korrekt (8-4-4-4-12, `\b`, behält 4 Zeichen). Es maskiert aber **alle** UUIDs, auch GATT-Service-/Characteristic-UUIDs (`0000fe40-cc7a-…`, Android `BLE_CHARACTERISTIC_READ %s`), die für die Fehlersuche gerade nützlich sind. Test `log_sanitizer_test.dart` bestätigt das sogar (`write withoutResponse 0000FE40-…` wird nur wegen `data=` geprüft). Fix: UUIDs ausnehmen, die auf `-0000-1000-8000-00805f9b34fb` enden oder aus einer bekannten Dienstliste stammen; oder akzeptieren und in security.md erwähnen.
   - Reihenfolge: `_uuid` vor `_mac`, eine UUID enthält keine 6 Hexpaare mit `:`/`-` zwischen allen; kein Konflikt. `_unmatched` ist `caseSensitive: false`, greift auch bei "unmatched device" im Text eines anderen Eintrags ("2 unmatched devices skipped" würde das ganze Log verwerfen, nur wenn so formuliert wäre): `Unmatched device` mit Wortbegrenzung/Zeilenanfang verankern.
   - Release-Fall: die Filterung hängt an `kReleaseMode` (`lib/main.dart:33`); Profile-Builds schreiben ungefiltert. Für TestFlight/App Store ist das irrelevant.
2. **`'restore failed: $error'`** (`backup_flows.dart:181-183`) und **`'backup failed: $e'`** (Zeile 71) loggen `toString()` des Fehlers (Pfade, evtl. SQL). `showSaveFailed` macht es richtig (nur `runtimeType`). Konsistent machen; `_userPath` fängt nur Pfade mit Benutzernamen.
3. **Layering:** `lib/features/common/save_failed_dialog.dart:7` und `fit_import_screen.dart:8` importieren `data/diagnostics/log_sanitizer.dart` nur für Kategorie-Konstanten (`errorLogCategory`, `importLogCategory`). Das entspricht bestehenden Ausnahmen (`backup_flows.dart:9`, `share_dive_screen.dart:9`, `health_import_screen.dart:11`), ist aber ein weiterer Import in Richtung `data/`. Sauberer wäre, die Kategorie-Konstanten nach `domain/diagnostics/` zu verschieben (dort liegt `DiagnosticLog`). `lib/app/storage_full.dart` importiert nur `sqlite3/common` und `dart:io`, ok.
4. **Kosmetik:** In `lib/data/import/health/store_health_dive_source.dart:9-11` steht nach dem Verschieben von `healthLogCategory` ein verwaister Doc-Kommentar ("Log category for the Apple Health import …") ohne Deklaration, direkt vor dem Kommentar der Klasse. Kommentar entfernen oder in `log_sanitizer.dart:21` belassen (dort bereits vorhanden).
5. **`AccessCodeStore.read`** (`AccessCodeStore.kt:75-92`): Beim Umzug alter Werte wird `legacy.remove(key)` vor `cipher.encrypt` ausgeführt; wirft der Keystore dort, ist der alte Code weg (nur PIN-Neueingabe, kein Datenverlust). Die Fänge sind auf `GeneralSecurityException` und `ProviderException` begrenzt; ein `IllegalStateException` o. Ä. aus dem Keystore (kommt auf manchen Geräten vor) würde noch zu JNI gelangen und ist dank `clear_jni_exception` abgefangen, also ok. Kompiliert: `catch (e: …)` mit ungenutztem `e` erzeugt nur eine Warnung, Imports vollständig.
6. **Tests:**
   - `native_logging_test.dart` ist Quelltext-Grep. `T46.2` zählt `#if DEBUG`/`#endif` vor dem ersten `print(`: verschachteltes `#if` oder ein zweites `print(` später würde nicht auffallen (heute gibt es nur das eine, Swift/C-Quellen geprüft). Ein echter Release-Build in CI (`flutter build apk --release`, `xcodebuild -configuration Release`) wäre die belastbarere Absicherung; CI baut aber nur Debug-APK, ein Kompilierfehler im Release-Pfad (siehe C++-Notiz unten) bliebe bis zum Release-Build unentdeckt.
   - `backup_test.dart` (T46.8) prüft den Neustart nur mit `_FakeBackup`. Es fehlt: echter Restore gegen echte DB (Wiederöffnung klappt), Fall "Logs senden" (Wichtig 3), Fall "Rückkopie scheitert" (Wichtig 2).
   - `save_failure_test.dart`: gute Abdeckung der Wiederaufnahme (Eingaben bleiben, Button aktiv, Dialog). Es fehlen: Löschen in der Ausrüstung (Code vorhanden, Zeile 143-148 in `equipment_edit_screen.dart`, nicht getestet), `DiveComputerScreen`/`HealthImportScreen` (nutzen `savedIdsOrThrow`, nur FIT getestet), Teilfehler (Wichtig 6), und "Logs an Entwickler senden" wird nicht angetippt (nur `findsOneWidget`).
   - `store_health_dive_source_test` schickt Einträge weiterhin durch das ungefilterte `MemoryDiagnosticLog`; ein Test, der `sanitizeLogEntry(release: true)` auf die echten Health-Zeilen anwendet, hätte K8 gefunden. T46.5 prüft nur eine handgeschriebene Zeile.
   - `conditions_data_test` T46.6 ist gut (fehlt: `lastWeightAt` mit Katalog-ID, der Test enthält beide Aufrufe, ok).
7. **C++/CMake-Bewertung (Frage 2):** `LOGCAT(...)` → `((void)0)` ist gültig als Ausdrucksanweisung; `LOGCAT(priority, "libdc", "%s", message);` im Lambda kompiliert. Im Release entstehen höchstens Warnungen: `android_LogPriority priority` wird nur noch gesetzt (`-Wunused-but-set-variable`, `libdc_jni.cpp:~910-926`), `ioctl_nr`/`ioctl_type` bleiben benutzt, `code_len`/`pin_len` ebenfalls (nur `code_len` im LOGCAT: `jsize code_len` wird auch für `copy_len` genutzt). Kein `-Werror` in `CMakeLists.txt`/Gradle gefunden. Der Generator-Ausdruck `$<$<NOT:$<CONFIG:Debug>>:DIVEDOWN_NO_LOGCAT>` ist für Ninja-Single-Config (AGP) korrekt: Debug → leer, Release/RelWithDebInfo/Profile → definiert. Außerhalb von `libdc_jni.cpp` gibt es kein `__android_log_print` und keine `printf`-Ausgaben in `libdc_wrapper.c`/`libdc_download.c` (nur `snprintf` in Puffer). Der Forward in `NativeTrace` (Zeilen 934-952) bleibt für WARN/ERROR im Release aktiv, das war schon vorher so und nicht Teil von K2.1 (Antigravity hielt "an NativeTrace statt Flutter" für ein Problem, es ist hier nicht behoben und hier nicht geändert).
   JNI-Prüfungen: `getAccessCode`: Ausnahme wird nach `CallObjectMethod` geräumt, `jCode = nullptr` → Status `UNSUPPORTED`, `jAddress`/`cls` werden unten freigegeben. Liefert Java trotz Ausnahme ein Objekt (nicht möglich), würde die lokale Referenz bis `Detach` bleiben, harmlos. `setAccessCode`: Ausnahme geräumt, lokale Refs freigegeben. Der Lauf an den frühen Rückgaben (`method == nullptr`) räumt weiterhin ordentlich auf.
8. **Swift (Frage 3):** `#if DEBUG` um `print` in `NativeLogger.swift:53-57` ist syntaktisch richtig. `prefix` (Zeilen 43-49) wird im Release nur noch berechnet, aber nicht mehr gelesen; Swift kann dazu eine Warnung ausgeben, keinen Fehler. Optional den `prefix`-Block ebenfalls in `#if DEBUG` legen. Nicht kompiliert (kein Swift-Toolchain hier).
9. **Docs `datenschutz.md` §5 (Frage 7):** Inhaltlich stimmig mit ADR 0008 (öffentlich, kostenlos, App Store plus TestFlight), die Zahlen aus App Store Connect beschränken sich auf Absturzberichte und Zusammenfassungen, §6 nennt sie ebenfalls. Der Text ist in der Gegenwart gehalten ("wird kostenlos über Apples App Store verteilt"), solange die App noch nicht im Store ist, wäre "soll" oder das Datum ehrlicher. Tabelle (Zeile 33) nennt das Diagnose-Protokoll "ohne Orte, Namen, Notizen oder Gesundheitswerte": die Zählungen der Health-Importe (K8, jetzt geschrieben) sind Anzahlen, keine Werte, passt. Für die Einreichung zusätzlich: App-Store-"Datenschutz-Angaben" (Privacy Nutrition Label) und `PrivacyInfo.xcprivacy` gegenprüfen, nicht Teil dieses Diffs.

### Zu den sechs Befunden einzeln
| Befund | Geschlossen? | Anmerkung |
|---|---|---|
| K1 (Log-Leck) | Ja, im Dart-Filter. Swift `print` unter `#if DEBUG`. | Quellen loggen weiterhin, der einzige Gate ist `sanitizeLogEntry`. Offene Nice-to-haves: UUID-Übermaskierung, Regex-Randfälle. |
| K2 (JNI/Keystore) | Weitgehend. | `ExceptionDescribe` im Release (Wichtig 4), Status `IO` beim Setzen (Wichtig 5). |
| K4 (DB geschlossen) | Ja für die Fälle im Test. | Wichtig 2 und 3. |
| K8 (health-Kategorie) | Ja. | Konstante nach `log_sanitizer.dart` verschoben, verwaister Kommentar. |
| K9 (`siteName!`) | Ja. | Query filtert `siteName IS NOT NULL` (`drift_dive_repository.dart:121-124, 187-190`); `!` bleibt, ist nun sicher. |
| K10 (Sackgassen) | Ja für alle fünf genannten Orte. | `_saving` wird zurückgesetzt, `mounted` wird geprüft, Fehlertext enthält nur `runtimeType`. Lücken: Wichtig 1, 6, 7. |

### Urteil
Die Umsetzung schließt die sechs Befunde im Kern und ist sauber getestet (analyze und 642 Tests grün). Vor der Einreichung sollten Wichtig 1 (Speicher-voll in Produktion nicht erkannt), 2 (Rückkopie beim Restore ungeschützt) und 4 (`ExceptionDescribe` im Release) behoben werden; 3, 5, 6, 7 und die Doku-Inkonsistenz (8) sind kleinere Nacharbeiten. Kein Kritisch-Befund, kein Merge-Blocker im engeren Sinn, aber Punkt 2 ist der einzige Pfad mit realem Datenverlust-Potenzial (im Zusammenspiel mit vollem Speicher), die Originaldatei bleibt jedoch als `before-restore.sqlite` erhalten. Der Android-Release-Build und der Kotlin-Test wurden in dieser Umgebung nicht ausgeführt und sollten vor dem Release einmal real laufen.


## Review T47 (Paket 2 aus review-antigravity.md), 2026-11-29

Frischer Reviewer (Phase 60), Umfang: `git diff 1b82ba9..05d066f` (Commits `9090f0a` Tests, `05d066f` Umsetzung), Befunde K3, K5, K6, K7, K11, W7 und W6 (Review T46).

### Geprüft
- `flutter analyze`: keine Befunde. `flutter test`: 665/665 grün (selbst ausgeführt).
- Alle Änderungen gelesen (Dart, C, Swift, Tests, arb), Befundtexte in `review-antigravity.md` (K3 Z. 59, K5 Z. 80, K6 Z. 89, K7 Z. 98, K11 Z. 142) gegen die Umsetzung gehalten.
- `archive` 4.7.1 (pubspec.lock) im Pub-Cache gelesen: `ZipDecoder.decodeBytes` entpackt **lazy** (`ArchiveFile.file(name, zf.uncompressedSize, zf)`, Inhalt erst bei `.content`), und `ZipFile._outputLimit` (`zip_file.dart:346`) begrenzt die Ausgabe auf die im Verzeichnis angegebene Größe. Die Größe aus dem ZIP-Verzeichnis ist also vor dem Entpacken bekannt, und eine zu klein angegebene Größe kann die Grenze nicht umgehen. K6 Teil 1 ist wirklich geschlossen.
- Kein Befund bei: Kopfwert `user_version` Byte 60 big-endian (`startup.dart:58`, korrekt); Journal-Modus (nirgends WAL gesetzt, Standard DELETE); `ImportedDive.checked` (`imported_dive.dart:118-144`) übernimmt Quelle, Zeiten, Ereignisse, Fingerprint, Geräteposition und Tauchplatz unverändert, `DiveTank` hat nur die fünf kopierten Felder; Tankvolumen 0–50 l ist vernünftig (Doppel-12er = 24 l, Doppel-18 = 36 l); `dive_callback` mit `return 0` beendet `dc_device_foreach` mit `DC_STATUS_SUCCESS`, `libdc_download.c:1106` wertet das als abgeschlossen; PartlySaved in FIT-, Tauchcomputer- und Health-Bildschirm laufen alle über `savedIdsOrThrow` und damit über denselben Fang in `import_preview.dart:132`.

### Kritisch
Keine.

### Wichtig
1. **K7 Sample-Kappung C gegen Dart widersprüchlich** – `libdc_download.c:166` kappt bei genau `DIVEDOWN_MAX_SAMPLES 100000`, Dart lehnt aber nur `samples.length > maxSamplesPerDive` (`plausibility.dart:74`, ebenfalls 100000) ab. Ein Tauchgang mit mehr Samples kommt also mit abgeschnittenem Profil **ohne Warnung** als plausibel durch; der Kommentar in C („Dart side rejects dives above the sample limit“) stimmt nicht. Konsistenter Zustand im C-Puffer ist gegeben (ausstehendes Sample wird verworfen, `sample_count` bleibt gültig), aber das Ergebnis ist stilles Abschneiden. Fix: in C bei `DIVEDOWN_MAX_SAMPLES + 1` kappen (dann lehnt Dart mit `tooManySamples` ab) oder einen Marker setzen. Der Test `native_limits_test.dart` prüft nur Textfragmente und würde das nicht merken.
2. **K3 Altdaten und stille Wirkung** – `normalizeSerial` wirkt nur auf neu gemeldete Seriennummern. Ist in der Datenbank schon `""` oder `"0"` als `known.serial` gespeichert (genau der Fall, den K3 Teil 2 beschreibt), dann: `stored != null && serial == null` (`dive_computer_registry.dart:165`) → `FingerprintKept` für immer (Fingerprint wird nie mehr fortgeschrieben, jeder Download holt wieder alles, bis 2.000), und meldet das Gerät später eine echte Nummer, gibt es einen `SerialMismatch` (Z. 169). Fix: `stored` ebenfalls normalisieren (`normalizeSerial(known.serial)` in `finish`, `ensure`, `download` Z. 114) oder einmalig in der Datenbank bereinigen.
3. **K5 Start wird blockiert, wenn die Kopie scheitert** – `startup.dart:63` `database.copy(...)` wirft bei vollem Speicher (`FileSystemException`); `openAppDatabase` und `main.dart:_openDatabase` (Z. 52-55) fangen das nicht, die App startet dann nicht mehr (bei jedem Start erneut). Dazu bleibt eine halb geschriebene `before-migration.sqlite` liegen und hat die vorherige gute Kopie ersetzt. Die Entscheidung „Migration nur mit Kopie“ ist vertretbar (G4), muss aber eine Meldung statt eines Absturzes bringen. Fix: in eine temporäre Datei kopieren und dann umbenennen; bei Fehler entscheiden und dokumentieren (entweder ohne Kopie weiter und protokollieren, oder verständlicher Fehlerbildschirm „Zu wenig Speicher für die Aktualisierung“); Test für den Fehlerfall ergänzen.
4. **K3 Teil 1 nur halb nach Befundtext** – bei `serial == null` und gespeicherter Nummer bleibt der Fingerprint zwar erhalten, aber es gibt weder `serialMismatch` in `download()` (`dive_computer_import.dart:111-115`) noch eine Anzeige für `FingerprintKept` (`dive_computer_screen.dart` wertet `SaveResult.outcome` nirgends aus). security.md A1 sagt „die App warnt“. Die Tauchgänge des unbekannten Geräts werden außerdem gespeichert und einem bekannten Gerät zugeordnet. Das ist als Absicherung des Fingerprints in Ordnung, die Warnung fehlt. Entweder Warnung/Hinweis ergänzen oder A1 in security.md auf „Fingerprint bleibt“ präzisieren.

### Nice-to-have
1. `logbook_backup.dart:229` `Uint8List.fromList(content)` kopiert die Datenbank (bis 512 MB entpackt → Spitze ~1 GB, `maxUnpackedBackupBytes` Z. 23); `readBytes()` direkt nutzen und die Grenze deutlich senken (z. B. 256 MB, das Maximum für das komprimierte Archiv ist 200 MB).
2. `logbook_backup.dart:252-275` `_intact` läuft synchron auf dem UI-Isolate (`writeAsBytesSync`, `quick_check`) und wird bei `inspect` **und** `restore` je einmal ausgeführt; bei großen Logbüchern ruckelt die Oberfläche. Fix: in `Isolate.run` oder einmal merken. Probe-Datei liegt im Datenbankordner (vom Backup ausgeschlossen, wird im `finally` gelöscht, bei Prozess-Ende bleibt ein Rest, der beim nächsten Mal überschrieben wird): in Ordnung. `import 'package:sqlite3/sqlite3.dart'` in der Datenschicht ist ok (direkte Abhängigkeit in pubspec).
3. Reihenfolge `newerVersion` (Z. 240) vor `user_version`-Prüfung (Z. 243): ein Manifest mit `schemaVersion` > 3 und anderer Kopfnummer meldet `newerVersion` statt `corrupt`; harmlos, da das Logbuch in beiden Fällen unberührt bleibt. Der Test für die ZIP-Bombe prüft nur ehrlich angegebene Größen; die Lüge in der Kopfgröße ist durch `archive` abgefangen, aber ohne eigenen Test.
4. `startup.dart:46-63` bei vorhandener `-journal`-Datei (Absturz mitten in einer Transaktion) ist die Hauptdatei ohne das Journal nicht konsistent; die Kopie sollte dann das Journal mitnehmen oder die Datei überspringen. Sehr seltener Fall.
5. K7: Wird bei 2.000 Tauchgängen abgebrochen (C und Dart), meldet der Download „abgeschlossen“ und der Fingerprint des neuesten Tauchgangs wird gespeichert; ältere werden nie mehr geholt, der Nutzer erfährt es nicht. Ein Hinweis in der Vorschau wäre ehrlicher. Health: `maxWorkouts = 2000` sortiert absteigend nach Startdatum, korrekt.
6. K11 `plausibility.dart:145-153`: war der Kopfwert null, werden Min/Max jetzt aus den Samples gefüllt (vorher blieb er leer); das ist nützlich, aber eine stille Verhaltensänderung. Nicht geprüft: Ø-Tiefe größer als Maximaltiefe, Min-Temperatur größer als Max-Temperatur, negative Ereigniszeiten. Verworfene Samples werden weiterhin nicht protokolliert (laut tasks.md bewusst auf Paket 3 verschoben).
7. W7 `drift_dive_repository.dart:153-190` `_newestAtSite`: korrekt (Dart-`toLowerCase`/`trim`, Katalog-ID gewinnt wie vorher, nach Datum und Nummer absteigend). Bei Name plus Katalog-ID wird nicht in SQL gefiltert, sondern alle Tauchgänge der Taucherin mit Ortsnamen und notiertem Wert geladen (nur `DiveRow`, ohne Samples); bei einigen tausend Tauchgängen unkritisch, bei „Zuletzt bei …“ aber bei jedem Öffnen des Formulars. Optional: SQL auf `siteCatalogueId = ? OR siteName IS NOT NULL` beschränken oder `LIKE` auf ASCII-Teil.
8. W6 `import_preview.dart:132-146`: Der Fingerprint des Tauchcomputers ist beim Werfen von `PartlySaved` schon geschrieben (`DiveComputerImport.save` ruft `finish` vor `savedIdsOrThrow`), und zwar auf den neuesten **gespeicherten** Tauchgang; ein gescheiterter neuerer Tauchgang wird beim nächsten Mal erneut geholt. Richtig. Die Ursache des Fehlers (z. B. Speicher voll) wird bei Teilerfolg nicht angezeigt, nur die Zahl; und die Seite wird verlassen, sodass die gescheiterten nicht direkt wiederholt werden können.
9. Tests: `native_limits_test.dart` ist Quelltext-Grep (kein Nachweis des C-Verhaltens; ein Kompilier- oder Ausführungstest der C-Datei fehlt, in der Umgebung nicht möglich). Fehlende Fälle: K3 mit bereits gespeichertem `"0"` (Wichtig 2), K5 Kopie scheitert (Wichtig 3), K5 Version > aktuell oder Datei < 64 Byte, K6 Größe im ZIP-Kopf gelogen, W6 für Tauchcomputer- und Health-Pfad (nur FIT getestet), Dart-Test für das 2.000er-Limit nutzt die Obergrenze, aber nicht den Rand 2.000/2.001 mit Fingerprint.

### Schließt jede Korrektur den Befund?
| Befund | Geschlossen? |
|---|---|
| K3 | Teil 2 für neue Geräte ja, Altdaten nein (Wichtig 2); Teil 1 Fingerprint ja, Warnung nein (Wichtig 4). Alle-Nullen als „keine Seriennummer“ ist richtig (libdivecomputer meldet 0, wenn es keine hat); Geräte, die nie eine Seriennummer melden, laufen unverändert (`stored == null`), T17.x grün. |
| K5 | Ja im Normalfall, Fehlerfall offen (Wichtig 3). |
| K6 | Ja (Größe vor dem Entpacken, Header, `quick_check`, Reihenfolge ok). |
| K7 | Dart und Swift ja; C im Kern ja, aber Wichtig 1. |
| K11 | Ja (NaN, doppelter Druck, Kopfwerte, Flaschen, negative Zeit); Protokollierung und FIT-Obergrenze bewusst später. |
| W7 | Ja. |
| W6 | Ja für alle drei Bildschirme. |

### Urteil
Keine kritischen Befunde, die Korrekturen sind im Kern richtig, sauber getestet und analyze/665 Tests grün. Vor dem Einreichen sollten Wichtig 1 (stilles Abschneiden), 2 (Altdaten-Seriennummer), 3 (Start blockiert bei voller Platte) behoben werden; Wichtig 4 ist eine Entscheidung (Warnung bauen oder Spec anpassen). Der C-Teil konnte hier nicht gebaut werden und gehört in den nächsten Build auf iOS und Android.


## Review T48 (Paket 3a aus review-antigravity.md), 2026-11-29

Geprüft: `git diff b52c671..743f3f0` (Tests `97edb57`, Umsetzung `743f3f0`) gegen die Befundtexte W1, W2, W8, W9, W10, W11, N5 in `review-antigravity.md` und die Beschreibung in T48 (`tasks.md`). Frischer Reviewer, nur diese Spanne.

### Selbst ausgeführte Prüfungen
- `flutter analyze`: keine Befunde. `flutter test`: 683/683 grün.
- Scratch-Skript unter `/tmp/scr/t.dart` (nicht im Repo) ruft `sanitizeLogText` mit rund 40 Zeichenketten auf (Zeitstempel, Tiefen, Versionen, Koordinaten in allen Schreibweisen, Seriennummern, Pfade).
- Kotlin und Swift nur gelesen, nicht kompiliert (kein Android-/Xcode-Toolchain hier; `SharedFileIntakeTest.kt` und `UnsupportedComputersTest.kt` laufen erst mit W19 in der CI). Nach dem Lesen kompilieren beide: `Char.isISOControl()` existiert in Kotlin/JVM, `val (name, size) = try { describe(uri) } catch { Pair(uri.lastPathSegment, null) }` hat den gemeinsamen Typ `Pair<String?, Long?>` (Pair ist kovariant), Swift `parts[1].allSatisfy(\.isHexDigit)` ist auf `Substring` (Elemente `Character`) gültig, `parts[0] == "s19"` ebenso.

### Kritisch
Keine.

### Wichtig
1. `lib/data/diagnostics/log_sanitizer.dart:97-100` (`_coordinatePair`): Das Trennzeichen ist jetzt optional (`[,;]?`) und drei Nachkommastellen genügen. Dadurch wird jedes Paar aus zwei Dezimalzahlen mit drei Nachkommastellen zerstört: `avg 12.345 13.456` und `temp 21.500 22.250` werden zu `… [Ort entfernt]` (selbst belegt). Der Befund W2 verlangte nur `27.812, 33.920` (mit Komma). Folge: Diagnosewerte (Tiefen-/Temperaturreihen, Dauern in Sekunden mit Bruch) gehen verloren, und die Tests prüfen keinen solchen Fall. Fix: Trennzeichen wieder Pflicht (`\s*[,;]\s*`), für „ohne Komma“ nur mit Richtungsbuchstaben (`27.812N 33.920E`) oder Schlüsselwörtern (`lat`/`lon`) zulassen; Negativtest `avg 12.345 13.456` und `21.500 22.250` ergänzen.
2. `log_sanitizer.dart:114-117` (`_userPath`): `[^\\/\n]*` für den Benutzernamen läuft bis zum Zeilenende, wenn kein weiterer Trenner folgt. `path /home/max and then more` wird zu `path [entfernt]`; `/home/max failed: code 5` verliert „failed: code 5“. Das ist genau die Zeile eines Fehlers am Benutzerordner und zerstört die eigentliche Diagnose. Fix: den Namen auf höchstens 2-3 Wörter ohne `:` und ohne Satzzeichen begrenzen (`[^\\/\n:]{1,40}`), oder Leerzeichen im Namen nur zulassen, wenn danach ein Trenner folgt (Lookahead `(?=[\\/])`, sonst bis zum ersten Leerzeichen wie vorher).
3. `lib/data/import/divecomputer/plugin_dive_computer_source.dart:101-111`: Ein Tauchgang, den der Adapter nicht lesen kann, wird mit `catch (Object) {}` still verworfen: kein Log, keine Zählung, kein Hinweis. Security G1 verlangt „verwerfen und loggen“; der Nutzer sieht „fertig“ mit weniger Tauchgängen, und wenn der verworfene nicht der neueste ist, wird sein Fingerprint übersprungen und er nie nachgeholt. Fix: unter `importLogCategory` eine Zeile ohne Werte loggen („1 Tauchgang nicht lesbar“) und im Ergebnis zählen (wie `PartlySaved`).
4. W1 ist nur zur Hälfte geschlossen und nicht als Rest dokumentiert: `MainActivity.kt` startet weiter pro Intent einen eigenen `Thread`, `pendingShare` bleibt ein Einzelslot (zweites Teilen vor dem Abholen überschreibt das erste), und `deliver` (Z. 114-121) wirft das Ergebnis bei `isFinishing || isDestroyed` weg, statt es zu behalten (z. B. bei Aktivitätsneustart während des Lesens geht die Datei verloren). Fix: entweder die drei Punkte in T48 als „bewusst nicht“ mit Grund eintragen (ein Teilen zur Zeit, Nutzer teilt selten schnell nacheinander) oder `Executors.newSingleThreadExecutor()` und `pendingShare` bei zerstörter Activity setzen statt verwerfen.
5. W3 (siehe „Begründungen“ unten): Die Begründung deckt nur die Datenbank ab, nicht den Keychain-Teil des Befunds, und nennt nicht `NSFileProtectionCompleteUnlessOpen`.

### Nice-to-have
1. `log_sanitizer.dart:99-105` (`_degrees`): Grad und Dezimalminuten (`27°48.7'N`) bleiben im Klartext (selbst belegt); nur Minuten ohne Dezimalstellen werden erkannt. Außerdem bleibt bei `27.8123°N` das `°N` stehen (kosmetisch). Fix: `\d{1,2}(?:[.,]\d+)?['′]`.
2. `log_sanitizer.dart:84-88` (`_serial`): `"serial":12345678` (JSON), `serial: "12345678"`, `Serial 12345678` und `serial number: 1234…` (ohne `=`/`:` direkt am Wort) kommen unverändert durch. Nicht Teil von W2, aber derselbe Leck-Typ. Fix: optionales Anführungszeichen und Leerzeichen als Trenner nur nach `serial number`.
3. `log_sanitizer.dart:92` (`_coordinate`): Das optionale `[NSEWnsew]?` frisst direkt angehängte Buchstaben: `12.3456s` wird zu `[Ort entfernt]econds`-artigem Rest, Zeitstempel mit vier und mehr Nachkommastellen (`10:00:00.123456`) werden zu `10:00:[Ort entfernt]`, `fw 1.0.1234` zu `1.[Ort entfernt]`. Die ersten beiden gab es schon vor T48 (Mikrosekunden von `toIso8601String`), `2026-11-29T10:00:00.000Z` bleibt heil (selbst belegt). Fix: Buchstabe nur mit Lookahead `(?![A-Za-z])` nehmen und Zeitstempel/Versionen vorher ausnehmen (`(?<![:\d.])`).
4. `import_service.dart:203-204` (`_replace`): Hat der alte Tauchgang Koordinaten, aber keinen Namen (GPS ohne Platz), ersetzt `fresh.siteLat` sie jetzt, auch durch null; vorher blieben die eigenen. T25.3 (leerer Platz bekommt die Koordinaten der Vorschau) bleibt korrekt: `old.siteName == null` nimmt `fresh`. Fix: `old.siteName != null || old.siteLat != null ? old… : fresh…`, oder bewusst lassen und kurz kommentieren.
5. `manual_dive_draft.dart:313-317`: Die Angleichung `max = min` greift bei jedem Speichern, auch wenn die Originaldaten schon `min > max` hatten und nur die Notiz geändert wurde; ein Import wird dadurch still „repariert“. Harmlos, aber eine Datenänderung ohne Nutzerabsicht. Gleiches gilt für He-Kürzung (nur bei geändertem O₂, also gewollt).
6. `device_channel.dart:15`: `sdkInt() ?? 0` lenkt `permission_bluetooth_access.dart:26` auf den Standort-Zweig (`>= 31` falsch). Auf modernem Android ist diese Berechtigung im Manifest nicht deklariert, der Nutzer sähe „Berechtigung abgelehnt“ statt eines Kanalfehlers. Besser 31 oder eine Ausnahme mit Code melden.
7. Tests: siehe Abschnitt „Tests“.

### Schließt jede Korrektur den Befund?
| Befund | Geschlossen? |
|---|---|
| W1 | `content://`-Prüfung ja, `describe`-Rückfall ja, `isDestroyed`-Prüfung teilweise (Ergebnis geht verloren); Thread-Pool und Einzelslot offen und nicht dokumentiert (Wichtig 4). |
| N5 | Ja (`.` und Steuerzeichen; Kotlin-Test vorhanden, noch nicht ausgeführt). |
| W2 | Seriennummer-Varianten, Bindestriche, `27.8123N`, `27,8123`, Paar mit drei Stellen, DMS ja; Benutzerpfad mit Leerzeichen ja, aber mit Nebenwirkung (Wichtig 2); Paarregel zu weit (Wichtig 1). |
| W8 | Ja. Formel geprüft: Start 101 → 1, kleinste Nummer 5: `minStart = 1 - (5 - 100) + 1 = 97`; Bedingung `5 + delta >= 1` ⇔ Start ≥ 97, also stimmt der Hinweis. Transaktion deckt Verschieben und Startnummer. Nebenwirkung auf andere Taucher: keine (`WHERE diver_id`). Soft-gelöschte Tauchgänge werden wie vorher nicht verschoben. |
| W9 Teil 2 | Ja. |
| W9 Teil 3 | Ja: Dauer ≥ „1“, Originalsekunden bleiben bei unverändertem Feld (`duration == before?.duration`), `max ≥ min`, `He ≤ 1 − O₂`. |
| W9 Teil 1 | Bewusst nicht (siehe unten). |
| W10 | Teil 1 ja (Android und iOS, Regex/Split gleichwertig, Groß/klein über `lowercase`), Teil 2 ja (`tryParse`, `try/catch`), aber stilles Verwerfen (Wichtig 3). Listener-Leck (`subscription` vor `onListen`) nicht angefasst und nicht erwähnt. |
| W11 | Health (kurze Liste, NaN, ∞, `MissingPluginException`), `sdkInt`, Teilen-Handler ja. `EmailFeedbackMailer` bewusst offen (in T48 vermerkt). Kanäle: `on Error` in `diveWorkouts` fängt `RangeError`, `ArgumentError`, `UnsupportedError`, `TypeError` und versteckt damit keine echten Fehler, weil er auf `bad_data` abbildet; `FormatException` wäre nicht erfasst, kommt hier aber nicht vor. `_read` macht jetzt jede Nicht-Map zu `unreadable`; ein falscher `name` wird zu `''`/null, ohne Absturz. |

### Begründungen „bewusst nicht geändert“
- W3 (iOS-Dateischutz): Die Begründung (gesperrtes Gerät während Download, SQLite kann kein Journal anlegen) gilt für `Complete`, nicht für `NSFileProtectionCompleteUnlessOpen`, das genau dafür gedacht ist (offene Dateien bleiben nutzbar, neue können auch bei gesperrtem Gerät angelegt werden) und der Spec-Zeile „wo machbar“ näher käme. Für den Keychain-Eintrag der BLE-Zugangscodes (`AfterFirstUnlock` statt `WhenUnlocked`) fehlt jede Begründung; er wird nur beim Verbinden im Vordergrund gelesen und wäre ohne Datenverlust-Risiko schärfbar. Ich halte das Zurückstellen der Datenbank für vertretbar, den Keychain-Teil und `CompleteUnlessOpen` sollte der Mensch entscheiden und in security.md A5 festhalten.
- W4 teilweise: `before-restore.sqlite` liegen zu lassen ist nachvollziehbar (einziger Rückweg), aber es ist eine unverschlüsselte Kopie des alten Logbuchs ohne Ablauf; sinnvoll wäre „löschen beim übernächsten erfolgreichen Start“ oder ein Hinweis in den Einstellungen. Der Rest (Inbox, `share/`, Picker-Cache) ist mit Paket 3c terminiert, das ist in Ordnung.
- W5: Als Doku-Lösung schlüssig (ganze Datei, `app_meta` hält den aktiven Taucher und die Katalogversion zusammen). Die Behauptung „kein WAL“ habe ich in `lib/data/local` nicht widerlegt (kein `journal_mode`-Pragma gefunden), aber auch nicht an der Laufzeit geprüft; ein kleiner Test (`PRAGMA journal_mode` = `delete`) würde die Aussage im ADR absichern.
- W9 Teil 1: Vertretbar für Tauchcomputer (Geräte liefern keine Beinahe-Duplikate). Für Datei-Importe (UDDF/Mehrfach-FIT, falls je angeboten) ist die Aussage nicht belegt; dann wird der zweite als „Bitte bestätigen“ übersprungen, nicht verloren. Akzeptiert.

### Tests: Nachweis oder falsche Sicherheit?
- Echter Nachweis: `settings_test.dart` (Hinweistext, Zahlen unverändert, Startnummer unverändert), `manual_dive_draft_test.dart`, `import_service_test.dart` (benannter Platz ohne Koordinaten), `health_channel_test.dart` (3 Fehlerreihen, fehlender Kanal), `device_channel_test.dart`, `parsed_dive_adapter_test.dart`, Serien-/Pfad-Fälle des Log-Filters.
- Schwach: `test/plugin/platform_intake_test.dart` prüft nur, dass im Quelltext die Zeichenkette `SharedFileIntake.acceptsScheme(uri.scheme)` bzw. `isSuuntoOceanName` vorkommt; ein auskommentierter Aufruf oder ein vergessenes `return` besteht ihn. Das ist ein Platzhalter, kein Nachweis (bis W19 die Kotlin-Tests ausführt; Swift hat gar keinen Test). Der Koordinatentest des Log-Filters prüft nur „keine zwei Ziffern vor `.`/`,`/`°`“, nicht den erwarteten Text, und enthält keinen Negativfall für die neue Paarregel (Wichtig 1) oder das neue Pfad-Muster (Wichtig 2); `2026-11-29T10:00:00.000Z` ist nicht abgedeckt, obwohl es hier funktioniert. `shiftNumbers`-Test prüft nur den Erfolgsfall; Atomarität (Abbruch nach dem Verschieben, Startnummer unverändert) ist nicht bewiesen. Der `try/catch` in `plugin_dive_computer_source.dart` hat keinen Test. Der Teilen-Test deckt den `isDestroyed`-Fall nicht ab.

### Urteil
Keine kritischen Befunde. Die Kernfehler W8, W9 (2, 3), W10, W11 sind richtig und mit echten Tests geschlossen; W1 und W2 sind ausgeführt, haben aber zwei Fehler der neuen Regexe (Paarregel zu breit, Benutzerpfad frisst Zeilenrest), die nützliche Diagnose zerstören, und W1 lässt Thread-Pool/Einzelslot ungenannt offen. Vor dem Mergen: Wichtig 1-3 beheben (Regex-Anpassung, Log beim verworfenen Tauchgang) und Wichtig 4 als Entscheidung dokumentieren; die Plattform-Tests (Kotlin/Swift) bleiben bis W19 ohne Ausführungsnachweis.

## Review T49 (Paket 3b aus review-antigravity.md), 2026-11-29

Gegenstand: `df48c4f..322dd2d` (ohne `review.md`) und der rote Test-Commit `89b6f77`. Frischer Reviewer, nichts am Quelltext geändert.

### Geprüft
- `flutter analyze`: keine Befunde. `flutter test`: 700/700 grün (tasks.md nennt 699; der Unterschied ist belanglos).
- Diff gelesen: `providers.dart`, `load_error_card.dart`, Detail, Teilen, Statistik, Logbuch, Vollbild-Profil, Diagnose, Backup-Flow, `profile_chart.dart`, `manual_dive_screen.dart`, `app_de.arb` und die erzeugten Lokalisierungen.
- `share_plus` 13.3.1 im Pub-Cache gelesen (Android `Share.kt`, `ShareSuccessManager.kt`; iOS-Plugin; Plattform-Interface), um die Rückgabewerte zu prüfen.
- Rote Tests gelesen: Jeder prüft das neue Verhalten, nicht nur „läuft durch“.

### Kritisch
Keine.

### Wichtig
Keine, die den Merge blockieren.

### Nice-to-have
1. `lib/features/logbook/profile_fullscreen_screen.dart:73` und `:88`: `context.pop()` wirft in go_router, wenn nichts auf dem Stapel liegt. Die Route wird in der App nur per `push` geöffnet (`dive_detail_screen.dart:230`), also heute nicht erreichbar. Fix: `context.canPop() ? context.pop() : context.go(LogbookScreen.path)`.
2. `profile_fullscreen_screen.dart:46-92`: Im Fehler- und Nicht-gefunden-Zustand bleibt die Seite im erzwungenen Querformat (`initState` setzt es vor dem Laden). Das ist harmlos, `dispose` setzt `setPreferredOrientations(const [])` zurück, aber der Hinweistext erscheint im Querformat. Außerdem hat der Fehlerzustand kein „Erneut versuchen“ (nur ✕). Fix: optional `LoadErrorCard` mit Retry verwenden.
3. `lib/app/providers.dart:198`: `status != dismissed` zählt `unavailable` als Erfolg. Das ist die richtige Richtung (ein erfolgreiches Teilen soll nie verworfen werden). Auf Android liefert share_plus 13.3.1 nach dem Chooser `""` = `dismissed`, wenn kein Ziel gewählt wurde, sonst den Komponentennamen = `success`; `unavailable` nur ohne Activity oder bei einem zweiten, nicht abgewarteten Aufruf. iOS: `completed` = `success`, sonst `dismissed`. Der Erfolg bleibt unscharf: Ein Ziel, das der Nutzer danach selbst abbricht (Mail-Entwurf verworfen), zählt als gesichert, und wenn ein Hersteller-Chooser den Rückruf nicht auslöst, würde eine echte Sicherung als abgebrochen gelten (nur: Erinnerung bleibt, kein Datenverlust). Fix: kein Code nötig; ein Satz in `docs/` oder im Kommentar („Teilen heißt Ziel gewählt, nicht gespeichert“) und ein Test auf dem Gerät beim nächsten Release-Check (Android: Chooser mit Zurück schließen, dann „Dateien“ wählen).
4. `lib/features/logbook/share_dive_screen.dart:111`: Der Rückgabewert wird ignoriert. Das ist hier richtig (abgebrochenes Teilen ist kein Fehler, `_busy` wird im `finally` zurückgesetzt, kein Snackbar). Kein Fix.
5. `lib/features/common/load_error_card.dart:5`: `common` importiert `settings/diagnostics_screen.dart` (Feature importiert Feature). `logbook_screen.dart` importierte `settings/backup_flows.dart` schon vorher, also kein neuer Bruch; die Zyklusgefahr ist gering. Fix (optional): Pfadkonstante in `lib/app/` ablegen.
6. `load_error_card.dart:44`: `context.push(DiagnosticsScreen.path)`: Die Route liegt auf oberster Ebene mit `parentNavigatorKey: _rootNavigatorKey` (`router.dart:53-57`), funktioniert also aus Logbuch, Statistik, Detail und Teilen-Seite. Kein Test für den Tipp auf „Logs an Entwickler senden“ (die Tests prüfen nur, dass der Button da ist). Fix: ein Test `tap` + `currentLocation == '/diagnostics'`.
7. `test/features/logbook/dive_detail_test.dart` (T49.5): Der Retry-Test prüft nur, dass der Fehlertext verschwindet, nicht, dass der Tauchgang erscheint. Fix: eine Erwartung auf einen Wert aus `exampleDive`.
8. `test/l10n/plurals_test.dart:11`: Deckt 1 und 3 ab, nicht 0 und nicht die Tausenderzahl; `diagnostics_test.dart:67` prüft nur „50“. Dass „1.234“ weiter gilt, folgt aus dem erzeugten Code (`NumberFormat.decimalPattern('de')`), ist aber ohne Test. Fix: `expect(l10n.diagnosticsMore(1234), '… 1.234 weitere Zeilen')`.
9. Import-Reihenfolge: `import '../common/load_error_card.dart';` steht in vier Dateien nach den Geschwister-Imports (`dive_detail_screen.dart:19`, `logbook_screen.dart:19`, `share_dive_screen.dart:16`, `statistics_screen.dart:14`). Der Analyzer meldet nichts; rein kosmetisch.
10. `app_de.arb:68` `reminderLast` („vor {days} Tagen“) hat keinen Plural. Die Karte erscheint erst nach der Fälligkeitsgrenze (mehrere Tage), 1 Tag ist praktisch unerreichbar. `lastUsedDaysAgo` (`:429`) deckt „gestern“ separat ab. Kein Handlungsbedarf, aber bei einer Änderung der Grenze mit prüfen.

### Fragen aus dem Auftrag
1. **Schließt jede Korrektur den Befund?** Ja. Plurale: `=1{…} other{…}` ist korrektes Deutsch (0 wird „0 weitere Zeilen“/„0 Minuten“, wie im Deutschen üblich). `diagnosticsMore` ist jetzt `int` mit `format: decimalPattern`; der erzeugte Code (`app_localizations_de.dart:77-`) nutzt `NumberFormat.decimalPattern(localeName)` mit `de`, also weiterhin „1.234“. `restoreSummary` behält Datum und Zahl. Offene Plurale bleiben nirgends sonst in der `.arb` (Stichprobe über alle `{count}`-Texte).
2. **share_plus:** siehe Nice 3; Android und iOS zählen ein echtes Teilen als Erfolg. Alle drei Aufrufer: Diagnose (`diagnostics_screen.dart:38`, ignoriert den Wert, sinnvoll), Teilen-Bild (`share_dive_screen.dart:111`, ignoriert, sinnvoll), Sicherung (`backup_flows.dart:66`, prüft; bei Abbruch `return` ohne `lastBackupAt` und ohne Snackbar, passt).
3. **LoadErrorCard:** Siehe Nice 5 und 6. Der Karteninhalt ist jetzt in `SingleChildScrollView`, damit er im Querformat/mit großer Schrift nicht überläuft; gut.
4. **Fehlerbehandlung Detail/Teilen/Vollbild:** `ref.invalidate(diveDetailProvider(id))` ist bei `autoDispose.family` korrekt: Der Provider wird neu aufgebaut, der Test zeigt es. Vollbild: `isLoading` zeigt leer, danach Text und ✕; `pop` funktioniert, weil per `push` auf dem Root-Navigator geöffnet (Nice 1). Der Querformat-Reset in `dispose` bleibt wie vorher.
5. **Info-Snackbar, signed, `minuteRows`, TextPainter:** Alles richtig. Snackbar nutzt `hideCurrentSnackBar` zuerst. `signed: true` nur für die Wassertemperatur. `minuteRows` liefert die erste Probe jeder Minute, bei lückenhafter Reihenfolge nur bei aufsteigender Zeit korrekt (Proben sind sortiert). `TextPainter.dispose()` wird nach `paint` aufgerufen, der Painter wird nicht wiederverwendet (`painter` ist lokal), keine Regression.
6. **Offen/bewusst nicht (T49):** Angemessen. Die Skeleton-Zeilen (lokale DB) und die deutschen Texte in `lib/domain/` (nur Deutsch, Konstitution §2) sind nachvollziehbar. Paket 3c (Logs senden bei FIT/Health/Tauchcomputer, Warn-Ereignisse, Druckachse, Fortschritt Wiederherstellen, `mounted`) ist sichtbar, aber kein Datenverlust; nichts davon muss vor dem Merge sein. Eine klare Folge: Wer bei einem Importfehler „Logs senden“ erwartet (ui-spec §5.7), bekommt es erst mit 3c.
7. **Tests:** Echter Nachweis, jeder Test war vorher rot (`89b6f77`) und ist jetzt grün; Schwächen in Nice 6 bis 8.

### Urteil
Keine kritischen und keine wichtigen Befunde; W12, W13 (Teile) und W17 sind wie beschrieben geschlossen. Mergefähig. Die Nice-to-haves 1, 6, 7 und 8 sind kleine Test- und Robustheitsnachträge und können mit Paket 3c kommen.

## Review T50 (Paket 3c aus review-antigravity.md), 2026-11-30

Umfang: `git diff e0c6da6..509500e` (ohne `review.md`), Branch `claude/nice-cori-n4f6mx`. Frischer Reviewer, nur lesend.

### Geprüft
- `flutter analyze`: keine Befunde. `flutter test`: 716/716 grün. `dart format --set-exit-if-changed lib test tool integration_test`: 0 Änderungen (CI-Schritt wäre grün).
- `git ls-remote https://github.com/flutter/flutter.git refs/tags/3.47.0`: `4cf24164269a5ebf0c16a028a00727d0e77bbb05`, identisch mit `.github/flutter-commit.txt` und mit `frameworkRevision` des lokalen SDK 3.47.0. Der Tag ist leichtgewichtig (keine `^{}`-Zeile), `rev-parse HEAD` liefert also den Commit; bei einem annotierten Tag würde `git clone --branch` ebenfalls den Commit auschecken, `HEAD` bliebe richtig.
- Workflow-Policy gegen die drei echten Workflows (`ci.yml`, `ios-release.yml`, `screenshots.yml`): keine Fehlalarme (Test T19.12 grün). Zusätzlich mit einer Wegwerf-Testdatei 13 Umgehungsfälle durchgespielt (danach gelöscht, `git status` sauber).
- SQL der Profil-Ausdünnung gelesen und gerechnet: n = 3600, Schritt = (3600+118)/119 = 31 (Ganzzahldivision, da beide Operanden INTEGER), 117 Punkte plus Ende plus tiefster Punkt; `MAX(1, x)` mit zwei Argumenten ist in SQLite die skalare Funktion. Fensterfunktionen brauchen SQLite ≥ 3.25; `sqlite3` 3.5.2 bündelt per Build-Hook ein neueres SQLite, also in Ordnung.
- Nicht ausführbar hier: Gradle/Android-SDK (Kotlin-Tests), macOS/Swift (`dump-package`). Beides bleibt unbewiesen bis zum ersten CI-Lauf.

### Kritisch
Keine.

### Wichtig
1. `lib/features/logbook/dive_detail_screen.dart:63-66` — Löschen: `ref.refreshDives()` wurde hinter `if (!context.mounted) return;` verschoben. Ist die Seite nach dem `await repository.delete` weg, bleibt das Logbuch mit dem gelöschten Tauchgang stehen (und der Rückgängig-Hinweis fehlt). Vorher wurde immer aktualisiert. Fix: den schon geholten `container` nutzen, `refreshDivesIn(container)` direkt nach dem `await`, vor der `mounted`-Prüfung.
2. `lib/features/settings/settings_screen.dart:226-283` (`_startNumber`) — W14 nur halb behoben: Nach `await ref.read(logbookProvider.future)` und den Dialogen laufen `ref.read(diveNumberingProvider)` und `ref.read(diverRepositoryProvider)` (Zeilen ~279 und ~282) noch über `ref`; ein totes `ref` wirft genau dort. Fix: beide Repositories vor dem ersten `await` lesen (wie `container`). Zeile 224 `delta == 0` kehrt zurück, ohne zu aktualisieren, ist aber korrekt.
3. `lib/data/local/drift_dive_repository.dart:316-324` — Die Obergrenze gilt nicht bei vielen Punkten in Maximaltiefe: `OR depth_m = deepest` nimmt jeden Sample auf exakt der größten Tiefe auf. Ein Tauchgang, der lange auf dem tiefsten Wert (z. B. 18,0 m bei 0,1-m-Auflösung) bleibt, liefert hunderte Punkte statt 121; im Extremfall ein flacher Tauchgang mit konstanter Tiefe alle n. Der Test (`list_profile_test.dart:27`) hat genau einen tiefsten Punkt und beweist das nicht. Fix: nur den ersten tiefsten Punkt behalten (`ROW_NUMBER() OVER (PARTITION BY dive_id ORDER BY depth_m DESC, time_s)` = 1 als Spalte `dr`, Bedingung `dr = 1`) und einen Test mit Plateau ergänzen.
4. `tool/workflow_policy.dart:41-43, 49-51` — Regeln sind groß-/kleinschreibungsabhängig, GitHub-Kontexte nicht: `${{ SECRETS.FOO }}`, `${{ GitHub.Event.pull_request.title }}` werden nicht gemeldet (probiert: `[]`). Fix: `caseSensitive: false` bei `_secret`, `_allSecrets`, `_injection`.
5. Weitere Lücken der Policy (probiert, alle `[]`): `secrets[matrix.key]` (dynamischer Schlüssel; `secrets\s*\[` ohne Anführungszeichen mit melden), `secrets [ 'X' ]` (Leerzeichen vor `[`), reines `${{ secrets }}`, `secrets: inherit` an einem Job, `contents: write` im Job-`permissions:` (W3 prüft nur oben; `id-token: write` wird per Quelltext-Regex überall erkannt, aber auch in Kommentaren: Fehlalarm möglich). Für ein öffentliches Repo mit Release-Secrets (G6) ist W4 die einzige Maschine; daher mindestens `secrets: inherit` und dynamischen Schlüssel ergänzen. W7 prüft nur `run:`, nicht `actions/github-script` und nicht die Klammer-Schreibweise `github['event']`.
6. `.github/workflows/ci.yml:74-77` — Kotlin-Tests liefen laut T50.1 nie. Der Test T50.1 prüft nur, dass der Text im YAML steht, nicht dass die Aufgabe läuft oder die Tests (T46.4, T48.1, T48.5) bestehen; Plugin nutzt Kotlin 1.8.22 und `testImplementation junit`, nur eine Testklasse im App-Modul sichtbar. Erster CI-Lauf ist der echte Nachweis; vor dem Release-Tag abwarten und einen roten Lauf nicht als „Flake“ abtun.
7. `.github/workflows/ios-release.yml:109-119` — Die Makro-Prüfung läuft erst nach `flutter build ipa`, also nach Signierung; bei Fehlschlag wird kein Upload gemacht (richtig), und „Remove signing material“ hat `if: always()` (Z. 136), das Schlüsselbund-Aufräumen ist also sicher. Unbewiesen: ob `ios/Flutter/ephemeral/Packages/.packages/permission_handler_apple-*` nach `flutter build ipa` existiert (lokal ist `.packages` leer, es gibt keine macOS-Probe); `ci.yml:163` nutzt denselben Pfad nach `flutter test`/`xcodebuild`, was für denselben Pfad spricht. Bei leerem `ls` bricht der Schritt mit „No such file“ ab: sicher fehlschlagend, nicht still durchgewunken. Ein Fehlschlag am Release-Abend wäre ärgerlich; besser die Prüfung vor das Signieren (nach `flutter pub get` genügt, wenn die Pakete dann schon verlinkt sind) oder einmal per `workflow_dispatch` probelaufen lassen.

### Nice-to-have
1. `lib/domain/diagnostics/diagnostic_log.dart:5-15` — Der Doc-Kommentar „One line of the diagnostic log.“ steht jetzt über dem neuen Kategorienblock und hängt an `appLogCategory`; `LogEntry` verliert seine Doku. Fix: Kategorien vor den Kommentar oder die Zeile zurück über `class LogEntry`.
2. `lib/features/logbook/share_card_painter.dart:33,36` und `test/features/logbook/share_image_test.dart:43` — hartkodiert noch `#0B7A80`/`#55727A`. Das ist gewollt hell und bleibt ≥ 4,5 : 1 auf Weiß (Karte ist ein Bild), weicht aber vom neuen `primary` ab. Entweder bewusst lassen und im Kommentar sagen oder angleichen. Icon (`assets/icon/*.svg`, `app_icon_test.dart`) bleibt laut T50 unverändert, `theme_test.dart:32` testet `depth` weiter mit `#0B7A80`: konsistent. Bereits erzeugte App-Store-Screenshots zeigen die alte Farbe (kaum sichtbar), vor der Einreichung neu erzeugen.
3. `lib/data/local/drift_dive_repository.dart:318-319` — Ausdünnung beginnt erst bei n = 120 (Schritt 2, dann ~60 statt 120 Punkte). Mit `(n + sparklinePoints - 2) / (sparklinePoints - 1)` ist das kein Fehler, nur gröber als nötig; Schritt `ceil(n/119)` wäre gleichmäßiger. Doppelte `time_s` je Tauchgang ordnen `ROW_NUMBER` nichtdeterministisch (praktisch irrelevant).
4. `listWithTanksForDiver`-Reihenfolge (`drift_dive_repository.dart:267-276`): Die Statistik (`statistics_screen.dart`) verwendet keine Reihenfolge-abhängigen `first`/`last`-Zugriffe in `lib/domain` (gesucht, nichts gefunden); keine Wirkung außer Konsistenz. Gut.
5. Test T50.8 (`test/tool/provenance_test.dart:55-65`): prüft nur Zeilen mit `import '` und `/data/`; ein `export`, `part` oder ein mehrzeiliger Import (`import\n'...'`, bei dart format möglich) rutscht durch; die Ausnahmen sind pro Datei auf genau eine Zeile festgeschrieben, das ist streng und gut. T50.6 prüft eine feste Dateiliste, keine neu hinzugekommenen FIT-Dateien. T50.7 sucht nur „update Submersion“ (andere Schreibweisen wie „Submersion.“ nicht).
6. Fehlende Beweise: Die Settings-Container-Änderung (W14) und der Lösch-Ablauf haben keinen Test (T50 sagt es offen); der Knopf „Logs an Entwickler senden“ wird nur auf Existenz geprüft, nicht auf Navigation zu `DiagnosticsScreen` (W20 offen). `showCheckmark: true` bei den Ebenen-Chips wird getestet (`profile_chart_test`), der Kontrasttest `theme_test.dart:127-153` ist echter Nachweis (Hell und Dunkel, 3 Hintergründe, 3 Textfarben), prüft aber nicht `error`, `temperature`, `pressure` als Text.
7. `ui-spec.md:260` nennt „Logs senden kommt mit T10“ beim Wiederherstellen-Fehler: prüfen, ob der Knopf inzwischen da ist (`backup_flows.dart` liegt außerhalb dieses Diffs).

### Zu den als offen gelisteten Punkten (Frage 8)
Zurückstellbar vor der Einreichung: Achsenbeschriftung Druck/Luftverbrauch, Warn-Ereignisse mit Text, Wiederherstellen-Fortschritt, Monatsüberschriften und Schnellscroll, kleine Displays (iPhone-only, ab 375 dp). Mit Vorbehalt: „Farbe als einziges Merkmal“ und 200-%-Schrift (W15.3-W15.5) sind App-Store-Accessibility-Themen, aber keine Ablehnungsgründe. Nicht warten sollten: (a) der erste grüne CI-Lauf mit den Kotlin-Tests und der iOS-Makro-Prüfung (Punkte 6 und 7), (b) Wichtig 1 und 2 (kleine, sichere Korrekturen), (c) Wichtig 4 und 5, bevor das Repo mit Release-Secrets öffentlich wird, (d) das Einschalten der Dependabot-Alerts durch den Inhaber (manuelle Einstellung, nicht im Repo prüfbar).

### Urteil
Der Umfang ist sauber, klein und durch 716 grüne Tests gedeckt; Flutter-Commit, Layer-Verschiebung (Re-Export in `log_sanitizer.dart` hält alle alten Importe lauffähig, Analyzer ohne Befund) und Theme sind korrekt. Keine kritischen Befunde. Vor dem Merge sollten Wichtig 1-3 behoben werden (Regression beim Löschen, halber W14-Fix, Plateau sprengt die Punktgrenze); Wichtig 4-5 sind Härtung der Policy, 6-7 verlangen den ersten CI-Lauf als Beweis.

## Review T51–T53 (Screenshots, Ereignisse, entfernte Messwerte), 2026-12-02

Frischer Agent (Sonnet) über `920639e..71b1681`. `flutter analyze` ohne Befund, `flutter test` 738/738, keine Stubs. „Nachgestellt“ heißt: mit einem Test gezeigt (T54).

### Kritisch
Keine.

### Wichtig
1. W1 `equipment_texts.dart` (`EquipmentName`): „(gelöscht)“ läuft bei 200 % Schrift und 320 dp um 63 px über, Detail und Formular. Neu durch T52.4. Nachgestellt (T54.1).
2. W2 `dive_detail_screen.dart`, Ereignis-Liste: feste Breite 48 für die Uhrzeit, bei 200 % 200 px hoch. Schon vor T52. Nachgestellt (T54.2).
3. W3 `profile_chart.dart`: Ereignis-Punkte in `primary` auf der Kurve in `depth`, dunkel gleiche Farbe, hell fast gleich. Vorschlag: Rand in `surface` (T54.3).
4. W4 `import_service.dart`: Wirft das Protokoll, steht ein gespeicherter Tauchgang als `Saved` und `Failed` im Ergebnis. Die Schnittstelle sagt „wirft nie“, also nur Robustheit. Nachgestellt (T54.4).
5. W5 `profile_chart.dart` (`_pick`): Von mehreren Ereignissen am selben Messpunkt ist nur eines lesbar. Nachgestellt (T54.5).

### Nice-to-have
- N1 Gezoomt wird ein Ereignis knapp außerhalb des Ausschnitts gewählt. Nachgestellt, wird mit behoben (T54.6).
- N2 Die Ereignis-Zeile bleibt beim Zoomen stehen, bis man neu tippt. Bleibt.
- N3 Liegt ein Ereignis zwischen zwei Messpunkten, zeigt das Werte-Feld die Zeit des nächsten Messpunkts. Bleibt.
- N4 T51.2 und T52.1 prüfen wenig genau. Lage und Anzahl der Dreiecke prüft jetzt T54.3.
- N6 FIT-Beispieldatei: nachgesehen, Seriennummer ersetzt, runde Position 35,0/18,0, keine Namen oder Mailadressen in den geprüften Feldern.

### Nicht geprüft
Echtes Gerät, VoiceOver/TalkBack, Vollbild in Bewegung.

## Review T54/T55 (Review-Befunde, Achsen, Minutentabelle), 2026-12-02

Frischer Agent (Sonnet) über `71b1681..0a3f972`. `flutter analyze` ohne Befund, `flutter test` 761/761, keine Stubs. W1–W5 und N1 aus dem Review T51–T53 sind behoben.

### Kritisch
Keine.

### Wichtig
1. Minutentabelle: Köpfe und Werte brechen bei 200 % Schrift um, „101 /min“ bei fünf Spalten schon bei 100 % (mit Manrope nachgestellt, T56.1).
2. Minutentabelle: Zellen werden einzeln und ohne Spaltennamen vorgelesen. Die losen Zellen gab es schon vor T55 (T56.2).
3. `AirProfile.at` sucht von vorn; T55 ruft es je Messpunkt zweimal auf. Gemessen vom Prüfer (Test-VM, 14.400 Messpunkte): 105 statt 55 ms je Bild (T56.3).
4. Die Druckachse bis zum größten Druck war ohne Test (T56.4).

### Nice-to-have
- Gezoomt werden Ereignisse außerhalb des Ausschnitts gezeichnet (T56.5). Luftverbrauch ab 100 l/min ohne Reserve neben dem Diagramm (T56.6). `EquipmentName` ohne „…“ (T56.7). Werden mit behoben.
- T55.3 zählt nur die Beschriftungen, nicht ihren Text. Bleibt.
- Beschriftungen bei sehr kleiner Höhe: mit den höchstens zwei Achsen ragen sie bei 40 dp um 2 dp hinaus (nachgerechnet); so klein wird das Diagramm nicht. Bleibt.
- Mehrere Flaschen: gezeichnet wird nur die erste, ui-spec §6 verlangt eine Linie je Flasche. Schon vorher so, eigene Aufgabe.

### Nicht geprüft
Echtes Gerät, VoiceOver/TalkBack, Zeiten im Release-Build.

## Review T56/T57 (Review-Befunde, Fortschritt beim Wiederherstellen), 2026-12-02

Frischer Agent (Sonnet) über `0a3f972..7f6634b`. `flutter analyze` ohne Befund, `flutter test` 777/777, keine Stubs.

### Kritisch
Keine.

### Wichtig
1. `backup_flows.dart`: Ein Fehler, **bevor** die Datenbank geschlossen ist (z. B. Ordner nicht lesbar), gilt seit T57 als `RestoreFailed` und startet die App neu, obwohl die alte Verbindung noch offen ist. Zwei Verbindungen auf dieselbe Datei sind möglich. Die Meldung stimmt, das Logbuch ist unverändert. Im Code nachgeprüft.

### Nice-to-have
- Suche per Halbierung: 200.000 Zufallsfälle, bei sortierten Zeiten kein Unterschied; die Datenbank liefert sie sortiert. T56.3 prüft nur den gemessenen Druck, nicht den geschätzten.
- Marker verschwinden am Rand des Zooms schlagartig. Die Minutentabelle zeigt nicht an, dass man sie schieben kann. Bei großen Sicherungen steht der Kreis kurz still.

### Nicht geprüft
Echtes Gerät, VoiceOver/TalkBack, App im Hintergrund, sehr große Sicherungen.

## Review T58–T60 (große Schrift, Abstände, Wiederherstellen), 2026-12-02

Frischer Agent (Sonnet) über `7f6634b..270dcd7`. `flutter analyze` ohne Befund, `flutter test` 788/788, keine Stubs.

### Kritisch
Keine.

### Wichtig
1. W1 Vollbild quer: Die Ebenen-Chips nehmen dem Diagramm die Höhe; 568 × 320 bei 200 % mit Druck und Puls bleiben 4 dp. Schon vorher knapp, durch T59 schlimmer. Nachgemessen (T64.1).
2. W2 Formular „Ausrüstung“: Auswahl der Art läuft bei 320 dp und 200 % um 12 px über. Schon vorher. Nachgemessen (T64.2).

### Nice-to-have
- „Als Tabelle anzeigen“ und „Vollbild“ ohne Abstand (T64.3); ✕ wird vor „Jetzt sichern“ vorgelesen (T64.4); Lücken in Tests (T64.5); Schließen der Datenbank wird nicht wiederholt (T64.6); Meldung „unverändert“ stimmt beim Doppelfehler nicht, seit T46 (T64.8). Werden behoben.
- Bleibt: Satz der Erinnerung bei 100–120 % auf 320 dp nur 59–75 dp breit; Icons in der AppBar ohne Abstand (Material-Standard); nichtlineare Schrift ab Android 14 nur gelesen; Abstand der oberen Teilen-Knöpfe ohne Test.

### Nicht geprüft
Echtes Gerät, TalkBack/VoiceOver, Android 14 mit nichtlinearer Schrift.

## Review T61, T63–T66 (Vorlesen, kleine Displays, Handytest, Wiederherstellen), 2026-12-02

Frischer Agent (Opus) über `270dcd7..8b839d2`; T62 ist zurückgestellt. Selbst ausgeführt: `flutter analyze` ohne Befund, `dart format` 220 Dateien ohne Änderung, `flutter test` 859/859, keine Stubs, UI-Texte deutsch, erzeugte l10n passt zur arb. Die Befunde W1, W2 und die zu behebenden nice-to-have aus T58–T60 sind behoben; offen ist nur der Rest in W2 unten und der zahnlose Test T64.7 (N8). „Nachgestellt“ heißt: mit einem Test in einer Kopie gezeigt.

### Kritisch
Keine. W1 ist der schwerste Befund: echter Datenverlust, aber nur bei beschädigtem Logbuch und schon vorhandener älterer Kopie.

### Wichtig
1. W1 `logbook_backup.dart:309` (T66): **Ein nur leicht beschädigtes Logbuch wird ohne Kopie ersetzt.** Ablauf: Es gibt eine alte Kopie von einem früheren Wiederherstellen. Das Logbuch hat einen kleinen Schaden, ist aber lesbar; `quick_check` meldet z. B. „Page 27: never used“. Die Nutzerin stellt eine Sicherung wieder her. `_sound` ist falsch, also wird nicht kopiert, und das Umbenennen löscht das Logbuch. Alles seit der letzten Sicherung ist weg. Vor T66 wurde immer kopiert. Widerspricht security.md (O1, „automatische Kopie der aktuellen Datenbank“), dem Text „Vorher wird automatisch eine Kopie angelegt“ und der Regel K4. Dasselbe, wenn die vorhandene Kopie selbst unlesbar ist. Beides nachgestellt. Auch ein vorübergehender Lesefehler in `_sound` führt dorthin (nur gelesen). Vorschlag: beschädigtes Logbuch unter eigenem Namen sichern (z. B. `before-restore-damaged.sqlite`), nie ganz ohne Kopie ersetzen.
2. W2 `logbook_backup.dart:309, 345` (T66.3, „Bekannt“ aus T64 nur zum Teil gelöst): **Ein leeres Logbuch verdrängt die gute Kopie, sobald die App dazwischen neu gestartet wurde.** Ablauf: `divedown.sqlite` ist 0 Byte groß oder fehlt, die Kopie ist gut, das Wiederherstellen scheitert. Die App startet neu, Drift legt alle Tabellen an, auch `divers`. Beim zweiten Versuch gilt das leere Logbuch als lesbar und überschreibt die Kopie. Nachgestellt für beide Fälle. T66.3 prüft „leer“ nur ohne Neustart. 0 Byte kann z. B. nach Stromausfall oder durch ein altes abgebrochenes Wiederherstellen vorkommen (bis T66 wurde direkt überschrieben). Vorschlag: Kopie nur ersetzen, wenn `divers` mindestens eine Zeile hat.
3. W3 `logbook_backup.dart:334`, `app_de.arb` `restoreFailedDamaged` (T64.8): **Die Meldung stimmt nicht immer.** (a) Beschädigtes Logbuch ohne vorherige Kopie: „Eine Kopie liegt noch auf diesem Gerät“, die Kopie ist aber die beschädigte Datei. Nachgestellt. (b) Logbuch heil, nur gerade gesperrt: `oldLogbookKept` ist falsch, gemeldet wird „konnte nicht zurückgeholt werden“. Nachgestellt unter Windows, in der App kaum zu erwarten. (c) Kein Code liest `before-restore.sqlite`; aus der installierten Play-/App-Store-Version kommt auch der Entwickler nicht ohne Weiteres heran. Das „melde dich beim Entwickler“ verspricht mehr, als heute geht (gelesen). Vorschlag: Kopie prüfen, bevor sie erwähnt wird; entscheiden, wie man an sie kommt (z. B. „Kopie teilen“).

### Nice-to-have
- N1 Wer zweimal nacheinander wiederherstellt (erst die falsche, dann die richtige Sicherung), verliert das ursprüngliche Logbuch: Die Kopie enthält danach das erste Ergebnis. Nachgestellt; so gewollt (T66.4), steht aber nirgends. Entscheidung des Menschen, z. B. die letzten zwei Kopien behalten.
- N2 `logbook_backup.dart:310`: Die Kopie wird direkt über die alte geschrieben und nicht auf die Platte durchgeschrieben. Bei Stromausfall kurz nach dem Umbenennen kann sie leer sein. `copyBeforeMigration` in `startup.dart` macht es schon mit Teil-Datei und Umbenennen. Nur gelesen. Beendet jemand die App mitten im Kopieren, bleibt das Logbuch heil.
- N3 `logbook_backup.dart:318`: `-journal` wird **vor** dem Umbenennen gelöscht; ohne vorhandene Kopie wird das Logbuch ohne sein Journal kopiert. Läge noch ein unfertiges Journal da, wäre die Kopie unlesbar. Nachgestellt, aber nur künstlich: Nach normalem Öffnen und Schließen gibt es keins. Vorschlag: immer erst mit SQLite öffnen, dann kopieren.
- N4 Wird die App beim Schreiben beendet, bleibt `divedown.sqlite.new` liegen, bis jemand wieder etwas wiederherstellt. Beim Start räumt nichts auf; die Datei enthält das Logbuch unverschlüsselt und belegt Platz. Ein neuer Versuch überschreibt sie richtig (nachgestellt).
- N5 `import_preview.dart`: Datum, Uhrzeit, Tiefe und Dauer werden zweimal vorgelesen, einmal am Kästchen, einmal an der Zeile. Nachgestellt.
- N6 `compare_sheet.dart`, `statistics_screen.dart`: Nur die erste Zelle spricht für die Zeile. Wer mit dem Finger über die Werte oder den Balken tastet, hört nichts. Bei „PRO JAHR“ neu durch T65.1 (vorher die ganze Zeile). Größe der Felder nachgemessen, nicht mit TalkBack geprüft.
- N7 Vollbild: Der Titel bekommt nur noch 2/5 der Breite, hochkant bei 320 dp 66 dp, also kaum mehr als die Nummer. Hochkant kommt vor, solange sich das Gerät nicht dreht. Nachgemessen.
- N8 Testlücken (Code kaputt gemacht, Tests blieben grün): `quick_check` in `_sound` entfernt; `-wal`/`-shm`/`-journal` nicht gelöscht; `!hadLive` entfernt; Datenbank auch nach `RestoreRejected` geschlossen (T64.7 merkt es nicht, weil die Speicher-Datenbank danach trotzdem antwortet); „ohne Angabe“ entfernt. T66.2 bis T66.5 schließen die Datenbank nicht selbst, sondern vorher von Hand.

### Geprüft und in Ordnung
- Umbenennen scheitert (Datei offen, Windows): altes Logbuch heil, kein Rest, Meldung richtig. Schreiben scheitert oder bricht ab: altes Logbuch heil (T66.1, T66.2). Die neue Datei wird mit `flush: true` geschrieben. Erfolg mit der Datenbank wie in der App (`createInBackground`): vor dem Umbenennen geschlossen, `journal_mode` ist `delete`.
- `quick_check` legt keine leere Datenbank an (`existsSync` davor); nur ein unfertiges Journal würde es zurückrollen. Vom Backup ausgenommen ist der Ordner, nicht die Datei; Umbenennen ändert daran nichts (gelesen).
- Kein Überlauf auf Logbuch, Detail, Vollbild, Ausrüstung, Statistik, Formular und Einstellungen bei 320, 359, 360 dp mit 100, 130, 150, 200 und 300 %; Vollbild quer behält 230 bis 300 dp Höhe. Der verkleinerte Titel ist auf 320 dp 29 statt 37 dp hoch (100 %: 28) und bleibt als Überschrift vorlesbar.
- Gegenproben, die anschlugen (20): `_sound` immer wahr, ohne `divers`, Kopie nie erneuern, direkt schreiben, `.new` liegen lassen, `oldLogbookKept` immer wahr, kein zweites Schließen, falsche Meldung, Kästchen ohne Text, ohne „abweichend“, Zellen sprechen einzeln, keine eine Spalte, Chips mehrzeilig, keine Lesereihenfolge, kein Abstand, feste Jahresspalte, Auswahl ohne volle Breite, Titel ohne Verkleinern, Kacheln ohne gleiche Höhe, falsche Einzahl.

### Gehört ins Repo
- Wann die Kopie ersetzt wird, wie lange sie bleibt und wie man an sie herankommt: gehört in security.md (O1) oder ein ADR; heute nur in Kommentaren und tasks.md.
- tasks.md T66 sollte sagen, dass das „Bekannt“ aus T64 noch nicht ganz erledigt ist (W2).

### Nicht geprüft
Echtes Gerät, Android und iOS (Umbenennen, Dateischutz, Stromausfall, volle Platte), TalkBack/VoiceOver, sehr große Sicherungen, nichtlineare Schrift nur über die Tests von T65.

## Review T67 (altes Logbuch beim Wiederherstellen, Vorlesen der Import-Vorschau), 2026-12-02

Frischer Agent (Opus) über `8b839d2..main`. Selbst ausgeführt: `flutter analyze` ohne Befund, `dart format` 220 Dateien ohne Änderung, `flutter test` 872/872. Keine Stubs, neue Texte deutsch, erzeugte l10n passt zur arb. Die Abläufe aus W1, W2, W3 (a) und N5 sind behoben. „Nachgestellt“ heißt: mit einem Test in einer Kopie gezeigt.

### Kritisch
Keine.

### Wichtig
1. W1 `logbook_backup.dart:322–326` (T67.1, K4): **Die zweite Kopie wird ohne Prüfung überschrieben. Dabei kann das letzte Exemplar eines Logbuchs verloren gehen.** Zwei Abläufe, beide nachgestellt:
   - (a) Alte gute Kopie da, Logbuch mit 5 Tauchgängen leicht beschädigt. Die Nutzerin stellt aus Versehen eine Sicherung ohne Tauchgänge wieder her: Das Logbuch liegt jetzt als zweite Kopie da. Sie stellt die richtige Sicherung wieder her: Das Logbuch ohne Tauchgänge überschreibt die zweite Kopie. Die 5 Tauchgänge sind nirgends mehr. (Dasselbe, wenn später ein anderes Logbuch beschädigt ist.)
   - (b) Erste Kopie unlesbar, in der zweiten ein leicht beschädigtes, lesbares Logbuch. Das neue Logbuch wird 0 Byte groß. Der nächste Versuch überschreibt die zweite Kopie mit 0 Byte, auch wenn das Wiederherstellen scheitert.
   - Vorschlag: nie ein Logbuch mit Tauchgängen überschreiben. Einfach: ein Logbuch ohne Tauchgänge, das lesbar ist, nur kopieren, wenn es noch keine zweite Kopie gibt; ein beschädigtes unter einem Namen mit Zeitpunkt ablegen. Dann festlegen, wie viele bleiben (auch N1 vom letzten Review).
2. W2 `logbook_backup.dart:346–350`, `backup_flows.dart:246` (T67.6, T67.7): **Bei einem leicht beschädigten, aber lesbaren Logbuch ist die Meldung falsch.** Ablauf: `quick_check` meldet einen kleinen Schaden, das Schreiben scheitert (z. B. Speicher voll). Das Logbuch ist unverändert, alle 5 Tauchgänge öffnen sich danach normal. Gemeldet wird ohne andere Kopie „Dein bisheriges Logbuch kann nicht gelesen werden“, mit alter Kopie „konnte nicht zurückgeholt werden. Eine Kopie liegt noch …“ (die ist ein anderes, älteres Logbuch). Beides nachgestellt. Es geht nichts verloren, die Meldung macht nur unnötig Angst. Vorschlag: für `oldLogbookKept` und `copyKept` prüfen, ob sich `divers` und `dives` lesen lassen; `quick_check` nur für die Frage, ob die Kopie ersetzt wird.

### Nice-to-have
- N1 `logbook_backup.dart:328–330`: Scheitert schon das Kopieren, heißt es immer „Dein bisheriges Logbuch ist unverändert“, ohne Prüfung. Bei unlesbarem Logbuch fehlt so „Lösche die App nicht“. Nachgestellt. Passt auch nicht zum Kommentar an `oldLogbookKept`. Vorschlag: dort ebenso prüfen.
- N2 `logbook_backup.dart:346`: Logbuch fehlt, gute Kopie liegt da, Schreiben scheitert: gemeldet wird „unverändert“, kein Hinweis auf die Kopie. Nachgestellt, durch T67.4 ohne Kopie so festgelegt.
- N3 Ein beschädigtes Logbuch **ohne** vorherige Kopie landet in `before-restore.sqlite` und wird beim nächsten Wiederherstellen durch das neue, heile Logbuch ersetzt. Nachgestellt. Das ist das bekannte N1 (zwei Wiederherstellungen), trifft hier aber ein Logbuch, für das T67 eigens eine zweite Kopie anlegt.
- N4 `import_preview.dart:366–379`: „Vergleichen“ sitzt 12 dp tiefer als vorher, der Abstand zur eigenen Zeile ist 0 dp, zur nächsten 4 dp; ui-spec §7 verlangt ≥ 8 dp zwischen Zielen. Vorher saß der Knopf in der Zeile, zur nächsten waren es 12 dp. Nachgemessen. Vorschlag: oben 0 und unten 8 dp, dafür unter dem Text weniger; oder die Regel für Listenzeilen ausdrücklich ausnehmen.
- N5 Wer links oder rechts neben „Vergleichen“ tippt, wählt den Tauchgang nicht mehr aus; vorher ging das. Nachgestellt (Alt-Verhalten gelesen). Folge der Trennung, vertretbar; steht aber nirgends.
- N6 Testlücken (Code kaputt gemacht, Tests blieben grün): (a) „Vergleichen“ mit in die zusammengefasste Zeile gezogen, obwohl das der Sinn der Trennung ist; (b) Tippen auf die Zeile abgeschaltet; (c) Tippen auf gesperrte Zeilen („Bereits im Logbuch“) erlaubt; (d) „Vergleichen“ beim Speichern nicht gesperrt; (e) gelöschte Tauchgänge zählen nicht mehr in `_hasDives`. T67.8 zählt Beschriftungen, prüft aber weder Knopf noch Antippen per Vorlesefunktion.

### Geprüft und in Ordnung
- Kopieren scheitert: nichts wird ersetzt. Die Datei, die gerade überschrieben wird, kann dabei kaputtgehen, das Logbuch selbst bleibt; für `before-restore.sqlite` ist das Logbuch dann heil. Für die zweite Kopie gilt W1 (nur gelesen; Durchschreiben auf die Platte: alter Befund N2).
- Unlesbare erste Kopie und lesbares Logbuch ohne Tauchgänge: landet in der zweiten Kopie. Zweimal mit demselben beschädigten Logbuch, der erste Versuch scheitert: zweite Kopie bleibt richtig, auch nach einer dritten Wiederherstellung mit Tauchgängen.
- Die zweite Kopie ist nach einem Fehlschlag nie allein lesbar: Sie ist dann gerade mit dem Logbuch überschrieben worden. `copyKept` nur auf die erste zu prüfen, stimmt deshalb außer in W2; schuld ist W1 (b).
- Vorschau: eine Zeile mit an/aus, Antippen per Vorlesefunktion schaltet genau einmal um, gesperrte Zeile ohne Aktion und als gesperrt gemeldet, „Vergleichen“ als eigener Knopf direkt danach. Hinweis „Ähnlicher Tauchgang …“ wird jetzt mitgelesen.
- Kein Überlauf bei 320 und 400 dp mit 100, 130, 200 %; Tippziele ≥ 48 dp (`androidTapTargetGuideline`); „Vergleichen“ links bündig mit dem Text (60 dp), in der Breite wie vorher. Kästchen, Text und Höhe der Zeile unverändert; nur Zeilen mit „Vergleichen“ sind 4 dp höher.
- Gegenproben, die anschlugen (8): ohne `_hasDives`, ohne `_sound`, `copyKept` immer wahr bzw. nie, ohne „es gibt noch keine Kopie“, ohne Zusammenfassen, Kästchen bei Duplikat frei, ohne „Vergleichen“.

### Gehört ins Repo
- security.md O1 kennt nur „automatische Kopie“. Dass es jetzt bis zu zwei unverschlüsselte Kopien gibt, wann sie ersetzt werden und wann sie verschwinden (heute nie), steht nur in Kommentaren und tasks.md. Der Punkt stand schon im letzten Review.

### Nicht geprüft
Echtes Gerät (Android, iOS), Stromausfall, volle Platte, TalkBack/VoiceOver, Helligkeit und Farben, Bedienung mit Tastatur, Schriftgrößen über 200 %.

## Review T68 (Kopien beim Wiederherstellen, Abstand „Vergleichen“), 2026-12-02

Frischer Agent (Opus) über `d569b93..main` und den Gesamtzustand von `restore()`. Selbst ausgeführt: `flutter analyze` ohne Befund, `dart format` 220 Dateien ohne Änderung, `flutter test` 885/885. Keine Stubs, offline und Deutsch unverändert. W1, W2, N1 und N4 aus dem Review T67 sind behoben. „Nachgestellt“ heißt: mit einem Test in einer Kopie gezeigt.

### Kritisch
Keine.

### Wichtig
Keine. Außer den bekannten Fällen (heiles Logbuch ersetzt `before-restore.sqlite`; N3 aus dem Review T67) wurde kein Ablauf gefunden, der ein Logbuch oder eine Kopie mit Tauchgängen verliert.

### Nice-to-have
- N1 `logbook_backup.dart` `_freeCopyFor` (T68.1): **Testlücke an der wichtigsten Stelle.** Wird die dritte Kopie immer überschrieben (`n > 2 || …`), bleiben alle Tests grün. Nachgestellt. Der Code ist richtig; ein späterer Fehler dort würde aber Tauchgänge kosten, ohne dass es auffällt. Vorschlag: Test mit drei verschiedenen beschädigten Logbüchern, alle drei müssen bleiben.
- N2 `_readable` (T68.4): **Der Suchindex wird nicht geprüft.** Ist nur der Index `dives_by_diver` kaputt, lassen sich alle Tauchgänge lesen, aber die Abfrage der Logbuch-Liste bricht mit einem Fehler ab. Scheitert dann das Wiederherstellen, heißt es „unverändert“, ohne „Lösche die App nicht“; vor T68 kam die Warnung (Alt-Verhalten gelesen). Nachgestellt; ebenso bei den automatischen Indizes von `divers` und `dive_samples`. Der Satz stimmt, und es geht nichts verloren, aber wer die App jetzt löscht, verliert alles. Sehr selten. Vorschlag: bei lesbar, aber nicht heil eine eigene Meldung mit „Lösche die App nicht“.
- N3 `_same`/`_freeCopyFor` (T68.3): **Die Zahl der Kopien ist nach oben offen.** Ablauf: beschädigtes Logbuch, Wiederherstellen scheitert, in der App wird etwas geändert, neuer Versuch, und so weiter. Nach sechs Runden lagen sechs Kopien da. Nachgestellt. Bloßes Öffnen in der App ändert die Datei nicht (nachgemessen), dann greift T68.3. Nichts räumt auf. Bei vollem Speicher macht jeder Versuch es schlimmer. Vorschlag: mit der Beschreibung in security.md O1 festlegen, wann Kopien verschwinden.
- N4 `_copy`: Auch wenn genau diese Kopie schon da liegt, wird noch einmal kopiert, und zwar neben die alte. Das braucht kurz doppelten Platz. Bei fast vollem Speicher scheitert das Wiederherstellen, obwohl nichts zu sichern wäre; es geht nichts verloren. Nur gelesen. Vorschlag: bei gleichem Inhalt das Kopieren überspringen.
- N5 `_copy`: Wird die App beim Kopieren beendet, bleibt eine `.part`-Datei mit dem Logbuch liegen, bis wieder auf denselben Namen kopiert wird. Nur gelesen. Gleiches Thema wie `.new` (N4 im Review T61, T63–T66). Vorschlag: beim Start beide löschen.
- N6 `_sound`, `_same`, `_readable` laufen auf dem UI-Isolate. Ein beschädigtes Logbuch mit 92 MB: erster Versuch 0,2 s, jeder weitere 2,1 s auf dem PC, weil Logbuch und Kopie ganz eingelesen werden (beide zugleich im Speicher). Nachgemessen, Tauchprofile liegen in einer anderen Tabelle und werden von `SELECT *` nicht gelesen. So lange steht die Anzeige; am Handy vermutlich länger. Nur bei beschädigtem Logbuch, der Regelfall vergleicht nichts. Vorschlag: höchstens in Blöcken vergleichen oder in `Isolate.run`; kein Muss.
- N7 Weitere Testlücken (Code kaputt gemacht, `logbook_backup_test.dart` blieb grün): ohne Teil-Datei direkt kopieren; `_copies` zählt nur zwei; 0-Byte-Logbuch wird kopiert; leere Kopie (0 Byte bzw. ohne Tauchgänge) wird nie wiederverwendet; `_readable` ohne `divers`, ohne `dives` oder mit nur einem Tauchgang; `copyKept` ohne `_hasDives` bzw. ohne `_readable`. In den Tests ist ein unlesbares Logbuch immer ganz kaputt, nie teilweise.

### Geprüft und in Ordnung
- Endlosschleife: nein, die Suche endet beim ersten freien Namen. Lücken ab Nummer 3 entstehen nicht, weil nichts Kopien löscht.
- Unfertiges Journal: wird vor dem Kopieren zurückgerollt, die Kopie hat alle 5 Tauchgänge (nachgestellt). Die App nutzt kein WAL, das Löschen von `-wal` und `-shm` kostet also nichts.
- Datenbank noch offen (Windows): Schreibvorgang bzw. volle Sperre, beide Male scheitert das Wiederherstellen sauber, das Logbuch bleibt (nachgestellt). Bei voller Sperre heißt es vorsichtig „konnte nicht zurückgeholt werden“. Auf Android und iOS würde das Umbenennen gelingen; die App schließt aber vorher.
- Meldungen bei teilweise kaputten Tauchgängen: ehrlich, „kann nicht gelesen werden“ samt „Lösche die App nicht“. Die Kopie davon zählt nicht als Kopie; das ist vorsichtig und richtig (nachgestellt).
- Je eine Tabelle oder ein Index kaputt gemacht (23 Fälle): Meldung passt überall außer N2.
- „Vergleichen“: 8 dp zu beiden Zeilen, ui-spec §7 erfüllt. Test schlägt oben wie unten an.
- Gegenproben, die anschlugen (8): nur Länge verglichen, Teil-Datei bleibt liegen, unlesbare Kopie überschrieben, zweite Kopie überschrieben, ohne Inhaltsvergleich, `renews` ohne `_sound`, dazu „Vergleichen“ oben 0 und unten 0.

### Gehört ins Repo
- Weiter offen: security.md O1 nennt nur „automatische Kopie“. Jetzt können es beliebig viele unverschlüsselte sein, siehe N3.

### Nicht geprüft
Echtes Gerät (Android, iOS), Umbenennen dort, Stromausfall, volle Platte, TalkBack/VoiceOver, echte Dauer am Handy.

## Review T69 „Rundgang“ (2026-12-03, frischer Agent)

Nichts Kritisches. Selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 924/924, Format sauber, gut 50 eigene Testfälle, 7 Gegenproben (2 gefunden, 5 nicht).

**Wichtig**
- **W1:** Doppeltippen auf „Weiter“ (Abstand 120 bis 300 ms) überspringt eine Seite. Von Seite 5 beendet es den Rundgang, ohne dass man Seite 6 liest, weil „Weiter“ mitten in der Animation zu „Fertig“ wird. Ebenso die Zurück-Taste zweimal auf Seite 2. Durch Ausführen bestätigt (`tour_screen.dart`). → T70.1, T70.2
- **W2:** Zurück-Taste und iOS-Wischgeste aus den Einstellungen arbeiten richtig, sind aber kaum getestet. `canPop: false` und `canPop: fromSettings` blieben unentdeckt. → T70.3, T70.4

**Nice-to-have**
- N1: ungetestet: Höchstbreite 560 dp, Abstand zur Notch, „Schließen“ auf den Seiten 2 bis 5. → T70.5, T70.6
- N2: Dreht man das Gerät 60 ms nach „Weiter“, bleibt die alte Seite stehen; danach geht alles normal.
- N3: Eine Datei, die geteilt wird, während „Los geht’s“ noch speichert, zeigt keine Vorschau. Schon vorher so (`router.dart`), sehr selten. FIT aus den Einstellungen heraus ist richtig, aber ungetestet.
- N4: Nach einem abgebrochenen Wischen bleibt eine Seite gescrollt. Vertretbar.
- N5: Beim Seitenwechsel bleibt der Fokus von TalkBack/VoiceOver auf „Weiter“. Entspricht der Spec, am Gerät prüfen.
- N6: §9 verlangt „Luftverbrauch (SAC)“, Rundgang und Chip schreiben „Luftverbrauch“. Nur zur Kenntnis.

Texte gegen den Code geprüft, stimmen. Ein echtes Wiederherstellen auf einem neuen Handy wurde nicht durchgespielt.

## Review T70 und T71 (2026-12-03, frischer Agent)

Nichts Kritisches, nichts Wichtiges. Selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 948/948, Format sauber. Nice-to-have, zurückgestellt:
- N1: „Schließen“ kurz nach „Weiter“ wird beim Ausblenden kurz zu „Überspringen“ (rein optisch).
- N2: Nach dem Wischen gilt keine Sperre: Wischt man auf Seite 6 und tippt sofort unten, endet der Rundgang. Die Sperre ist nur für Knöpfe und Zurück-Taste geplant.
- N3: Am iPhone schließt das Wischen vom Rand den Rundgang nicht, solange die Sperre nach „Zurück“ läuft; ein zweites Wischen schließt ihn.
- N4: nicht getestet: geteilte Datei während der Sperre, Pfeil und Zurück-Taste gemischt (beides lief richtig).
- N5: Ein Kontrasttest meldete hell 2,06 : 1 an einem Segment von „Darstellung“. Nicht von T71, nicht geklärt.

## Review T72 (2026-12-03, frischer Agent)
Nichts Kritisches. Behoben: K2 (Vorschau lädt keine Tiefenprofile mehr), K3 (Kommentare), K4 (ADR 0004).
- **W1 (behoben mit T73):** Keine Fehlermeldung, wenn „Rückgängig“ oder das Ändern der Startnummer scheitert. Die Daten bleiben dabei unverändert.
- **W2 (behoben mit T73, schon vor T72 so):** Zwei neue, fast gleiche Tauchgänge im selben Import (höchstens wenige Minuten und fast gleiche Tiefe): Die Vorschau bietet beide an, gespeichert wird nur der erste, ohne Hinweis. Die Nummern der Vorschau stimmen dann nicht.
- **K1 (zurückgestellt, sehr selten):** „Ersetzen“ mit gleicher Startzeit wie ein neuer Tauchgang im selben Import: Vorschau zeigt die zwei Nummern vertauscht.

## Review T73 (2026-12-03, frischer Agent)
- **K1 (behoben):** Stand der spätere von zwei ähnlichen Tauchgängen zuerst in der Liste, ging er trotz Häkchen verloren, weil ältere zuerst gespeichert werden. Jetzt zählen Tauchgänge desselben Imports beim Speichern nicht mehr als Grund zu fragen.
- **W1 (behoben):** Tests auch in umgekehrter Reihenfolge, dazu zwei Tests direkt am `ImportService`, den alle drei Importwege nutzen. Rot gesehen. Eigene Oberflächen-Tests für Tauchcomputer und Health gibt es dafür nicht.
- **S1, S2 (zurückgestellt):** Kein Log-Eintrag, wenn die Seite beim Fehler schon weg ist; Lesefehler des Logbuchs beim Ändern der Startnummer ohne Meldung (schon vorher so).
- Die Behebung von K1 hat kein zweiter Agent geprüft.

## Review T74 (2026-12-04, frischer Agent, anderes Modell)
Nichts Kritisches. Der Agent hat selbst ausgeführt: `flutter analyze` ohne Befund, Format ohne Änderung, `flutter test` 1046/1046. Die Hand-Änderung an `project.pbxproj` ist strukturell gültig; ob Xcode sie öffnet, zeigt erst der CI-Build.
- **W1 (behoben):** Beim Start war die gemerkte Sprache kurz noch nicht geladen, eine gewählte Sprache konnte für einen Moment in der Gerätesprache erscheinen. `DiveDownApp` wartet jetzt auf die Einstellung. Zwei Tests ergänzt: gemerkte Sprache gilt ab Start; „Wie Gerät“ folgt einem Wechsel der Gerätesprache im laufenden Betrieb. Zurück auf „Wie Gerät“ prüfte T74.3 schon.
- **N1 (bleibt):** `CatalogueSiteSuggestion.place` ist fest Deutsch; die App nutzt `placeIn(Sprache)`, `place` bleibt für die bestehenden Tests.
- **N2 (bleibt, gewollt):** Eingaben nehmen Komma und Punkt als Dezimalzeichen an, Tausendertrenner nicht.
- Die englischen und spanischen Texte hat der Agent nicht inhaltlich gegengelesen. Spanisch sollte eine Person mit Spanisch als Muttersprache prüfen (ADR 0009).

## Review T75 (2026-12-04, frischer Agent, anderes Modell)
Kein kritischer Befund. `flutter analyze` ohne Befund, `dart format` ohne Änderung; `flutter test test/tool` lief beim Reviewer nicht (gesperrte `sqlite3.dll`), in der Implementierungs-Session: 1053 grün.
- **W1 (behoben):** Spanisch sagte „punto de buceo“, die App „punto de inmersión“. Beschreibung und Stichwörter angeglichen; „scuba“ aus den spanischen Stichwörtern gestrichen (97 Bytes).
- **W2 (behoben):** Notizen für Apples Prüfung nennen jetzt, dass die Beschriftungen der Gerätesprache folgen und „Language“ in den Einstellungen auf Englisch umstellt. Weg und „Skip oben rechts“ vor dem Einreichen gegen den Build prüfen (stand schon im Dokument).
- **N1 (behoben):** Demo-Lampe „Light 1000 lm“ statt britisch „Torch“.
- **N2 (bewusst so):** T75.2/T75.3 prüfen Text im Code, nicht den Lauf; der Lauf selbst geht nur auf dem Mac-Simulator im CI.
- Geprüft und in Ordnung: neue App je Sprache (Router, Sprache ab Start, kein Willkommensbildschirm), Bildname mit Schrägstrich, Workflow-Regeln W1–W9, Apples Längengrenzen, keine Marken in Stichwörtern.

## Review T76 (2026-12-17, frischer Agent)
Nichts Kritisches. Der Agent hat selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 1134/1134. Nach der Behebung: 1140 grün. Tests zu den behobenen Befunden vorher rot gesehen.
- **W1 (behoben):** „3,000“ bzw. „3.000“ psi wurde ohne Meldung als 3 psi gespeichert. Bei Imperial gilt ein Trennzeichen mit genau drei Ziffern dahinter bei Druck und Tiefe jetzt als Tausendertrennung. Metrisch bleibt es wie in T74 N2.
- **N1 (behoben, auch für „Sprache“):** Ließ sich die Einstellung nicht lesen, blieb die App rund 38 s leer, weil Riverpod es immer wieder versucht.
- **N2 (behoben):** Importierte Tauchgänge mit Ø-Tiefe minimal über der max. Tiefe ließen sich durch die neue Prüfung nicht mehr bearbeiten. Zwei unveränderte Felder werden nicht mehr verglichen.
- **N3 (bleibt):** „Übernehmen“ bei genau 40 kg Blei trägt 88,2 lb ein, das liegt knapp über der Grenze. Es kommt eine Meldung, gespeichert wird nichts Falsches.
- **N4 (behoben):** „200 ft“ ragte links 1,3 dp über das Diagramm; linke Achse jetzt 36 statt 34 dp, auch metrisch.
- **N5 (behoben):** Ließ sich die Einheit nicht speichern, kam keine Meldung. „Sprache“ verhält sich weiter so.
- **N6 (bleibt):** Spanisch schreibt „1.148 ft“, an anderer Stelle „1440 min“.
- **N7 (teilweise):** Tests für „200 ft“ und für die Einheiten im Teilen-Bildschirm ergänzt. Ohne eigenen Test: „130 ft“ bei Apple Health, Vollbild-Profil, „1 Fuß“, abgeschnittener Text bei 200 % (der Agent hat dazu Bilder angesehen).
- Die Behebungen hat kein zweiter Agent geprüft.

## Review T78 (2026-12-17, frischer Agent)
Nichts Kritisches. Der Agent hat selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 1189/1189, dazu Migration v1 → v4 und v2 → v4. Tests zu W1, W2, N1 und N2 vor der Behebung rot gesehen.
- **W1 (behoben):** Bei leerem Feld verschwanden die Vorschläge, sobald man die Seite zog; auf kleinen Handys waren so nicht alle fünf erreichbar. Sie bleiben jetzt, bis jemand gewählt oder ein anderes Feld benutzt wird.
- **W2 (behoben):** Das „✕“ am Chip war nur auf 34 dp Breite antippbar, jetzt auf 48 dp.
- **N1 (behoben):** Umbenennen auf den Namen einer gelöschten Person ergab zwei Einträge mit gleichem Namen. Beide werden jetzt zusammengeführt (ADR 0011).
- **N2 (behoben):** Gelöschte stehen in der Statistik jetzt mit „(gelöscht)“.
- **N3 (behoben):** Der Test zum Diagnose-Protokoll konnte ein Namensleck nicht erkennen; der erzwungene Fehler trifft jetzt die Tabelle mit den Namen. Der Code war in Ordnung.
- **N4 (offen, gewollt):** Datenschutzerklärung erst mit Version 1.2 und nach Abnahme.
- Nicht geprüft: echtes Gerät, Querformat, Tablet, sehr viele Partner, v4-Sicherung in der echten App 1.1. Die Behebungen hat kein zweiter Agent geprüft.

## Review T77 (2026-12-17, frischer Agent)
Der Agent hat selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 1224/1224, Migration v1 bis v4 nach v5. Tests zu allen behobenen Befunden vorher rot gesehen.
- **K1 (behoben):** Bei einem vorhandenen Tauchgang ohne Flaschengröße ließ sich mit dem stehen gelassenen Vorschlag 3000 psi nicht speichern; der Vorschlag galt als „unverändert“ und damit als leer.
- **W1 (behoben):** Eine Flasche nahe 30 l ließ sich speichern, danach aber nicht mehr bearbeiten, weil die gerundeten cuft geprüft wurden.
- **W2 (behoben, bestand schon vor T77):** Importierte Flaschen über 30 l sperrten das Formular, auch metrisch. Eine unveränderte Flasche wird jetzt nicht mehr geprüft.
- **N1 (behoben):** „0 cuft“ hat eine eigene Meldung.
- **N2 (behoben):** Ein geänderter Arbeitsdruck ohne Größe löst kein „Verwerfen?“ mehr aus.
- **N3 (behoben):** Schema v4 und v5 in ADR 0004 nachgetragen.
- Nicht geprüft: echtes Gerät, Sicherungen aus v1 bis v3 über den ganzen Wiederherstellungsweg. Die Behebungen hat kein zweiter Agent geprüft.

## Review T79 (2026-12-17, frischer Agent)
Nichts Kritisches, nichts Wichtiges. Der Agent hat selbst ausgeführt: `flutter analyze` ohne Befund, `flutter test` 1241/1241, 400 zufällige Flaschen-Kombinationen über die Datenbank, 7 Mutationen.
- **N1 (behoben):** Tests ergänzt für „noch keine Flasche gespeichert“ und „Import nur mit weiterer Flasche“; T79.9 prüft auch die Bewertung. Der Code war richtig.
- **N2 (behoben, Test vorher rot):** Ein behaltener Enddruck gleich dem neuen Startdruck entfällt jetzt; das Formular lehnt gleiche Drücke auch ab.
- **N3 (so belassen):** Behaltene Drücke können von der Messkurve abweichen; in tasks.md als Folge von E2 festgehalten.
- **N4 (so belassen, E4):** Der Vergleich zeigt bei fehlender Temperatur oder Ø-Tiefe im Import nichts an, gespeichert bleibt der alte Wert.
- Nicht geprüft: echtes Gerät, iOS-Build, FIT und Apple Health mit echten Dateien durch das Ersetzen.

## Prüfung T80 (2026-12-23, nur Selbstprüfung)
**Kein Review durch einen frischen Agenten.** Geprüft hat dieselbe Session, die auch umgesetzt hat: `flutter analyze` ohne Befund, `flutter test` 1318/1318, Bilder der fünf geänderten Bildschirme in hell, dunkel und auf 320 × 568 dp mit 130 % Schrift angesehen.
- **W1 (behoben, Test vorher rot):** In der Statistik wurden „Tauchgänge“ und „Tiefster Tauchgang“ auf schmalen Displays mitten im Wort umgebrochen (T80.10).
- Nicht geprüft: echtes Gerät, VoiceOver und TalkBack am Gerät, Tablet, Querformat. Den spanischen Text hat niemand mit Spanisch als Muttersprache gelesen.

## Prüfung T81 (2026-12-23, nur Selbstprüfung)
**Kein Review durch einen frischen Agenten, keine echte Uhr.** Geprüft hat dieselbe Session, die auch umgesetzt hat: `flutter analyze` ohne Befund, `flutter test` und die 25 nativen C-Testprogramme grün (lokal unter Windows gebaut). Ein veröffentlichter echter Nautic-Tauchgang wurde richtig gelesen (Dauer, Tiefe, Temperatur, Flaschendruck); er liegt nicht im Repo, weil er einer fremden Person gehört.
- **K1 (behoben, Test vorher rot):** Die Ocean wurde als „Nautic“ erkannt (T81.8).
- **W1 (behoben):** Eine Uhr, die mit demselben iPhone verbunden ist, wäre nie gefunden worden (T81.10).
- **W2 (behoben, Test vorher rot):** Die volle Seriennummer der Uhr wäre im Diagnose-Protokoll gelandet (T81.17).
- **W3 (behoben, Test vorher rot):** Ein nicht lesbarer Tauchgang wäre mit unsinnigem Datum in der Vorschau erschienen (T81.11).
- Nicht geprüft: iOS- und Android-Build, Swift- und Kotlin-Tests (nur in der CI), Kopplung, Dauer und Verhalten neben der Suunto-App am echten Gerät. Den spanischen Text hat niemand mit Spanisch als Muttersprache gelesen.
