# Tasks und Testszenarien: DiveDown 1.0

> Phase 40, Schritt 1 · Stand: 2026-11-18
> Quellen: `design.md`, `security.md` (§9, §10), `ui-spec.md`, ADR 0003, 0004, 0006
> Jede Zeile wird zu mindestens einem Test. Die Spalte **Rot gesehen** wird ausgefüllt, sobald der Test geschrieben wurde und **aus dem richtigen Grund** fehlschlägt (Phase-40-Gate). Erst dann wird implementiert.
> Notation: **A** = Angenommen (Given), **W** = Wenn (When), **D** = Dann (Then). Werte in SI-Einheiten.

## Testebenen und Orte
| Ebene | Ort | Werkzeug |
|---|---|---|
| Domäne (reines Dart) | `test/domain/…` | `package:test` |
| Datenbank | `test/data/local/…` | Drift mit In-Memory-SQLite |
| Import-Adapter | `test/data/import/…` | Fixtures unter `test/fixtures/` |
| UI | `test/features/…` | `flutter_test` (Widget-Tests) |
| Plugin (nativ) | `packages/libdivecomputer_plugin/android/src/test` | JUnit (übernommen) |
| Katalog-Skript | `tool/test_build_site_catalogue.py` | Python `unittest` |

---

## T0: App-Gerüst (`lib/app/`, ADR 0005, ui-spec §1, §2, §7, §8)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T0.1 | Theme hell und dunkel | gebaut | Farb-Tokens aus ui-spec §1 in `ColorScheme` bzw. `DiveColors`, Material 3 | ✅ 2026-11-20: rot, Tokens fehlten (Standardfarben, `DiveColors` null) |
| T0.2 | Theme | gebaut | alle Textstile mit `FontFeature.tabularFigures()` | ✅ 2026-11-20: rot, `fontFeatures` war null |
| T0.3 | App-Start, Handy-Breite | angezeigt | untere Leiste „Logbuch · Importieren · Einstellungen“, Logbuch aktiv | ✅ 2026-11-20: rot, keine `NavigationBar` |
| T0.4 | App-Start | auf „Einstellungen“ getippt | Tab 3 aktiv, Titel „Einstellungen“ | ✅ 2026-11-20: rot, Text nicht gefunden |
| T0.5 | Breite ≥ 840 dp | angezeigt | seitliche `NavigationRail` statt unterer Leiste | ✅ 2026-11-20: rot, keine `NavigationRail` |
| T0.6 | App-Start | Locale geprüft | `de` | ✅ 2026-11-20: rot, kein `Scaffold` (App leer) |
| T0.7 | App-Start | Semantics-Prüfung | Touch-Ziele und Textkontrast erfüllt | ⚠️ 2026-11-20: sofort grün, weil die leere App nichts zu prüfen hatte. Mit der Navigation aussagekräftig. |

Nachweis: `flutter test test/app`, `flutter analyze`, `flutter build apk --debug`

## T1: Plausibilitätsprüfung (`domain/import/plausibility.dart`, security G1/A1)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T1.1 | ein `ImportedDive` mit max. Tiefe 18,4 m, Dauer 47 min, Temp. 21 °C | geprüft | gültig, keine Warnungen | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.2 | max. Tiefe 351 m | geprüft | **abgelehnt** mit Grund `depthOutOfRange` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.3 | max. Tiefe −1 m | geprüft | abgelehnt `depthOutOfRange` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.4 | Dauer 24 h + 1 s | geprüft | abgelehnt `durationOutOfRange` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.5 | Startzeit 10 min in der Zukunft (laut `clock`) | geprüft | abgelehnt `startInFuture` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.6 | 3 Samples mit Temperatur 80 °C zwischen gültigen | geprüft | Tauchgang gültig, **diese 3 Samples verworfen**, Warnung `samplesDropped(3)` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.7 | Sample mit Druck 450 bar | geprüft | Druckwert verworfen (Sample bleibt), Warnung | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.8 | 100.001 Samples | geprüft | abgelehnt `tooManySamples` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.9 | Samples mit nicht steigender Zeit (t = 10, 10, 5) | geprüft | Samples nach Zeit sortiert, Duplikate entfernt, Warnung | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |
| T1.10 | genau an den Grenzen (0 m, 350 m, 24 h, −5 °C, 45 °C, 0 bar, 400 bar) | geprüft | gültig (Grenzen sind inklusiv) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkPlausibility`), Testaufbau ok |

Tests: `test/domain/import/plausibility_test.dart`. Ergänzt: negative Dauer (T1.4), Tiefe außerhalb der Grenzen verwirft das Sample (T1.6), Duplikate zählen als verworfene Samples (T1.9).
Festlegung T1.5: Mit UTC-Zeitpunkt wird genau verglichen. Ohne (Gerät kennt seine Zeitzone nicht, T4.2) wird die Wandzeit gegen „jetzt“ in UTC geprüft, mit **14 h Spielraum** für die größte Zeitzone. 10 h voraus geht, 15 h voraus nicht.

## T2: Duplikaterkennung (`domain/import/import_service.dart`, ADR 0003, security A2)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T2.1 | DB leer | 1 Tauchgang importiert | `Saved` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.2 | Tauchgang mit `source=diveComputer`, `sourceId=X`, gleiche Daten existiert | gleicher erneut importiert | `SkippedDuplicate`, nicht in Vorschau auswählbar | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.3 | gleiche `source` + `sourceId`, aber **andere max. Tiefe** | importiert | `NeedsConfirmation(reason: sameIdDifferentContent)`, **kein** stilles Überspringen | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.4 | anderer `sourceId`, Start ±90 s und max. Tiefe ±0,3 m zu bestehendem | importiert | `NeedsConfirmation(reason: similar)` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.5 | Start +3 min Abstand | importiert | `Saved` (außerhalb ±2 min) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.6 | ähnlicher Tauchgang existiert, aber bei **anderem Taucher** | importiert | `Saved` (Duplikate nur pro Taucher) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.7 | ähnlicher Tauchgang ist soft-gelöscht | importiert | `Saved` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.8 | 5 Tauchgänge, Speichern von Nr. 3 schlägt fehl (DB-Fehler simuliert) | importiert | 1, 2, 4, 5 gespeichert; 3 `Failed`; jeder Tauchgang in **eigener Transaktion** | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ImportService.importDives`), Testaufbau ok |
| T2.9 | 2 Tauchgänge, einer mit 400 m / zweimal derselbe in einem Download | importiert | `Rejected(depthOutOfRange)`, der andere `Saved` / der zweite `SkippedDuplicate` | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T2.10 | bekannter Tauchcomputer `dc-1` | importiert | gespeicherter Tauchgang verweist auf `dc-1` | ✅ 2026-11-20: rot wegen `UnimplementedError` |

Tests: `test/domain/import/import_service_test.dart` (In-Memory-Drift, für T2.8 ein Repository, das genau ein Speichern scheitern lässt). `preview` liefert dieselben Ergebnisse ohne zu speichern (T2.2).
Toleranzen nach ADR 0003: Start ±2 min **und** max. Tiefe ±0,5 m. Plausibilität läuft zentral im `ImportService` (security §9.2). Neue Abfragen `findBySource`, `listStartingBetween` im `DiveRepository`.

## T3: Fingerprint und Geräte-Identität (`domain/import/dive_computer_registry.dart`, security A1)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T3.1 | Gerät mit Seriennummer S unbekannt | Download mit 3 Tauchgängen, alle gespeichert | Gerät angelegt, `last_fingerprint` = Fingerprint des **neuesten** Tauchgangs | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.2 | Gerät S bekannt mit Fingerprint F | neuer Download startet | Plugin bekommt `sinceFingerprint = F` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.3 | Download liefert 2 Tauchgänge, dann Abbruch | Abbruch | 2 Tauchgänge in Vorschau, `last_fingerprint` **unverändert** | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.4 | gespeicherte Seriennummer S, Gerät meldet per `DEVINFO` S′ ≠ S bei gleichem Namen bzw. gleicher Adresse | Download | `SerialMismatch`-Ereignis, **kein** Fingerprint geschrieben, UI-Warnung | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.5 | wie T3.4, Nutzer wählt „Als neues Gerät verwenden“ | bestätigt | neues Gerät S′ angelegt, Fingerprint von S unberührt | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.6 | Speichern in Vorschau abgebrochen (Nutzer wählt nichts) | Vorschau verlassen | Fingerprint **nicht** gesetzt | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerRegistry`), Testaufbau ok |
| T3.7 | Gerät S bekannt, neues Handy (andere BLE-Adresse) | Download, Seriennummer S | dasselbe Gerät, Adresse aktualisiert, neuer Fingerprint | ✅ 2026-11-20: rot wegen `UnimplementedError` |

Tests: `test/domain/import/dive_computer_registry_test.dart` (In-Memory-Drift, `DriftDiveComputerRepository`). Die Seriennummer meldet das Plugin erst am Ende (`DownloadCompleteEvent.serialNumber`), deshalb wird in `finish` geprüft. „Neuester“ Fingerprint = der des gespeicherten Tauchgangs mit dem spätesten Start.

## T4: Adapter ParsedDive → ImportedDive (`data/import/divecomputer/`)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T4.1 | `ParsedDive` mit Datum 2026-11-14 10:42:00, TZ-Offset +7200 s | übersetzt | `startTime` = 10:42 Ortszeit, `startInstant` = 08:42 UTC | ✅ 2026-11-20: rot wegen `UnimplementedError` (`importedFromParsedDive`), Testaufbau ok |
| T4.2 | `ParsedDive` ohne TZ-Offset | übersetzt | `startTime` = Gerätezeit, `startInstant` = null | ✅ 2026-11-20: rot wegen `UnimplementedError` (`importedFromParsedDive`), Testaufbau ok |
| T4.3 | Sample mit `tankPressuresBar = [200.0, null, 180.0]` | übersetzt | 2 Druckwerte mit `tankIndex` 0 und 2 | ✅ 2026-11-20: rot wegen `UnimplementedError` (`importedFromParsedDive`), Testaufbau ok |
| T4.4 | Gasgemisch O₂ 0,32 / He 0 | übersetzt | Gas „EAN32“ | ✅ 2026-11-20: rot wegen `UnimplementedError` (`importedFromParsedDive`), Testaufbau ok |
| T4.5 | **Fixtures** `test/fixtures/divecomputer/eon_core/*.bin` (3 echte EON-Core-Tauchgänge, aufgenommen am 2026-11-20 per BLE, Seriennummer genullt, siehe README dort) | über `parseRawDiveData` geparst | erwartete Tiefe, Dauer und Sample-Anzahl laut `…expected.json` | ✅ 2026-11-20 auf dem S25 Ultra: libdivecomputer liest alle 3 Tauchgänge wie erwartet (sofort grün, prüft den übernommenen Parser). Adapter und Plausibilität rot wegen `UnimplementedError` (`importedFromParsedDive`) |
| T4.6 | `avgDepthMeters` = 0,0 (EON Core) | übersetzt | Ø-Tiefe zeitgewichtet aus den Samples; ohne Samples `null`, nie 0 | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T4.7 | keine Min./Max.-Temperatur | übersetzt | aus den Sample-Temperaturen | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T4.8 | Fingerprint `5576006a` | übersetzt | `source=diveComputer`, `sourceId` = `EON Core:5576006a`, Fingerprint als Bytes | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T4.9 | Ereignisse mit und ohne Daten | übersetzt | Zeit und Typ bleiben, Daten als Text `mix=1` | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T4.10 | Samples mit NDL (decoType 0) und Dekostopp (decoType 2) | übersetzt | `ndlS` bzw. `decoCeilingM`/`decoTimeS`, Temperatur, Puls, Gas-Index | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T4.11 | Teil-Samples mit derselben Zeit (EON Core: erst Tiefe, dann Temperatur) | übersetzt | zu einem Sample zusammengeführt, spätere Werte gewinnen, fehlende bleiben, Druck pro Flasche vereint | ✅ 2026-11-20: rot, 4 statt 2 Samples. Gefunden mit T4.5: die Plausibilitätsprüfung verwarf 3–5 Samples pro echtem Tauchgang und damit Temperaturen |

Tests: `test/data/import/divecomputer/parsed_dive_adapter_test.dart` (PC). T4.5: `integration_test/eon_core_parse_test.dart` (auf dem Handy: `flutter test integration_test/eon_core_parse_test.dart`). Die Fixtures stecken eingebettet in `integration_test/eon_core_fixtures.g.dart`, erzeugt mit `dart run tool/embed_fixtures.dart`. `test/tool/embed_fixtures_test.dart` schlägt fehl, wenn die Datei nicht zu den Fixtures passt.
Neue Dev-Abhängigkeit: `integration_test` (Teil des Flutter-SDK, BSD-3).
Nicht in diesem Paket: die Import-Oberfläche (T12.4–T12.11) und das Zusammenspiel mit dem Plugin-Download. Sie folgen als nächster Schritt.

**Umgesetzt (Phase 50, 2026-11-20), T1–T4:**
- [x] T1 `checkPlausibility` → T1.1–T1.10 grün
- [x] T2 `ImportService` (+ `findBySource`, `listStartingBetween`) → T2.1–T2.10 grün. Bestätigte T2.3-Fälle ersetzen die Messdaten, Nummer, Tauchplatz, Notizen und Bewertung bleiben.
- [x] T3 `DiveComputerRegistry`, `DriftDiveComputerRepository` → T3.1–T3.7 grün
- [x] T4 `importedFromParsedDive` → T4.1–T4.4, T4.6–T4.11 grün (PC). **T4.5 auf dem S25 Ultra grün (9/9):** alle 3 echten Tauchgänge bestehen die Plausibilitätsprüfung ohne Änderung, Ø-Tiefe und Temperatur werden aus den Samples ergänzt. Die T4.5-Erwartung zur Sample-Anzahl zählt seit T4.11 Zeitpunkte statt Rohsamples.
- Gesamt: `flutter test` 195/195, `flutter analyze` ohne Befund.

## T17: BLE-Import von der Übertragung bis ins Logbuch (`domain/import/dive_computer_import.dart`, design §4.1)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T17.1 | EON Core bekannt mit Fingerprint F | Download mit 2 Tauchgängen | Plugin bekommt F. Tauchgänge in Reihenfolge, Seriennummer und Firmware im Ergebnis, Fortschritt und Tauchgänge gehen an die Oberfläche | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DiveComputerImport.download`) |
| T17.2 | Gerät unbekannt | 2 Tauchgänge gespeichert | Gerät angelegt, Tauchgänge verweisen darauf (auch beim **ersten** Import), nächster Download startet nach dem neuesten | ✅ 2026-11-20: rot, wie T17.1 |
| T17.3 | 2 Tauchgänge, dann Abbruch durch Nutzer | gespeichert | beide gespeichert, Fingerprint unverändert | ✅ 2026-11-20: rot, wie T17.1 |
| T17.4 | 1 Tauchgang, dann `download_error` | gespeichert | Ende `connectionLost`, Tauchgang gespeichert, Fingerprint unverändert | ✅ 2026-11-20: rot, wie T17.1 |
| T17.5 | `download_crashed` | Download | Ende `failed` mit Code | ✅ 2026-11-20: rot, wie T17.1 |
| T17.6 | bekannte Seriennummer S, Gerät meldet S′ | Download / „Als neues Gerät verwenden“ | Abweichung steht **vor** der Vorschau im Ergebnis. Danach neues Gerät S′, Fingerprint von S unberührt, Tauchgänge verweisen auf S′ | ✅ 2026-11-20: rot, wie T17.1 |
| T17.7 | Download fertig | nichts ausgewählt, gespeichert | nichts gespeichert, Fingerprint unverändert (T3.6) | ✅ 2026-11-20: rot, wie T17.1 |
| T17.8 | 1 exaktes und 1 ähnliches Duplikat | Vorschau, dann ähnliches bestätigt | `SkippedDuplicate`, `NeedsConfirmation`, `Saved`. Bestätigtes wird gespeichert | ✅ 2026-11-20: rot, wie T17.1 |
| T17.9 | PIN angefordert, keine neuen Tauchgänge | Code eingegeben | Code geht ans Gerät, Ende `completed` ohne Tauchgänge | ✅ 2026-11-20: rot, wie T17.1 |

Tests: `test/domain/import/dive_computer_import_test.dart` (In-Memory-Drift, Fake-Quelle).

## T18: Plugin als `DiveComputerSource` (`data/import/divecomputer/plugin_dive_computer_source.dart`)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T18.1 | Plugin meldet dasselbe Gerät zweimal, eins ohne Namen | Suche | nur BLE, jede Adresse einmal, ohne Namen steht das Produkt da, Stream endet mit der Suche | ✅ 2026-11-20: rot wegen `UnimplementedError` (`PluginDiveComputerSource.discover`) |
| T18.2 | Gerät mit Modell −1 (z. B. Ocean) | Suche, dann Stopp | sichtbar, `supported = false` | ✅ 2026-11-20: rot, wie T18.1 |
| T18.3 | Fingerprint `5576006a` | Download | Plugin bekommt Hex-Text, ohne Uhrzeit-Abgleich; ohne Fingerprint `null` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`…download`) |
| T18.4 | Fortschritt, 1 Tauchgang, Ende | Download | über `importedFromParsedDive` übersetzt (`sourceId`, Ø-Tiefe), Ende mit Seriennummer und Firmware | ✅ 2026-11-20: rot, wie T18.3 |
| T18.5 | BLE-Download läuft | Abbrechen | `cancelDownload`, `TransferCancelled`, Stream endet, **obwohl das Plugin bei BLE nach Abbruch nichts mehr meldet** | ✅ 2026-11-20: rot, wie T18.3 |
| T18.6 | USB: Plugin schickt nach Abbruch noch Tauchgänge und `onDownloadComplete` | Abbrechen | kein `TransferCompleted` | ✅ 2026-11-20: rot, wie T18.3 |
| T18.7 | Fehlercodes | Download | `connect_failed`, `bond_failed`, `not_found`, `download_error` = Verbindungsproblem, sonst unerwarteter Fehler | ✅ 2026-11-20: rot, wie T18.3 |
| T18.8 | PIN angefordert | Code eingegeben | `PinRequested`, Code geht an `submitPinCode` | ✅ 2026-11-20: rot, wie T18.3 |
| T18.9 | Adresse `…:3F:7A` bzw. iOS-UUID `…3A2B` | Kurzkennung | „3F7A“ bzw. „3A2B“ | ✅ 2026-11-20: rot wegen `UnimplementedError` (`shortId`) |

Tests: `test/data/import/divecomputer/plugin_dive_computer_source_test.dart` (Fake-`DiveComputerHostApi`, Rückrufe direkt am `DiveComputerService`).
Nicht am PC testbar: Laufzeit-Berechtigungen und Bluetooth-Zustand (`permission_handler`), Bildschirm anlassen und „Bluetooth einschalten“ (eigener Plattform-Kanal). Prüfung auf dem S25 Ultra mit dem echten EON Core.

**Umgesetzt (Phase 50, 2026-11-20), BLE-Import T12.4–T12.11, T12.14 (Import), T12.16–T12.25, T17, T18:**
- [x] `DiveComputerImport` (Download → `ImportService` → `DiveComputerRegistry`), neu `DiveComputerRegistry.ensure`, damit Tauchgänge schon beim ersten Import auf ihr Gerät verweisen → T17.1–T17.9 grün. Gespeichert wird **chronologisch**, damit die Nummern stimmen, auch wenn der Tauchcomputer den neuesten zuerst schickt.
- [x] `PluginDiveComputerSource` → T18.1–T18.9 grün. T18.6 umbenannt: Nach einem Abbruch endet der Stream sofort, späte Ereignisse (USB-Flush) werden nicht abgewartet. Aussage des Tests unverändert.
- [x] Oberfläche `ImportScreen`, `DiveComputerScreen` (Suche, Übertragung, PIN-Dialog, Seriennummer-Warnung, Vorschau), Texte in `app_de.arb` → alle T12-Import-Zeilen grün.
- [x] Plattform: `permission_handler` 13.0.2 (MIT, auch die 5 Plattformpakete), `PermissionBluetoothAccess`, Kanal `io.github.wessleph.divedown/device` (Android: Bluetooth an/aus, System-Dialog, SDK-Stufe, Bildschirm an; iOS: Bildschirm an). Manifest nach security §4 (`neverForLocation`, Standort und alte Bluetooth-Rechte nur bis SDK 30), `NSBluetoothAlwaysUsageDescription`.
- [x] Plugin (`// DiveDown:`): Suunto Ocean und Nautic werden mit Modell −1 gemeldet (`UnsupportedComputers.kt`, `BleScanner.swift`), JUnit `UnsupportedComputersTest` grün. **Ungeprüft:** der echte BLE-Name der Ocean.
- Gesamt: `flutter test` 242/242, `flutter analyze` ohne Befund.
- Noch offen aus §5.9: „Vergleichen“, „Tauchplatz für Ausgewählte setzen“, Sparkline und Info-Zeile „unplausible Messwerte entfernt“. Aus §5.7: „Logs senden“ (kommt mit T10). Aus §5.5: Untertitel „Zuletzt: EON Core, vor 3 Tagen“.
- **Auf dem S25 Ultra (Android 17) mit dem echten EON Core geprüft, 2026-11-20:** Vorab-Erklärung, System-Dialog nur „Geräte in der Nähe“ (kein Standort), Suche stoppt nach 30 s, bei laufender Suunto-App „Kein Tauchcomputer gefunden“ mit Suunto-Hinweis. Nach Deaktivieren der Suunto-App gefunden, **71 Tauchgänge in ca. 4,5 min** übertragen, alle plausibel, Nummern #1–#71 chronologisch, Bildschirm blieb an, kein PIN nötig (Kopplung bestand). Zweiter Download mit Fingerprint nach ca. 3 s „Alles auf dem neuesten Stand“, Gerät als „Bekannt“ markiert.
- Gefunden auf dem Handy und behoben (T12.26, T12.27): Der Import-Tab behielt nach dem Speichern die alte Vorschau. Der Tauchcomputer-Ablauf läuft jetzt über dem Tab-Gerüst (Root-Navigator), der Import-Tab öffnet immer bei der Quellenwahl. `flutter test` 244/244.
- Nicht auf dem Handy geprüft: PIN-Dialog (EON Core war gekoppelt), Abbrechen, Verbindungsabbruch, Seriennummer-Warnung. Diese Fälle decken nur die Widget-Tests ab.
- iOS: `permission_handler` braucht im Podfile `PERMISSION_BLUETOOTH=1`. Das kommt mit der iOS-Pipeline (KW 49), Swift ist ohne Mac nicht gebaut.

## T5: FIT-Import (`data/import/fit/`, security A2/R3)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T5.1 | gültige FIT-Datei eines Tauchgangs (Fixture, Suunto Ocean) | geparst | 1 `ImportedDive` mit Profil, Temperatur, `sourceId` aus `file_id` || ✅ 2026-11-20: rot, wie T5.2. Fixture vorerst Submersions Garmin-Datei, eine Ocean-Datei folgt (README im Fixture-Ordner). Ergänzt: T5.1b mit synthetischer Suunto-Datei |
| T5.2 | Datei > 10 MB | geparst | `FileTooLarge`, ohne Parser-Aufruf || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok |
| T5.3 | Datei ohne `.FIT`-Signatur im Header | geparst | `NotAFitFile`, ohne Parser-Aufruf || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok |
| T5.4 | Header gültig, CRC falsch | geparst | `CorruptFile` || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok |
| T5.5 | gültige Datei, nach 50 % abgeschnitten | geparst | `CorruptFile`, **kein Absturz** || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok |
| T5.6 | FIT einer Laufaktivität | geparst | `NoDiveInFile` || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok (Laufen synthetisch erzeugt) |
| T5.7 | Parser hängt (simuliert) | 30 s vergangen (`fake_async`) | `Timeout`, Isolate beendet || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok. Ergänzt: T5.7b, ein werfender Parser ergibt `corrupt` |
| T5.8 | Fuzz: 200 zufällig veränderte Varianten der Fixture (fester Seed) | jeweils geparst | jede liefert Ergebnis **oder** definierten Fehler, nie eine ungefangene Exception || ✅ 2026-11-20: rot wegen `UnimplementedError` (`FitDiveParser.parse`), Testaufbau ok. Bei jeder dritten Variante wird die CRC neu berechnet, damit der Parser selbst kaputte Daten sieht |
| T5.9 | Dateiname `../../databases/x.fit` | über „Teilen“ empfangen | Name nur angezeigt, nie als Pfad verwendet. Kein Schreiben außerhalb des Cache. || ✅ 2026-11-20: rot wegen `UnimplementedError` (`readSharedFile`). Dazu: Datei im Cache wird gelesen und gelöscht, > 10 MB, fehlende Datei |

Tests: `test/data/import/fit/fit_dive_parser_test.dart`, `test/data/import/fit/shared_file_reader_test.dart`. Synthetische FIT-Dateien baut `test/support/fit_builder.dart` (aus Submersion) mit `fit_tool`.
Festlegungen: `sourceId` = `<file_id.serial_number>:<time_created in Unix-Sekunden>`. Größenlimit **10 MB** wie A2 und ui-spec §5.8 (security G2 nennt noch 20 MB). Gasgemische ohne Flaschen-Infos werden je eine Flasche, wie beim BLE-Adapter. Der Parser läuft in einem Isolate, das bei Zeitüberschreitung beendet wird. Die Ablaufsteuerung ist für T5.7 austauschbar.
Neue Abhängigkeiten (Lizenzen am 2026-11-20 an den eingesetzten Versionen geprüft): `fit_tool` 1.0.5 (BSD-3, dazu `csv` 5.1.1 und `logger` 1.4.0, beide MIT), `file_picker` 13.4.0 (MIT, Plattformpakete MIT; `cross_file`, `win32`, `ffi_leak_tracker` BSD-3; `dbus` 0.8.1 MPL-2.0 ohne Vermerk „Incompatible With Secondary Licenses“, nur Linux; `xml`, `petitparser` MIT), `receive_sharing_intent` 1.8.1 (Apache-2.0), Dev: `fake_async` (Apache-2.0).

**Umgesetzt (Phase 50, 2026-11-20), FIT-Import T5.1–T5.9, T12.28–T12.34, T12.14 (FIT):**
- [x] `FitDiveParser`: Größe, `.FIT`-Header und Datei-CRC vor dem Parsen, dann `importedFromFit` in einem eigenen Isolate mit 30 s Zeitlimit (wird bei Zeitüberschreitung beendet). Sechs Extraktoren aus Submersion übernommen (`lib/data/import/fit/`, Herkunftskopf, seit `e78a87cb` unverändert): Profil mit Deko-Werten, Flaschendruck, Gase, Zeit. Ohne GPS-Spur, Gewebe-Werte, Gaswechsel und Gerätenamen (keine Felder in DiveDown). Einstiegsposition kommt als `siteLat`/`siteLon` mit → T5.1–T5.8 grün, Fuzz 200/200.
- [x] **Teilen ohne `receive_sharing_intent`:** Das Plugin (1.8.1) schreibt geteilte Dateien unter Android nach `File(cacheDir, <Name der sendenden App>)`. Ein Name mit `../` schreibt also außerhalb des Cache, bevor DiveDown die Datei sieht (security A2). Außerdem baute es hier nicht (JVM-Ziel). Ersetzt durch `SharedFileIntake.kt` und `MainActivity.kt`: Inhalt per `ContentResolver` direkt in den Speicher, höchstens 10 MB, der Name ist nur Anzeige. JUnit `SharedFileIntakeTest` 5/5. Dart: `ChannelSharedFiles`. `readSharedFile` (T5.9) bleibt für iOS, wo Dateien als Pfad im Inbox-Ordner ankommen. Abhängigkeit entfernt.
- [x] Dateiauswahl über `file_picker` (`SystemFilePicker`). Das Plugin prüft Path-Traversal selbst (`PickerPaths.uniqueCachedFile`). Gelesen wird in den Speicher, der Cache wird danach geleert.
- [x] Vorschau als gemeinsames Widget `ImportPreview` für BLE und FIT. `FitImportScreen` mit „Datei wird gelesen …“ ab 300 ms (§4) und den Fehlertexten aus §5.8. Geteilte Dateien öffnen die FIT-Vorschau von jedem Tab aus.
- Testaufbau T12.34: wartet mit `pumpAndSettle`, weil der Seitenwechsel aus einem anderen Tab länger dauert. Aussage unverändert.
- Gesamt: `flutter test` 275/275, `flutter analyze` ohne Befund, Debug-APK baut, Manifest ohne neue Rechte.
- **Auf dem S25 Ultra geprüft, 2026-11-20:** Datei-Dialog mit der Fixture: Vorschau „Aus Datei: …“, 26.03.2026 11:02, 58,9 m, 75 min, gespeichert. Ein FIT-Export der Suunto-App (EON-Core-Tauchgang vom 13.11.) kam als `VIEW` mit `application/octet-stream` an und wurde gelesen. Die Vorschau warnte „Ähnlicher Tauchgang vorhanden“ (gleicher Tauchgang schon per BLE da), der Haken war aus. Ein `adb`-Teilen ohne Leserechte zeigte richtig „konnte nicht gelesen werden“ statt abzustürzen.
- Beobachtet: Die Suunto-App schreibt keine Seriennummer in `file_id`, die `sourceId` lautet dann `0:<time_created>`. Sie kennt den Zeitversatz (hier +7 h), der EON Core per BLE nicht. Die Wandzeit stimmt trotzdem überein. Ältere Tauchgänge bekommen die nächste freie Nummer (#72 für März 2026), nicht eine Nummer nach Datum.
- Offen: echte Ocean-Fixture, iOS (Dokumenttyp FIT und „Öffnen in“, kommt mit der iOS-Pipeline), „Logs senden“ (T10).

## T6: Apple Health (`data/import/health/`, design §4.3, ui-spec §5.10, security G3, ADR 0003 Nachtrag 2026-11-26)

> **Abgenommen am 2026-11-26** (mit den drei Empfehlungen: iOS 15 Kachel deaktiviert, Workouts ohne Tiefe überspringen, Zeitraum „Seit letztem Import“ bzw. „Letzte 12 Monate“). Ersetzt die erste Fassung T6.1–T6.4 (nie rot gesehen).
> Entschieden am 2026-11-26: eigener Swift-Kanal statt Paket `health` (ADR 0003, Nachtrag). Der Freund mit der Apple Watch Ultra testet am Gerät.

**Aufbau:** Der Swift-Kanal `ios/Runner/HealthDiveChannel.swift` (`MethodChannel io.github.wessleph.divedown/health`) liefert nur **Rohdaten**: Workouts vom Typ Tauchen mit UUID, Start, Ende, dem Versatz zu UTC (aus `HKMetadataKeyTimeZone`, sonst der Zeitzone des Telefons) und die drei Reihen Tiefe (m), Wassertemperatur (°C) und Puls (1/min) als Zeit-Wert-Paare. Das Zusammenführen geschieht in Dart (`lib/data/import/health/health_dive_mapper.dart`) und ist damit hier testbar. Gelesen wird nur, nichts geschrieben.

**Was wir von Submersion lernen** (`healthkit_service.dart`, GPL-3, Logik nachgebaut, Herkunft im Dateikopf):
- iOS verrät nie, ob der Lesezugriff verweigert wurde. Ohne Zugriff kommen einfach keine Daten. Ein Zustand „Berechtigung verweigert“ lässt sich also nicht erkennen (ui-spec §5.10 wird angepasst).
- HealthKit liefert echte Zeitpunkte. Gespeichert wird wie bei allen Quellen die Uhrzeit, die der Taucher gesehen hat (sonst ist der Tauchgang um die Zeitzone verschoben, Submersion-Issue 2810).
- Pro Sekunde können mehrere Tiefenwerte aus verschiedenen Quellen liegen; der tiefste zählt. Temperatur und Puls werden seltener gemessen und dem nächsten Tiefenpunkt bis 30 s Abstand zugeordnet.
- Tiefe und Wassertemperatur gibt es in HealthKit erst ab iOS 16, den Trainingstyp `underwaterDiving` erst ab iOS 17 (gefunden im CI-Lauf 45898807045). Die App läuft ab iOS 15, der Import ab iOS 17.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T6.1 | Rohdaten: Workout `7C1E…`, 10:42–11:29 UTC, Versatz +7200 s (Kairo); Tiefe jede Sekunde (max. 18,4 m), Temperatur alle 10 s (24 → 23 °C), Puls alle 5 s | `mapHealthDive` | 1 `ImportedDive`: `source` appleHealth, `sourceId` = UUID, `start` 12:42 (Uhrzeit Kairo, als UTC gespeichert), `startInstant` 10:42 UTC, `utcOffsetS` 7200, Dauer 47 min, max. 18,4 m, Ø-Tiefe zeitgewichtet (≈ 12,3 m), Temperatur 23–24 °C; Samples mit Temperatur und Puls; keine Flaschen, kein Druck. Mit Versatz +3600 (Telefon in Zürich, Workout ohne Zeitzone) 11:42 | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.2 | Kanal `io.github.wessleph.divedown/health` | `availability`, `requestReadAccess`, `diveWorkouts(from, to)` | Antworten `available`/`needsNewerIos`/`unavailable` (Unbekanntes und fehlender Kanal unter Android → `unavailable`); Zeitraum als ms; Workouts mit UUID, Start/Ende in UTC, Versatz, drei Reihen `[ms, Wert]`; kaputte Daten oder `PlatformException` → `HealthReadFailure`. Die Zeitzone rechnet die Swift-Seite aus (Workout-Zeitzone, sonst die des Telefons), weil Dart keine Zeitzonen-Datenbank hat | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.3 | Tiefenreihe unsortiert, zwei Werte in derselben Sekunde (12,0 und 12,4 m), ein Wert vor dem Start | `mapHealthDive` | sortiert, je Sekunde der tiefere Wert, Wert vor dem Start verworfen | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.4 | Temperatur 40 s vom nächsten Tiefenpunkt entfernt; Puls 20 s | `mapHealthDive` | Temperatur dort leer, Puls übernommen | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.5 | Workout ohne Tiefenwerte (ältere Watch oder kein Zugriff auf die Tiefe) | `mapHealthDive` | `null`, der Tauchgang wird übersprungen; gezählt als „ohne Tiefe“ | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.6 | Fake-Store mit zwei Tauch-Workouts, eines davon ohne Tiefe; bzw. Fehler | `StoreHealthDiveSource.fetch(from, to)` | 1 Tauchgang, 1 übersprungen, neuester zuerst; Zeitraum an den Store übergeben; Fehler → `HealthReadFailure` statt Absturz; Verfügbarkeit und Berechtigung gehen an den Store | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.7 | Logbuch mit Apple-Health-Tauchgängen vom 2.11. und 14.11. 12:42, FIT vom 20.11.; bzw. nur FIT | `healthImportFrom(dives, now)` | ab 13.11. 12:42 (neuester Health-Tauchgang minus 1 Tag); ohne früheren Import 12 Monate zurück, `since` leer | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.8 | iOS, Health verfügbar | Import → „Apple Health“ | eigene Seite §5.10 (statt „kommt bald“) mit Vorab-Text und Hinweis „bis ca. 40 m“; Zeitraum „Letzte 12 Monate“, nach einem früheren Import zusätzlich „Seit letztem Import (ab 13.11.2026)“, vorgewählt; „Tauchgänge suchen“ fragt die Berechtigung an und sucht bis jetzt; Treffer → Vorschau §5.9 „Aus Apple Health“ mit „1 Training ohne Tiefe übersprungen.“, Speichern → „1 Tauchgang importiert“; derselbe Tauchgang ein zweites Mal → „Bereits im Logbuch“ | ✅ 2026-11-26: rot, Snackbar „Kommt mit einem der nächsten Updates.“ statt der Seite |
| T6.9 | keine Tauchgänge im Zeitraum; bzw. Lesefehler | Suche | „Keine Tauchgänge im gewählten Zeitraum gefunden.“, Hinweis auf Ultra und „Tiefe“, dazu neu: „Fehlt der Zugriff? Erlaube ihn in der Health-App → Profil → Apps → DiveDown.“; bei Fehler „Apple Health konnte nicht gelesen werden.“ mit „Erneut versuchen“ | ✅ 2026-11-26: rot, Seite fehlt (Knopf „Tauchgänge suchen“ nicht gefunden) |
| T6.10 | iOS 15 oder 16; Gerät ohne Health; Android | Import-Seite | Kachel deaktiviert mit „Benötigt iOS 17 oder neuer.“, Antippen bleibt auf der Seite; ohne Health keine Kachel; unter Android nie | ✅ 2026-11-26: rot, Hinweis fehlt bzw. Kachel trotz „unavailable“ sichtbar; Android schon grün (Absicherung) |
| T6.11 | importierter Tauchgang mit Puls; bzw. ohne | Detail | Quelle „Apple Watch“ (ohne Modell, das Gerät wird nicht gespeichert); kein Chip „Luft“; Chip „Puls“ an, eigene Achse in `accent` (Watch-Tauchgänge haben keine Luft-Kurve), im Werte-Feld „Puls 95 /min“; Chip schaltet aus; ohne Puls kein Chip und kein Wert | ✅ 2026-11-26: rot, Chip fehlt; Quelle und „ohne Puls“ schon grün (Absicherung) |
| T6.12 | Import mit 2 Workouts, eines ohne Tiefe; bzw. Lesefehler | Diagnose-Protokoll | Kategorie `health`: „2 workouts, 1 dives, 1 without depth, … samples“; **keine** Tiefen-, Temperatur- oder Pulswerte und keine UUID (security §3); bei Fehler nur der Fehlercode, nicht die Meldung von HealthKit | ✅ 2026-11-26: rot wegen `UnimplementedError` |
| T6.13 | `Info.plist`, `Runner.entitlements`, `project.pbxproj`, `HealthDiveChannel.swift` | gelesen | `NSHealthShareUsageDescription` auf Deutsch; `NSHealthUpdateUsageDescription` nur mit dem Hinweis, dass nichts geschrieben wird (Apple verlangt ihn, ITMS-90683); Entitlements nur `com.apple.developer.healthkit` = true (keine Clinical Records, keine Background Delivery); `CODE_SIGN_ENTITLEMENTS` an den drei Konfigurationen von Runner, nicht an den Tests; Swift-Datei im Target, fragt nur Lesen an (`toShare: nil`) | ✅ 2026-11-26: rot, Schlüssel und Dateien fehlen |
| T6.14 | von Hand am iPhone mit Apple Watch Ultra (Freund) | Import aus Apple Health | Berechtigungsdialog nur mit Lesen von Workouts, Tiefe, Wassertemperatur, Puls; Tauchgänge mit Profil, Zeit stimmt mit der Watch überein || ⏸ vor Weihnachten nicht möglich (2026-11-27): Die App ist für den Freund ein Geschenk. Bis dahin prüfbar nur ohne Tauchdaten (Kachel, Seite, Berechtigungsdialog, „Keine Tauchgänge gefunden“). Nach Weihnachten: Rückmeldung über „Fehler melden“ mit Diagnose-Protokoll (enthält Anzahl Trainings/Samples, keine Werte) |

Tests: `test/data/import/health/health_dive_mapper_test.dart` (T6.1, T6.3–T6.5), `test/data/platform/health_channel_test.dart` (T6.2), `test/data/import/health/store_health_dive_source_test.dart` (T6.6, T6.7, T6.12), `test/features/import/health_import_test.dart` (T6.8–T6.10, Quelle aus T6.11), `test/features/logbook/heart_rate_test.dart` (T6.11), `test/ios/ios_health_config_test.dart` (T6.13).
Fixtures: `test/support/health_fixtures.dart` baut den Tauchgang „Elphinstone“ als Roh-Workout und, für die UI-Tests unabhängig vom Mapper, als fertigen `ImportedDive`. Sobald der Freund importiert hat, ergänzen wir einen echten (anonymisierten) Tauchgang; der kommt nicht aus dem Diagnose-Protokoll (das enthält keine Health-Werte), sondern über „Logbuch sichern“.
Stubs: `domain/import/health_import.dart` (`healthImportFrom`), `data/import/health/health_dive_mapper.dart`, `StoreHealthDiveSource`, `ChannelHealthStore`; Provider `healthDiveSourceProvider`, `healthAvailabilityProvider`; Texte schon in `app_de.arb`.
Testkorrektur vor dem Commit: Die Quelle „Apple Watch“ steht in der Liste nur als Icon; der Test prüft sie jetzt im Detail.

**Umgesetzt (2026-11-26), T6:**
- [x] `healthImportFrom`, `mapHealthDive` (tiefster Wert je Sekunde, Temperatur/Puls bis 30 s, Ø-Tiefe über `meanDepthFromSamples`, Uhrzeit aus dem Versatz der Swift-Seite), `StoreHealthDiveSource` (neuester zuerst, Zählung im Protokoll, Fehler nur als Code), `ChannelHealthStore` (Vertrag wie oben, fehlender Kanal → `unavailable`) → T6.1–T6.7, T6.12 grün.
- [x] Seite `/import/health` (ohne Tab-Leiste): Vorab-Text, Hinweis 40 m, Zeitraum (Radio), Knopf „Tauchgänge suchen“ unten über der Tastatur-Ebene (T36); die Berechtigung wird beim ersten Suchen angefragt, nicht vor dem Zeitraum (ein Schritt weniger, §5.10 sonst unverändert). Treffer → `ImportPreview` mit Hinweis auf übersprungene Trainings; keine Treffer bzw. Fehler als Hinweis mit Icon, Fehler mit „Erneut versuchen“ → T6.8, T6.9 grün.
- [x] Import-Seite: Kachel nach `healthAvailabilityProvider` (an, deaktiviert mit „Benötigt iOS 17 oder neuer.“, ausgeblendet); „Kommt mit einem der nächsten Updates.“ wird nicht mehr gebraucht → T6.10 grün.
- [x] Profil: Ebene „Puls“ (untere Hälfte, eigene Skala in `accent`), an statt „Luft“, wenn es keinen Druck gibt; Werte-Feld „Puls 95 /min“; die Ebenen werden nur bei einem anderen Tauchgang zurückgesetzt, nicht beim Neuladen desselben → T6.11 grün.
- [x] iOS: `HealthDiveChannel.swift` (nur Lesen, `HKQuantitySeriesSampleQuery` für alle Werte auch aus Serien, Zeitzone aus `HKMetadataKeyTimeZone`, sonst die des Telefons), registriert in `AppDelegate.swift`; `Runner.entitlements` mit nur HealthKit, `CODE_SIGN_ENTITLEMENTS` an Runner; `NSHealthShareUsageDescription` → T6.13 grün. `ios-release.yml` bricht mit klarer Meldung ab, wenn das Profil kein HealthKit enthält.
- [x] `THIRD_PARTY.md` (Ablauf aus Submersion, Commit `4e638982`), security.md §5: Paket `health` entfällt.
- Testkorrektur: Zwei Tests legten den früheren Import erst nach dem App-Start an (das Logbuch war schon geladen); jetzt vorher, wie in den anderen Tests. Der Test „Letzte 12 Monate wählen“ prüft jetzt mit früherem Import, sonst wäre er ohne Wahl grün.
- Gesamt: `flutter test` 530/530, `flutter analyze` ohne Befund, Format sauber. Swift-Seite: kompiliert nur in der CI (iOS-Job), T6.14 am Gerät steht aus.

## T7: Luftverbrauch (`domain/metrics/sac_calculator.dart`, design §6)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T7.1 | Flasche 12 l, 200 → 50 bar, Dauer 50 min, mittlere Tiefe 10 m (Salzwasser) | Ø-SAC berechnet | (150 × 12) / (50 × 2,0) = **18,0 l/min** (±0,1) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |
| T7.2 | wie T7.1, Süßwasser | berechnet | Umgebungsdruck mit 9,81 kPa/m statt 10,05 kPa/m, Ergebnis entsprechend | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |
| T7.3 | Druckverlauf in Samples | Kurve berechnet | 1-min-Abschnitte. Abschnitt ohne Druckänderung = 0. Kein Abschnitt negativ. | ✅ 2026-11-27: rot wegen `UnimplementedError` (`SacCalculator.segments`), 6 Tests |
| T7.4 | kein Druck | berechnet | `null` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |
| T7.5 | Druck vorhanden, kein Flaschenvolumen | berechnet | `null` mit Grund `missingVolume` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |
| T7.6 | 2 Flaschen (Gaswechsel) | berechnet | SAC pro Flasche über deren Nutzungszeit | ⏸ zurückgestellt (2026-11-27, Entscheidung des Nutzers): Niemand taucht mit mehreren Flaschen, es ist auch nicht absehbar. Die App rechnet weiter mit Flasche 1. |
| T7.7 | Dauer 0 | berechnet | `null`, kein Division-durch-0 | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |
| T7.8 | Druck und Volumen da, keine Ø-Tiefe | berechnet | ohne Samples `null` mit Grund `depth`. Mit Samples: zeitgewichtetes Mittel der Samples | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SacCalculator.average` fehlt), Testaufbau ok |

Tests: `test/domain/metrics/sac_calculator_test.dart`. Annahme: Oberflächendruck **1,0 bar** (mit 1,013 bar läge T7.1 bei 17,84 und damit außerhalb ±0,1). Unbekannter Wassertyp zählt als Salzwasser. T7.3 (Kurve) und T7.6 (Gaswechsel) kommen mit dem Profil-Diagramm (KW 49).

**T7.3 ausgestaltet (2026-11-27):** Bisher rechnete das Diagramm für jeden Messpunkt einen gleitenden 60-s-Wert und zeichnete eine glatte Linie; ui-spec §6 verlangt eine Stufenlinie über feste 1-min-Abschnitte. `SacCalculator.segments(dive, tankIndex)` liefert Abschnitte [0, 60), [60, 120) … bis zum letzten Druckwert (der letzte darf kürzer sein); Druck an den Grenzen linear zwischen den Messwerten der Flasche; Umgebungsdruck aus der mittleren Tiefe der Samples im Abschnitt; Δp < 0 zählt als 0. Ohne Druck-Samples oder Flaschengröße leer. Tests: `test/domain/metrics/sac_segments_test.dart` (gleichmäßig 3 bar/min → 50 gleiche Abschnitte; Minute ohne Änderung bzw. mit steigendem Druck → 0; kürzerer letzter Abschnitt; Tiefe je Abschnitt; Messwerte nur alle 30 s; ohne Druck/Volumen leer).

**Umgesetzt (2026-11-27), T7.3:**
- [x] `SacCalculator.segments` (Abschnitte, Druck linear an den Grenzen, Tiefe je Abschnitt, nie negativ) → 6 Tests grün.
- [x] Profil: Ebene „SAC“ zeichnet jetzt die Stufenlinie aus diesen Abschnitten statt der glatten Linie je Messpunkt. „Luft jetzt“ im Werte-Feld bleibt beim gleitenden Wert der laufenden Minute (ui-spec §6).
- Gesamt: `flutter test` 538/538, `flutter analyze` ohne Befund. Am Handy noch nicht angesehen (nur Tauchgänge mit Druck-Samples, z. B. EON Core mit Sender).

## T8: Datenbank (`data/local/`, ADR 0004/0006)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T8.1 | leere DB | Tauchgang mit 1.800 Samples gespeichert und gelesen | identisch (Rundung ≤ 1e-6) | ✅ 2026-11-20: rot wegen `UnimplementedError` (Repository fehlt), Testaufbau ok |
| T8.2 | Tauchgang gespeichert | gelöscht | `deleted_at` gesetzt, nicht mehr in Liste, über „Rückgängig“ wiederherstellbar | ✅ 2026-11-20: rot wegen `UnimplementedError` (Repository fehlt), Testaufbau ok |
| T8.3 | IDs | neue Datensätze | UUID v4, nie Autoincrement | ✅ 2026-11-20: rot wegen `UnimplementedError` (Repository fehlt), Testaufbau ok |
| T8.4 | Schema v1 mit Daten | Migration auf v2 (sobald es eine gibt) | Daten unverändert. Vor der Migration existiert eine Kopie. | ✅ Kopie seit 2026-11-29 mit T47.4 (Review Antigravity K5: war beim Schema v2 vergessen worden) |
| T8.5 | Taucher mit `first_dive_number = 101`, keine Tauchgänge | 2 Tauchgänge importiert | Nummern 101, 102 | ✅ 2026-11-20: rot wegen `UnimplementedError` (Repository fehlt), Testaufbau ok |
| T8.6 | Tauchgänge #1–#5 | manuell #3 doppelt vergeben | gespeichert, Hinweis `duplicateNumber`, nicht blockiert | ✅ 2026-11-20: rot wegen `UnimplementedError` (Repository fehlt), Testaufbau ok |
| T8.7 | Katalog-Datei Version V1 geladen | App-Start mit gleicher Version | `catalogue_sites` nicht neu befüllt | ✅ 2026-11-20: rot wegen `UnimplementedError` (CatalogueLoader fehlt), Testaufbau ok |
| T8.8 | Katalog-Datei Version V2 | App-Start | `catalogue_sites` neu befüllt, `dives.site_name` unverändert | ✅ 2026-11-20: rot wegen `UnimplementedError` (CatalogueLoader fehlt), Testaufbau ok |

Tests: `test/data/local/dive_repository_test.dart` (T8.1–T8.6, zusätzlich: Nummern zählen pro Taucher), `test/data/local/catalogue_loader_test.dart` (T8.7, T8.8). In-Memory-SQLite (3.53.4) läuft unter Windows, Schema v1 mit 9 Tabellen wird angelegt.
Nachweis: `flutter test test/data`

**Umgesetzt (Phase 50, 2026-11-20):**
- [x] Repositories (`lib/data/local/drift_dive_repository.dart`) → T8.1–T8.3, T8.5, T8.6 grün. Nachweis: `flutter test test/data/local/dive_repository_test.dart` (6/6)
- [x] Katalog-Loader (`lib/data/local/catalogue_loader.dart`) → T8.7, T8.8 grün. Nachweis: `flutter test test/data/local/catalogue_loader_test.dart` (2/2). Zusätzlich einmalig mit dem echten Katalog geprüft: 5.401 Plätze in 177 ms (In-Memory, PC).

## T9: Tauchplatz-Vorschläge (`domain/sites/site_suggestions.dart`, ADR 0006)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T9.1 | eigener Name „Walensee, Quinten“ verwendet, Katalog enthält „Walchensee“ | Eingabe „wal“ | zuerst „Walensee, Quinten“ (eigen), dann Katalog | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.2 | Katalog enthält „SS Thistlegorm“ (EG) | Eingabe „thistle“ | Treffer „SS Thistlegorm“ mit „South Sinai, Ägypten“ (Region aus dem Katalog, Land deutsch). Ohne Region nur das Land, ohne beides nichts | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.3 | Eingabe „sha'ab el erg“ vs. Katalog „Sha’ab El Erg“ | gesucht | Treffer (ohne Akzente, Groß-/Kleinschreibung und Apostroph-Varianten) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.4 | 20 Treffer möglich | gesucht | höchstens 8 (eigene und Katalog zusammen) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.5 | Position bekannt (27,81 N / 33,92 O) | Eingabe „reef“ | nähere Treffer zuerst | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.6 | beliebige Eingabe | gesucht | letzte Zeile „‚…‘ als neuen Tauchplatz verwenden“ | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.7 | Name > 120 Zeichen im Katalog | angezeigt | auf 120 gekürzt, als reiner Text | ✅ 2026-11-20: rot wegen `UnimplementedError` (`SiteSuggester` fehlt), Testaufbau ok |
| T9.8 | Tauchgänge mehrerer Taucher mit Namen, ohne Namen, nur Leerzeichen, gelöscht | `ownSites` | jeder Name einmal, zuletzt benutzt zuerst, mit Verknüpfung und Position der letzten Nutzung. Leere und gelöschte fallen weg | ✅ 2026-11-20: rot wegen `UnimplementedError` (`DriftSiteRepository`) |
| T9.9 | Anna taucht an `osm_1` (EG), Ben an `osm_2` (DE) | `visitedCountries` | Anna {EG}, Ben {DE} | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T9.10 | 2 Katalog-Einträge | `catalogue` | beide mit allen Feldern | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T9.11 | Formular-Entwurf mit Katalog-Verknüpfung | `toDive` / `fromDive` | `site_catalogue_id`, `site_lat`, `site_lon` gespeichert bzw. übernommen. Der Entwurf entscheidet: ohne Verknüpfung wird sie gelöscht, auch bei gleichem Namen | ✅ 2026-11-20: rot, Felder werden nicht übernommen (Expected `osm_1`, Actual null) |
| T9.12 | Formular, Katalog geladen | „thistle“ getippt, Vorschlag gewählt | Feld „SS Thistlegorm“, Liste zu. Gespeichert mit `osm_1` und Position | ✅ 2026-11-20: rot, keine Vorschläge im Feld |
| T9.13 | Formular | „Walensee, Quinten“ getippt | Zeile „‚Walensee, Quinten‘ als neuen Tauchplatz verwenden“, gespeichert ohne Verknüpfung | ✅ 2026-11-20: rot, keine Vorschläge |
| T9.14 | Katalog-Platz gewählt | Name danach überschrieben | gespeichert ohne Verknüpfung und Position | ✅ 2026-11-20: rot, keine Vorschläge |
| T9.15 | früherer Tauchgang „Walensee, Quinten“ | „wal“ getippt | eigener Name über „Walchensee“. Ein eigener Name mit Katalog-Verknüpfung erscheint nur einmal. Stimmt die Eingabe mit einem eigenen Namen überein, keine „neu“-Zeile | ✅ 2026-11-20: rot (Domäne `UnimplementedError`, UI keine Vorschläge) |
| T9.16 | frühere Plätze | leeres Feld angetippt | die zuletzt benutzten eigenen Namen (höchstens 8), keine „neu“-Zeile | ✅ 2026-11-20: rot, keine Vorschläge |
| T9.17 | Tauchgang mit Katalog-Verknüpfung | nur Tiefe geändert, gespeichert | Verknüpfung und Position bleiben | ⚠️ 2026-11-20: sofort grün, weil das heute über den Namensvergleich in `toDive` schon gilt. Bleibt als Absicherung, weil T9.11 genau diesen Weg umbaut |
| T9.18 | eigener Platz mit Verknüpfung | gewählt | einmal angezeigt, Verknüpfung wird mitgespeichert | ✅ 2026-11-20: rot, keine Vorschläge |
| T9.19 | Ländercodes | übersetzt | `EG` → Ägypten, `CH` → Schweiz, `US` → Vereinigte Staaten usw.; jedes Land im mitgelieferten Katalog hat einen deutschen Namen; unbekannt → Code | ✅ 2026-11-20: rot wegen `UnimplementedError` (`countryNameDe`) |
| T9.20 | App | Einstellungen → „Open-Source-Lizenzen“ | Lizenzseite mit Eintrag „Tauchplatz-Katalog“: ODbL, OpenStreetMap, Wikidata (ADR 0006) | ✅ 2026-11-20: rot, `registerCatalogueLicence` wirft `UnimplementedError`, Eintrag in den Einstellungen fehlt |
| T9.21 (=T12.14) | Vorschlagsliste offen | Semantics-Prüfung | Touch-Ziele und Kontrast erfüllt | ✅ 2026-11-20: rot, keine Vorschläge |

Tests: `test/domain/sites/site_suggestions_test.dart`, `test/data/local/site_repository_test.dart`, `test/domain/dive/manual_dive_draft_test.dart` (T9.11), `test/features/logbook/site_field_test.dart`, `test/app/licenses_test.dart`.
Festlegungen: Eigene Namen kommen von **allen Tauchern auf dem Gerät**. Leere Eingabe zeigt nur eigene Namen. Rangfolge im Katalog: mit Position nach Entfernung, sonst besuchte Länder zuerst, dann Namensanfang vor Wortanfang, dann alphabetisch. Deutsche Ländernamen als feste Tabelle im Code (Ländernamen sind Fakten, keine neue Abhängigkeit). Position aus FIT-Dateien gibt es erst mit T5. Bis dahin wirkt T9.5 nur in der Domäne.

**Umgesetzt (Phase 50, 2026-11-20):**
- [x] Domäne: `SiteSuggester`, `normalizeSiteName`, deutsche Ländernamen (`country_names_de.dart`) → T9.1–T9.7, T9.15–T9.19 grün. Nachweis: `flutter test test/domain/sites` (17/17)
- [x] Daten: `DriftSiteRepository`, Katalog-Verknüpfung im `ManualDiveDraft` → T9.8–T9.11 grün
- [x] Oberfläche: `SiteField` mit Vorschlagsliste unter dem Feld (kein Overlay), Einstellungen → „Open-Source-Lizenzen“ mit ODbL-Hinweis → T9.12–T9.18, T9.20, T9.21 grün
- Gesamt: `flutter test` 146/146, `flutter analyze` ohne Befund, `flutter build apk --debug` ok.

## T10: Diagnose-Logs (`data/diagnostics/`, security A4, design §9)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T10.1 | Eintrag mit MAC `AA:BB:CC:DD:EE:FF` bzw. klein geschrieben | gefiltert | `••:EE:FF` | ✅ 2026-11-23: rot wegen `UnimplementedError` (`sanitizeLogEntry`) |
| T10.2 | `serial=12345678`, `serial=0x2219801234`, `serial=123` | gefiltert | `serial=••5678`, `••1234`, `••` | ✅ 2026-11-23: rot, wie T10.1 |
| T10.3 | libdivecomputer-HEXDUMP-Zeile (Kategorie `LDC`) | gefiltert (Release / Debug) | verworfen / bleibt | ✅ 2026-11-23: rot, wie T10.1 |
| T10.4 | „Unmatched device … (Annas AirPods)“ | gefiltert (Release / Debug) | verworfen / bleibt | ✅ 2026-11-23: rot, wie T10.1 |
| T10.5 | „27.8123, 33.9201“, `lat=-8.27512 lon=115.59341`; „18.4 m 47 min fw 1.2.3“ | gefiltert | Koordinaten → `[Ort entfernt]`, Tiefe/Zeit/Versionen bleiben | ✅ 2026-11-23: rot, wie T10.1 |
| T10.6 | E-Mail, `C:\Users\anna\…`, `/Users/anna/…`, `/home/anna/…` | gefiltert | `[entfernt]` | ✅ 2026-11-23: rot, wie T10.1 |
| T10.7 | Kategorie `health` bzw. `notes`; alle erlaubten | gefiltert | verworfen; erlaubte bleiben (Positivliste `BLE`, `SER`, `LDC`, `app`, `import`, `backup`, `error`) | ✅ 2026-11-23: rot, wie T10.1 |
| T10.8 | Grenze 2.000 Bytes, 100 Einträge | geschrieben | Datei ≤ Grenze, älteste weg, neuester da (Standard 5 MB) | ✅ 2026-11-23: rot wegen `UnimplementedError` (`FileDiagnosticLog.log`) |
| T10.9 | Einträge vom 1.11. und 20.11. | `prune` am 23.11. | nur der vom 20.11. bleibt (7 Tage) | ✅ 2026-11-23: rot, wie T10.8 |
| T10.10 | ein Eintrag bzw. leeres Log | Export | Kopf „DiveDown 1.0.0 (Build 42)“, System, Gerät, libdivecomputer, dann die Einträge | ✅ 2026-11-23: rot, wie T10.8 |
| T10.11 | Plugin meldet `BLE INFO connected`, ein „Unmatched device“, `LDC WARN timeout` | `connectPluginLogs` | zwei Zeilen, das fremde Gerät fehlt | ✅ 2026-11-23: rot wegen `UnimplementedError` (`connectPluginLogs`) |
| T10.12 | Absturz `StateError` mit Stack in `C:/Users/anna/…` | `recordError` | `ERROR error Bad state: boom` mit Stack, ohne „anna“ | ✅ 2026-11-23: rot wegen `UnimplementedError` (`recordError`) |
| T10.13 | 250 Zeilen bzw. leeres Log | Einstellungen → HILFE → „Diagnose-Logs teilen“ | Info-Text, Vorschau der ersten 200 Zeilen, „… 50 weitere Zeilen“, „Am besten per Mail.“, „Teilen“ teilt `DiveDown-Diagnose-JJJJ-MM-TT.txt` mit Kopf und allen Zeilen; leer: „Noch keine Einträge im Protokoll.“, „Teilen“ gesperrt | ✅ 2026-11-23: rot, Abschnitt HILFE fehlt |
| T10.14 | Tauchcomputer-Fehlerkarte bzw. „Wiederherstellen fehlgeschlagen“ | „Logs an Entwickler senden“ | öffnet „Diagnose-Logs teilen“ | ✅ 2026-11-23: rot, Knopf fehlt |
| T10.15 | `….txt`, `….divedown`, sonstige | `shareMimeType` | `text/plain`, `application/zip`, `application/octet-stream` | ✅ 2026-11-23: rot wegen `UnimplementedError`. Gefunden auf dem Handy: das Diagnose-Log wurde als ZIP angeboten |

Abgenommen am 2026-11-23. Tests: `test/data/diagnostics/log_sanitizer_test.dart` (T10.1–T10.7), `test/data/diagnostics/file_diagnostic_log_test.dart` (T10.8–T10.12), `test/features/settings/diagnostics_test.dart` (T10.13), T10.14 in `dive_computer_screen_test.dart` und `backup_test.dart`. Stubs: `DiagnosticLog`, `sanitizeLogEntry`, `FileDiagnosticLog`, `connectPluginLogs`, `recordError`, Provider `diagnosticLogProvider`, `diagnosticHeaderProvider`. Widget-Tests bekommen über `pumpTestApp` ein `MemoryDiagnosticLog`.
Festlegungen: Das Log liegt im **Cache** der App (`<cache>/logs/diagnostic.log`) und ist damit in keinem Backup. Positivliste nach **Kategorie** plus Filter für Inhalte (MAC, Seriennummer, Koordinaten, E-Mail, Pfade); HEXDUMP und fremde BLE-Geräte nur im Release verworfen, damit Debug-Builds beim Entwickeln alles zeigen. Gesundheitswerte, Namen und Notizen schreibt die App gar nicht erst ins Log (keine Kategorie dafür).
Neue Abhängigkeit (Lizenz am 2026-11-23 geprüft): `device_info_plus` 13.3.0 (BSD-3, `device_info_plus_platform_interface` 8.1.0 BSD-3, `win32_registry` 3.0.3 BSD-3) für Gerätemodell und Systemversion im Kopf.

## T11: Sichern und Wiederherstellen (`data/backup/`, security O1)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T11.1 | Logbuch mit 1 Taucher, 10 Tauchgängen (ein Taucher pro App, 2026-11-22) | Sicherung erstellt | `.divedown`-ZIP mit genau `manifest.json` und `divedown.sqlite` (SQLite-Kopf); Manifest mit Format 1, App-Version, Schema-Version, Zeit (UTC), SHA-256 der DB, Anzahl Tauchgänge | ✅ 2026-11-22: rot wegen `UnimplementedError` (`LogbookBackup.create`) |
| T11.2 | Sicherung aus T11.1 | in leere App wiederhergestellt | gleicher Taucher (Name, Startnummer 101), 10 Tauchgänge mit Nummern, Plätzen und Samples; die DB wurde vorher geschlossen | ✅ 2026-11-22: rot, wie T11.1 |
| T11.3 | Sicherung mit falscher Prüfsumme | geprüft bzw. wiederhergestellt | `corrupt`, die DB wird nicht geschlossen, aktuelle DB unverändert | ✅ 2026-11-22: rot, wie T11.1 |
| T11.4 | Sicherung mit Schema-Version > aktuell | geprüft | `newerVersion` | ✅ 2026-11-22: rot, wie T11.1 |
| T11.5 | ZIP mit Eintrag `../evil`; kein ZIP; ZIP ohne Manifest | wiederhergestellt bzw. geprüft | `invalid`, nichts außerhalb des Ordners geschrieben | ✅ 2026-11-22: rot wegen `UnimplementedError` (`create` bzw. `inspect`) |
| T11.6 | gültige Sicherung, Schreiben bricht nach einem Drittel ab (simuliert) | wiederhergestellt | `RestoreFailed`, die vorherige DB (Lena, 1 Tauchgang) ist wieder da | ✅ 2026-11-22: rot, wie T11.1 |
| T11.7 | Datei > Grenze (200 MB, im Test 1.000 Bytes) | geprüft | `tooLarge`, ohne zu entpacken | ✅ 2026-11-22: rot wegen `UnimplementedError` (`inspect`) |
| T11.8 | letzte Sicherung vor 31/29 Tagen; nie gesichert, erster Start vor 34/3 Tagen; ✕ bis morgen; ohne Tauchgänge | `backupReminderDue` | fällig / nicht / fällig / nicht / nicht / nicht | ✅ 2026-11-22: rot wegen `UnimplementedError` (`backupReminderDue`) |
| T11.9 | DB-Datei | Pfad geprüft (iOS) | `NSURLIsExcludedFromBackupKey` gesetzt (Integrationstest auf iOS bzw. Prüfung der Plattform-Methode) | ✅ 2026-11-20: rot wegen `UnimplementedError` (`BackupExclusion`, `openAppDatabase` fehlen), Testaufbau ok. Geprüft wird der Aufruf aus Dart, die Swift-Seite läuft erst auf iOS (CI/TestFlight) |
| T11.10 | DB-Datei | Android-Manifest geprüft | `dataExtractionRules` schließt den Ordner `db/` aus `cloud-backup` **und** `device-transfer` aus, `fullBackupContent` (Android 8–11, minSdk 26) aus dem Voll-Backup. Kein Kanalaufruf unter Android | ✅ 2026-11-20: rot, Manifest-Attribute und `res/xml/*.xml` fehlen bzw. `UnimplementedError` |

| T11.11 | Einstellungen | angezeigt | Abschnitt DATEN mit „Logbuch sichern“ und „Logbuch wiederherstellen“ | ✅ 2026-11-22: rot, Abschnitt fehlt |
| T11.12 | „Logbuch sichern“ | „Sicherung erstellen“ | Info- und Warntext (§5.12), Teilen-Dialog mit `DiveDown-Sicherung-….divedown`, „Sicherung erstellt“, Zeitpunkt gemerkt | ✅ 2026-11-22: rot, Eintrag fehlt |
| T11.13 | gültige Sicherung (20.12.2026, 128 Tauchgänge) | „Logbuch wiederherstellen“ | „Sicherung vom 20.12.2026 · 128 Tauchgänge“, Ersetzen-Hinweis, „Wiederherstellen“ → „Wiederhergestellt“; „Abbrechen“ bzw. kein Dateiwahl ändert nichts | ✅ 2026-11-22: rot, Eintrag fehlt |
| T11.14 | ungültig / beschädigt / neuere Version / über 200 MB / Ersetzen schlägt fehl | wiederherstellen | die Texte aus §5.12, ersetzt wird nur im letzten Fall versucht | ✅ 2026-11-22: rot, Eintrag fehlt |
| T11.15 | nie gesichert, erster Start vor 40 Tagen; Sicherung vor 34 Tagen; Sicherung heute | Logbuch | „Noch keine Sicherung.“ + „Jetzt sichern“, ✕ blendet 7 Tage aus; „Letzte Sicherung vor 34 Tagen.“, „Jetzt sichern“ öffnet Sichern; keine Karte | ✅ 2026-11-22: rot, Karte fehlt bzw. `UnimplementedError` (`setLastBackupAt`) |
| T11.16 | geteilte Sicherung; Name `../../evil.divedown`; App-Start | `prepareShareFile`, `clearShareFolder` | Datei bleibt in `<cache>/share/`, bis zum nächsten Teilen oder App-Start; nur der Dateiname zählt | ✅ 2026-11-22: rot wegen `UnimplementedError`. Gefunden auf dem Handy: die Datei wurde gelöscht, sobald der Teilen-Dialog zurückkehrte, Drive oder Gmail lesen sie aber evtl. erst danach |

Abgenommen am 2026-11-22. Tests T11.1–T11.8: `test/data/backup/logbook_backup_test.dart` (echte DB-Dateien in einem Temp-Ordner), T11.11–T11.15: `test/features/settings/backup_test.dart`. Stubs: `LogbookBackup`, `backupReminderDue`, `BackupActions`, Einstellungen `lastBackupAt`, `backupBaseline`, `backupReminderSnoozedUntil`, Provider `backupActionsProvider`, `shareFileProvider`, `backupFilePickerProvider`. T23.6 prüft „sichern“ nicht mehr (kam mit T11).
Neue Abhängigkeiten (Lizenzen am 2026-11-22 geprüft): `archive` 4.7.1 (MIT, dazu `posix` 6.5.4 MIT), `crypto` 3.0.6 (BSD-3, war schon transitiv), `share_plus` 13.3.1 (BSD-3, `share_plus_platform_interface` 7.2.0 BSD-3; `mime`, `file`, `cross_file` BSD-3 schon vorhanden).
Tests T11.9/T11.10: `test/data/platform/backup_exclusion_test.dart`, `test/app/startup_test.dart`. Die DB liegt in einem **eigenen Ordner** `db/`, damit auch die `-wal`/`-journal`-Dateien vom Ausschluss erfasst sind. Der Ausschluss wird bei jedem Start erneut gesetzt.

## T12: UI-Zustände (Widget-Tests, `ui-spec.md`)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T12.1 | keine Tauchgänge | Logbuch | Leerzustand mit „Importieren“ und „Manuell eintragen“ | ✅ 2026-11-20: rot, Leerzustand fehlt (Text nicht gefunden) |
| T12.2 | Tauchgang ohne Tauchplatz | Logbuch-Zeile | „Ohne Tauchplatz“ | ✅ 2026-11-20: rot, Liste fehlt (Text nicht gefunden) |
| T12.3 | Tauchgang #42 | Logbuch-Zeile | Semantics-Label beginnt mit „Tauchgang 42“ | ✅ 2026-11-20: rot, Liste fehlt (`#42` nicht gefunden) |
| T12.4 | Bluetooth aus | Gerätesuche | Text „Bluetooth ist ausgeschaltet.“ + Knopf || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.5 | Berechtigung dauerhaft verweigert | Gerätesuche | „Einstellungen öffnen“ || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.6 | 30 s ohne Fund | Gerätesuche | Checkliste + „Erneut suchen“ || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.7 | Suunto Ocean gefunden | Gerätesuche | ausgegraut + Link zur FIT-Anleitung || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.8 | `SerialMismatch` | Gerätesuche | Warn-Dialog, Primärknopf „Abbrechen“ || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.9 | PIN angefordert von „EON Core ••3F7A“ | Dialog | Gerätename sichtbar. Nach 60 s „Zeit abgelaufen“. || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.10 | Vorschau mit 1 Duplikat | Vorschau | Duplikat nicht ausgewählt, Knopf „2 Tauchgänge importieren“ || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.11 | nichts ausgewählt | Vorschau | Knopf deaktiviert „Nichts ausgewählt“ || ✅ 2026-11-20: rot, `DiveComputerScreen` wirft `UnimplementedError` |
| T12.12 | Detail ohne Druck | Detail | SAC „—“ + Info-Text | ✅ 2026-11-20: rot, `DiveDetailScreen` wirft `UnimplementedError` |
| T12.13 | Textskalierung 200 % | Logbuch, Detail | kein Overflow (`tester.takeException() == null`) | ✅ 2026-11-20: rot, Inhalt fehlt (Liste, Detail, Formular). Der Test verlangt vorher sichtbaren Inhalt, damit er nicht leer grün wird |
| T12.14 | alle Bildschirme | Semantics-Prüfung | jedes tippbare Element ≥ 48 dp (`androidTapTargetGuideline`, `iOSTapTargetGuideline`, `textContrastGuideline`) | ✅ 2026-11-20: rot, Inhalt fehlt, wie T12.13. Abgedeckt: Logbuch (leer und Liste), Detail, Formular. Import-Bildschirme folgen mit dem Import. **Import (Quelle, Geräteliste, Vorschau):** ✅ 2026-11-20 rot, Karte „Tauchcomputer“ fehlt |
| T12.15 | Manuelles Formular, Tiefe 400 | Speichern | Fehler „Tiefe muss zwischen 0 und 350 m liegen.“, Fokus springt hin | ✅ 2026-11-20: rot, Formular fehlt (kein FAB) |

| T12.16 | Importieren-Tab, Android | angezeigt | „Importieren für: Anna“, Karten „Tauchcomputer · Per Bluetooth übertragen“ und „FIT-Datei“, **kein** Apple Health. Tippen auf „Tauchcomputer“ öffnet die Suche | ✅ 2026-11-20: rot, Text nicht gefunden (Tab ist leer) |
| T12.17 | Bluetooth bereit | Gerätesuche geöffnet | Suche startet von selbst, „Suche nach Tauchcomputern …“, Koppel-Hinweis EON Core, „Stopp“ beendet die Suche | ✅ 2026-11-20: rot, `UnimplementedError` (`DiveComputerScreen`) |
| T12.18 | Übertragung läuft, 2 Tauchgänge da, Fortschritt 100/400 | angezeigt, dann „Abbrechen“ | „2 neue Tauchgänge gefunden …“, Balken 25 %, Hinweis „Halte den Tauchcomputer in der Nähe …“, Bildschirm bleibt an. Nach Abbruch „Übertragung abgebrochen.“, Vorschau mit beiden, Bildschirm wieder frei | ✅ 2026-11-20: rot, wie T12.17 |
| T12.19 | Download ohne neue Tauchgänge | beendet | „Alles auf dem neuesten Stand. …“, „Fertig“ führt zurück zu „Importieren“ | ✅ 2026-11-20: rot, wie T12.17 |
| T12.20 | Verbindung bricht nach 2 Tauchgängen ab | angezeigt | „Die Verbindung wurde unterbrochen.“, „2 Tauchgänge wurden übertragen.“, „Übertragene prüfen“ (→ Vorschau), „Erneut verbinden“ | ✅ 2026-11-20: rot, wie T12.17 |
| T12.21 | Vorschau mit 3 neuen Tauchgängen | „3 Tauchgänge importieren“ | zurück im Logbuch, Snackbar „3 Tauchgänge importiert“, 3 Tauchgänge gespeichert, Gerät mit Seriennummer und neuestem Fingerprint | ✅ 2026-11-20: rot, wie T12.17 |
| T12.22 | Berechtigung noch nicht erteilt | Gerätesuche | Vorab-Erklärung, erst „Weiter“ öffnet den System-Dialog, danach startet die Suche | ✅ 2026-11-20: rot, wie T12.17 |
| T12.23 | EON Core schon bekannt | gefunden | Kennzeichnung „Bekannt“ | ✅ 2026-11-20: rot, wie T12.17 |
| T12.24 | unerwarteter Fehler `download_crashed` | Übertragung | Fehlerkarte mit „Erneut versuchen“ und dem Code | ✅ 2026-11-20: rot, wie T12.17 |
| T12.25 | Tauchgang exakt schon im Logbuch | Vorschau | „Bereits im Logbuch“, Checkbox nicht bedienbar, zählt nicht mit | ✅ 2026-11-20: rot, wie T12.17 |
| T12.26 | Import gespeichert, zurück im Logbuch | Tab „Importieren“ | Quellenwahl, nicht die alte Vorschau | ✅ 2026-11-20: rot, Ort blieb `/import/divecomputer`. Gefunden auf dem Handy |
| T12.27 | Tauchcomputer-Ablauf offen | angezeigt | keine Tab-Leiste (ein Tab-Wechsel würde die Übertragung abbrechen) | ✅ 2026-11-20: rot, `NavigationBar` sichtbar |
| T12.28 | Importieren-Tab | „So exportierst du aus der Suunto-App“ | Anleitung mit den 3 Schritten aus §5.8 | ✅ 2026-11-20: rot, Link fehlt |
| T12.29 | Datei-Dialog | ohne Datei geschlossen | bleibt auf „Importieren“, nichts geparst | ✅ 2026-11-20: rot, Dialog nicht geöffnet (Karte zeigt „Kommt bald“) |
| T12.30 | Parser arbeitet | FIT-Bildschirm | „Datei wird gelesen …“, danach weg | ✅ 2026-11-20: rot, kein Wechsel nach `/import/fit` |
| T12.31 | FIT-Datei mit 1 Tauchgang | Vorschau, dann importieren | „Aus Datei: Tauchgang.fit“, „Importieren für: Anna“, gespeichert mit `source=fit`, ohne Tauchcomputer, Snackbar, Logbuch | ✅ 2026-11-20: rot, wie T12.30 |
| T12.32 | gleiche Datei schon importiert | Vorschau | „Bereits im Logbuch“, „Nichts ausgewählt“ | ✅ 2026-11-20: rot, wie T12.30 |
| T12.33 | zu groß / keine FIT / kaputt / unlesbar / kein Tauchgang / Zeitüberschreitung | FIT-Bildschirm | Text aus §5.8 mit Dateiname, nichts gespeichert. Zu groß schon im Dialog: Parser wird nicht aufgerufen | ✅ 2026-11-20: rot, wie T12.30 |
| T12.34 | App im Logbuch | Datei aus anderer App geteilt | öffnet direkt die FIT-Vorschau (§2) | ✅ 2026-11-20: rot, bleibt auf `/logbook` |

Tests: `test/features/logbook/` (Liste, Detail, Formular). In diesem Paket nur die Logbuch-Zeilen T12.1–T12.3 und T12.12–T12.15. T12.4–T12.11 und T12.16–T12.25 (Import) liegen in `test/features/import/dive_computer_screen_test.dart`, mit Fakes für Plugin, Berechtigungen und Bildschirm (`test/support/fake_dive_computer.dart`).

## T13: Katalog-Skript (`tool/build_site_catalogue.py`, ADR 0006). Kann sofort auf dem Laptop umgesetzt werden.
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T13.1 | Einträge der Quellen `osm`, `ukho`, `njdep`, `wikidata` | gefiltert | nur `osm`, `wikidata` (und `curated`, `research`) bleiben | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.2 | Eintrag ohne Name, oder Lat > 90, oder Lon > 180 | gefiltert | entfernt | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.3 | Name mit Mojibake „ZÃ¼richsee“ | bereinigt | „Zürichsee“ | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.4 | Name mit U+FFFD | bereinigt | Eintrag entfernt und im Bericht gezählt | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.5 | Name mit führenden bzw. doppelten Leerzeichen, > 120 Zeichen | bereinigt | getrimmt, Leerzeichen zusammengefasst, auf 120 gekürzt | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.6 | zwei Einträge mit gleichem Namen und Koordinaten < 50 m auseinander | dedupliziert | einer bleibt (Priorität: curated > research > osm > wikidata) | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.7 | Ausgabe | geschrieben | nur Felder `id, name, region, country_code, lat, lon, max_depth_m, types`. Koordinaten auf 5 Nachkommastellen. Sortiert nach Land, Name. | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.8 | gleiche Eingabe zweimal | gebaut | **byte-identische** `.json.gz` (gzip `mtime=0`) | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |
| T13.9 | Ausgabe | Metadaten | `notice` mit ODbL-Hinweis und Quellenliste, `source_commit`, `generated_at` aus der Eingabe | ✅ 2026-11-18: rot wegen `NotImplementedError` (Funktion fehlt), Testaufbau ok |

## T14: Plugin-Härtung (Phase 50, Kotlin/Swift, security A4/A5)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T14.1 | Release-Build | Download-Session erstellt | `dc_context_set_loglevel(…, DC_LOGLEVEL_WARNING)`, im Debug-Build `ALL` | ohne eigenen Test (C-Code, hier nicht testbar); abgesichert durch T10.3, geprüft am Handy über das Diagnose-Log |
| T14.2 | Release-Build bzw. Debug-Build | `NativeLogger.d/i/w/e` | nichts nach logcat bzw. alles (JUnit `NativeLoggerTest` mit ersetzbarem logcat-Ziel) | ✅ 2026-11-23: rot, im Release kamen alle vier Zeilen in logcat an |
| T14.3 | BLE-Zugangscode gespeichert / unbekanntes Gerät / alter Klartext-Eintrag / unlesbarer Eintrag (anderes Handy) | `AccessCodeStore.set/get` | verschlüsselt gespeichert und zurückgelesen / `null` / einmal übernommen, alter Eintrag gelöscht / verworfen, PIN wird neu abgefragt (JUnit `AccessCodeStoreTest` mit Fake-Speicher und Fake-Verschlüsselung) | ✅ 2026-11-23: rot wegen `NotImplementedError` (`AccessCodeStore`) |
| T14.3b | `data_extraction_rules.xml`, `backup_rules.xml` | geprüft | `ble_access_codes.xml` und `ble_access_codes_v2.xml` aus Cloud-Backup, Geräte-Transfer und Voll-Backup ausgeschlossen | ✅ 2026-11-23: rot, Ausschluss fehlt |
| T14.4 | Beispiel-Manifeste | `checkAndroidManifest` | M1 kein `INTERNET`; M2 Standort und alte Bluetooth-Rechte nur mit `maxSdkVersion` ≤ 30; M3 `BLUETOOTH_SCAN` mit `neverForLocation`; M4 nie Hintergrund-Standort, Kamera, Kontakte, Mikrofon, Speicher; M5 Backup-Regeln gesetzt | ✅ 2026-11-23: rot wegen `UnimplementedError` (`checkAndroidManifest`) |

Abgenommen am 2026-11-23. Tests T14: `packages/libdivecomputer_plugin/android/src/test/.../AccessCodeStoreTest.kt`, `NativeLoggerTest.kt`, `test/app/startup_test.dart` (T14.3b), `test/tool/android_manifest_policy_test.dart` (T14.4). Stubs: `AccessCodeStore`, `KeyValueStore`, `SecretCipher`, `checkAndroidManifest`.
Ansatz T14.3 **ohne neue Abhängigkeit**: Android verschlüsselt mit AES-GCM, der Schlüssel liegt im Android Keystore (verlässt das Gerät nie, ist in keinem Backup); die Werte stehen in `ble_access_codes_v2` und alte Klartext-Werte werden beim ersten Lesen übernommen. iOS: Keychain mit `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` statt `UserDefaults`, Übernahme alter Werte genauso; dafür gibt es hier keinen Test (Swift im Plugin, nur über den CI-Build geprüft). `flutter_secure_storage` wird damit nicht gebraucht.
Ansatz T14.4: Die CI erzeugt im Job `android` das zusammengeführte Release-Manifest (`./gradlew :app:processReleaseMainManifest`, ohne ganzen Release-Build) und prüft es mit `dart run tool/check_android_manifest.dart`.

## T15: Logbuch (ui-spec §5.1–5.4, KW 48)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T15.1 | SI-Werte | formatiert (metrisch) | `18,4 m` · `47 min` · `21 °C` · `200 bar` · `12 l` · `18,0 l/min` · Gas `Luft` / `EAN32` / `Tx 21/35` | ✅ 2026-11-20: rot wegen `UnimplementedError` (`UnitFormatter` fehlt) |
| T15.2 | Tauchgänge am 20.10., 02.11. und 14.11.2026, ein zweiter Taucher mit eigenem Tauchgang | Logbuch | Überschriften „November 2026“, „Oktober 2026“, neuester oben. Nur Tauchgänge des aktiven Tauchers | ✅ 2026-11-20: rot, Liste fehlt |
| T15.3 | #42, SS Thistlegorm, 14.11.2026, 18,4 m, 47 min, vom Tauchcomputer | Logbuch-Zeile | sichtbar `#42`, Platz, `18,4 m`, `14.11.2026`, `47 min`. Ein Semantics-Element „Tauchgang 42, SS Thistlegorm, 14. November, 18,4 Meter, 47 Minuten, vom Tauchcomputer“ | ✅ 2026-11-20: rot, Liste fehlt |
| T15.4 | Liste | Zeile angetippt | Detail des Tauchgangs | ✅ 2026-11-20: rot, Liste fehlt |
| T15.5 | wie T15.3, dazu Ø 10 m, 21 °C, 12 l 200 → 50 bar EAN32, Salzwasser | Detail | `#42`, Platz, Datum, `10:42`, Taucher. `18,4 m` · `47 min` · `10,0 m` · `21 °C` · `200 → 50 bar` · `19,1 l/min` · `EAN32` · `Salzwasser` | ✅ 2026-11-20: rot, `DiveDetailScreen` wirft `UnimplementedError` |
| T15.6 | ohne Tauchplatz | Detail | Link „Tauchplatz hinzufügen“ öffnet das Bearbeiten-Formular | ✅ 2026-11-20: rot, wie T15.5 |
| T15.7 | Druck, aber keine Flaschengröße | Detail | SAC „—“, Link „Flaschengröße eintragen“ öffnet das Formular | ✅ 2026-11-20: rot, wie T15.5 |
| T15.8 | keine Samples | Detail | Hinweis „Geschätztes Profil“. Mit Samples kein Hinweis | ✅ 2026-11-20: rot, wie T15.5 |
| T15.9 | Detail | Menü → „Löschen“ → bestätigt | Dialog „Tauchgang löschen?“, danach Logbuch ohne Eintrag, `findById` = null. „Rückgängig“ in der Snackbar stellt ihn wieder her | ✅ 2026-11-20: rot, wie T15.5 |
| T15.10 | Löschdialog | „Abbrechen“ | Detail bleibt, Tauchgang da | ✅ 2026-11-20: rot, wie T15.5 |
| T15.11 | Taucher mit #1–#5 | FAB „Manuell eintragen“ | Formular, „Nr.“ = `6`, Datum und Startzeit = jetzt. Zahlenfelder mit Ziffern-Tastatur | ✅ 2026-11-20: rot, kein FAB |
| T15.12 | leeres Formular | „Speichern“ | 2 × „Bitte ausfüllen.“ (Dauer, max. Tiefe), Fokus auf „Dauer“, nichts gespeichert | ✅ 2026-11-20: rot, kein FAB |
| T15.13 | Startdruck 200, Enddruck 210 | „Speichern“ | „Der Enddruck muss kleiner als der Startdruck sein.“, Fokus auf „Enddruck“ | ✅ 2026-11-20: rot, kein FAB |
| T15.14 | gültige Eingabe „47“, „18,4“, 12 l, 200/50 bar | „Speichern“ | zurück im Logbuch mit `#6`. DB: `manual`, 2.820 s, 18,4 m, Flasche gespeichert | ✅ 2026-11-20: rot, kein FAB |
| T15.15 | importierter Tauchgang mit 48 Samples | bearbeitet, Tiefe 19,5 | Detail zeigt `19,5 m`, Samples und Quelle bleiben | ✅ 2026-11-20: rot, `ManualDiveScreen` wirft `UnimplementedError` |
| T15.16 | Formular mit bzw. ohne Änderung | Zurück | mit: „Änderungen verwerfen?“, „Weiter bearbeiten“ bleibt, „Verwerfen“ speichert nichts. Ohne: kein Dialog | ✅ 2026-11-20: rot, kein FAB |
| T15.17 | #1–#5 | Nr. 3 vergeben, gespeichert | gespeichert, Snackbar „Die Nummer 3 gibt es schon. Der Tauchgang ist trotzdem gespeichert.“ | ✅ 2026-11-20: rot, kein FAB |
| T15.18 | Formular-Entwurf | geprüft | Pflicht: Dauer, max. Tiefe. Grenzen inklusiv wie G1: Tiefe 0–350 m, Ø ≤ max., Dauer 1–1.440 min, −5 bis 45 °C, 0–400 bar, Ende < Start, Flasche über 0 bis 30 l, O₂ 1–100 %, Start nicht in der Zukunft, Nr. leer oder ganze Zahl ≥ 1. Komma und Punkt erlaubt. Fehler in Bildschirm-Reihenfolge | ✅ 2026-11-20: rot wegen `UnimplementedError` (`ManualDiveDraft.validate`) |
| T15.19 | Entwurf | in `Dive` übersetzt | neu: `manual`, SI, leere Felder null, keine leere Flasche. Bearbeiten: Samples, Ereignisse, Quelle, 2. Flasche und Katalog-Daten bleiben. **Unveränderte Felder behalten den genauen Wert** (2.827 s bleibt 2.827 s, nicht 2.820). Geleerte Felder werden null | ✅ 2026-11-20: rot wegen `UnimplementedError` (`fromDive`, `toDive`) |
| T15.20 | kein Taucher | App-Start | „Willkommen bei DiveDown“ ohne Navigationsleiste. Name leer oder nur Leerzeichen → „Los geht’s“ deaktiviert, „Bitte gib einen Namen ein.“ | ✅ 2026-11-20: rot, Start in `/logbook`, `WelcomeScreen` fehlt |
| T15.21 | Name „ Anna “ | „Los geht’s“ | Taucher „Anna“ angelegt und aktiv, leeres Logbuch | ✅ 2026-11-20: rot, `WelcomeScreen` fehlt |
| T15.22 | aktiver Taucher mit #42 | App-Start | Logbuch mit `#42`, kein Willkommen | ⚠️ 2026-11-20: zuerst sofort grün, weil die App ohnehin im Logbuch startet. Um `#42` verschärft, jetzt rot: Liste fehlt |
| T15.23 | Taucher mit `first_dive_number` 101 / #1–#5 / #7 und #8, #8 gelöscht | `nextNumber` | 101 / 6 (gleich der Nummer beim Speichern) / 8, pro Taucher | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T15.24 | Anna, Ben | `DiverRepository.list` | in Anlage-Reihenfolge | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T15.25 | leere DB | aktiven Taucher setzen | zuerst null, dann in `app_meta` (`active_diver_id`) gespeichert | ✅ 2026-11-20: rot wegen `UnimplementedError` |

Tests: `test/domain/units/`, `test/domain/dive/manual_dive_draft_test.dart`, `test/data/local/logbook_queries_test.dart`, `test/features/logbook/`, `test/features/onboarding/`. Gemeinsamer Aufbau: `test/support/test_app.dart` (In-Memory-DB, aktiver Taucher).
Bewusst **nicht** in diesem Paket: Tauchplatz-Vorschläge (T9, bis dahin Freitext), Taucher-Wechsel über den Avatar, Einheiten und Farbe beim ersten Start, Sparkline und Profil-Diagramm (KW 49), Sicherungs-Erinnerung (T11.8), Schnellscroll ab 500 Einträgen, Hervorhebung nach Import.

## T16: App-Start und Datenbankdatei
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T16.1 | leerer Application-Support-Ordner | DB geöffnet, beschrieben, geschlossen, erneut geöffnet | Datei `<Support>/db/divedown.sqlite`, sonst nichts daneben. Daten bleiben | ✅ 2026-11-20: rot wegen `UnimplementedError` (`openAppDatabase`) |
| T16.2 | Backup-Ausschluss schlägt fehl | DB geöffnet | Logbuch öffnet trotzdem (offline-first geht vor) | ✅ 2026-11-20: rot wegen `UnimplementedError` |
| T16.3 | Katalog-Version „V1“ + Zeilenumbruch in den Assets | App-Start, danach gleiche Version | geladen (Version getrimmt), beim 2. Mal wird die `.json.gz` nicht gelesen. Die echten Assets sind in `pubspec.yaml` eingetragen und liefern über 5.000 Plätze | ✅ 2026-11-20: rot wegen `UnimplementedError` (`loadBundledCatalogue`) |
| T16.4 | Öffnen schlägt einmal fehl | App-Start | Fehlerkarte mit Icon, „Das Logbuch konnte nicht geöffnet werden.“ und „Erneut versuchen“. Der zweite Versuch öffnet die App. Kein Overflow bei 200 % | ✅ 2026-11-20: rot wegen `UnimplementedError` (`AppStartupGate`) |

Tests: `test/app/startup_test.dart`, `test/app/startup_gate_test.dart`. „Logs an Entwickler senden“ auf der Fehlerkarte kommt mit T10.

**Umgesetzt (Phase 50, 2026-11-20), Logbuch-Paket T7 (Ø-SAC), T11.9, T11.10, T12 (Logbuch-Zeilen), T15, T16:**
- [x] Domäne: `UnitFormatter`, `SacCalculator.average`, `ManualDiveDraft` → T7.1, T7.2, T7.4, T7.5, T7.7, T7.8, T15.1, T15.18, T15.19 grün. Nachweis: `flutter test test/domain` (33/33)
- [x] Daten und App-Start: `openAppDatabase`, `BackupExclusion` (iOS über `AppDelegate.swift`), Android-Regeln in `res/xml/`, `loadBundledCatalogue`, `nextNumber`, `DiverRepository.list`, `DriftAppSettings` → T11.9, T11.10, T15.23–T15.25, T16.1–T16.3 grün. Nachweis: `flutter test test/data test/app/startup_test.dart` (25/25)
- [x] Oberfläche: Willkommen, Logbuch, Detail, Formular, `AppStartupGate`, Texte in `app_de.arb` → T12.1–T12.3, T12.12–T12.15, T15.2–T15.17, T15.20–T15.22, T16.4 grün
- Gesamt: `flutter test` 111/111, `flutter analyze` ohne Befund, `flutter build apk --debug` ok, Backup-Attribute im zusammengeführten Manifest geprüft.
- Zwei Testaufbauten korrigiert, ohne die Aussage zu ändern: T0 „starts in the logbook“ sucht die Tab-Namen jetzt in der `NavigationBar`, weil der Leerzustand einen zweiten Knopf „Importieren“ hat. T12.13 (Liste) prüft die erste Zeile `#43` mit dem langen Namen, weil `#42` bei 200 % unterhalb des Bildschirms liegt.
- Noch nicht geprüft: iOS-Seite von T11.9 (kein Mac, kommt mit der CI-Pipeline), Bedienung auf einem echten Handy.

## T19: CI-Richtlinie (`tool/workflow_policy.dart`, security G6/A3, ADR 0005)
Prüft jede Datei unter `.github/workflows/`. Regeln W1–W9 stehen im Dateikopf von `tool/workflow_policy.dart`.
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T19.1 | Workflow hält alle Regeln ein | geprüft | keine Verstöße | ✅ 2026-11-20: rot wegen `UnimplementedError` (`checkWorkflow`) |
| T19.2 | `uses: actions/checkout@v4` bzw. kurzer SHA; lokale Action `./…` | geprüft | W1; lokale Action erlaubt | ✅ 2026-11-20: rot, wie T19.1 |
| T19.3 | `pull_request_target` bzw. `workflow_run` | geprüft | W2 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.4 | `permissions:` fehlt, `write-all` oben oder am Job | geprüft | W3 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.5 | `secrets.*` in Job ohne `environment: release`; `secrets.GITHUB_TOKEN` | geprüft | W4; `GITHUB_TOKEN` erlaubt | ✅ 2026-11-20: rot, wie T19.1 |
| T19.6 | Secret in einem Workflow mit `pull_request` | geprüft | W4, auch mit Environment | ✅ 2026-11-20: rot, wie T19.1 |
| T19.7 | Release-Job ohne `if:`, ohne Ref- oder ohne Repo-Bedingung | geprüft | W5 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.8 | `actions/checkout` ohne `persist-credentials: false` | geprüft | W6 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.9 | `${{ github.event.… }}` bzw. `${{ github.head_ref }}` in `run:`; dasselbe über `env:` | geprüft | W7 je Fundstelle; über `env:` erlaubt | ✅ 2026-11-20: rot, wie T19.1 |
| T19.10 | `git clone --branch 3.47.0 …flutter.git` bzw. `flutter-version: '3.47.0'` | geprüft | W8 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.11 | Job ohne `timeout-minutes` | geprüft | W9 | ✅ 2026-11-20: rot, wie T19.1 |
| T19.12 | Repo | geprüft | `.github/flutter-version.txt` = 3.47.0. `ci.yml` (Push und PR, ohne Secrets, Job `ios` auf macOS nur `main` oder manuell) und `ios-release.yml` (Tags `v*`, manuell, monatlich, nie PR; Jobs mit Secrets nur in `release`) existieren und halten W1–W9 ein | ✅ 2026-11-20: rot, Dateien fehlen |

Tests: `test/tool/workflow_policy_test.dart`. Neue Dev-Abhängigkeit (Lizenz am 2026-11-20 geprüft): `yaml` 3.1.4 (MIT; `source_span`, `string_scanner`, `term_glyph`, `collection`, `path` BSD-3), bisher schon transitiv.

## T20: iOS-Konfiguration und Swift-Seite (security §4, A2, A3, O1)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T20.1 | `Info.plist` | geprüft | I1: `NSBluetoothAlwaysUsageDescription` auf Deutsch, nirgends „Submersion“ | sofort grün (sichert den Stand aus T12) |
| T20.2 | `Info.plist` | geprüft | I2: kein `NSLocation*`, Kamera, Kontakte, Mikrofon | sofort grün (sichert den Stand) |
| T20.3 | `Info.plist` | geprüft | I3: genau ein importierter Typ mit Endung `.fit`, konform zu `public.data` | ✅ 2026-11-20: rot, `UTImportedTypeDeclarations` fehlt |
| T20.4 | `Info.plist` | geprüft | I3: Dokumenttyp für diesen Typ, Rolle `Viewer`, Rang `Alternate` | ✅ 2026-11-20: rot, wie T20.3 |
| T20.5 | `Info.plist` | geprüft | I3: `LSSupportsOpeningDocumentsInPlace` = false (Kopie nach `Inbox/`), `UIFileSharingEnabled` nicht an | ✅ 2026-11-20: rot, Schlüssel fehlt |
| T20.6 | `Info.plist` | geprüft | I4: `ITSAppUsesNonExemptEncryption` = false | ✅ 2026-11-20: rot, Schlüssel fehlt |
| T20.7 | `ios/Podfile` | geprüft | I5: iOS 15.0, nur `PERMISSION_BLUETOOTH=1`; `Podfile.lock` eingecheckt (G6) | ✅ 2026-11-20: rot, Podfile fehlt. `Podfile.lock` entsteht beim ersten `pod install` in der CI |
| T20.8 | Xcode-Projekt, Podfile, Podspec | geprüft | I6: überall iOS 15.0 | ✅ 2026-11-20: rot, Podfile fehlt |
| T20.9 | Datei in `Documents/Inbox` | `SharedFileInbox.acceptedPath` | Pfad wird angenommen | rot erwartet (Stub gibt `nil`), in der CI nicht rot gesehen (siehe unten); grün seit Lauf 44950959040 |
| T20.10 | Datei außerhalb, `Inbox/../x.fit`, Symlink nach außen, Nachbarordner `InboxEvil` | `acceptedPath` | `nil` | im Stub schon `nil`, gilt erst mit T20.9 als Nachweis |
| T20.11 | `https://…`, Ordner, fehlende Datei | `acceptedPath` | `nil` | wie T20.10 |
| T20.12 | iOS-Simulator | `openAppDatabase`, dann `isExcludedFromBackup` | Ordner `db/` trägt `NSURLIsExcludedFromBackupKey` (Swift-Seite von T11.9) | rot erwartet (`isExcludedFromBackup` fehlt in `AppDelegate.swift`), in der CI nicht rot gesehen (siehe unten); grün seit Lauf 44950959040 |

Tests: `test/ios/ios_config_test.dart` (PC), `ios/RunnerTests/RunnerTests.swift` (XCTest, `xcodebuild test` in der CI), `integration_test/ios_platform_test.dart` (iOS-Simulator in der CI, auf Android übersprungen). Neue Dev-Abhängigkeit (Lizenz am 2026-11-20 geprüft): `xml` 7.0.1 (MIT, dazu `petitparser` 7.0.2 MIT, `meta` BSD-3), bisher schon transitiv über `file_picker`.
Stub: `ios/Runner/SharedFileInbox.swift` (im Runner-Target eingetragen), gibt immer `nil`.
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T20.13 | iOS meldet `{name, path}` für eine Kopie in `Documents/Inbox` bzw. einen Pfad außerhalb | `ChannelSharedFiles.incoming` | über `readSharedFile`: Bytes gelesen, Name nur angezeigt, Kopie gelöscht; außerhalb `unreadable`, Datei bleibt unberührt | ✅ 2026-11-20: rot, `{path}` wird als Fehler gelesen (`PickFailed` statt `Picked`). Der Fall „außerhalb“ ist schon grün. Ergänzt bei der Umsetzung, abgenommen am 2026-11-21 |

Test: `test/data/platform/share_channel_test.dart`.

**Umgesetzt (Phase 50, 2026-11-21), T20.13:**
- [x] `ChannelSharedFiles` liest `{name, path}` über `readSharedFile`, nur innerhalb von `inboxDirs` (ohne Ordner wird jeder Pfad abgelehnt). Der Name kommt von der Plattform und wird nur angezeigt. `sharedFilesProvider` gibt `Documents/Inbox` mit → T20.13 grün.
- Gesamt: `flutter test` 303/304 (rot nur T20.7 `Podfile.lock`, kommt aus der CI), `flutter analyze` ohne Befund, Debug-APK baut. Auf Android unverändert: dort kommen weiter Bytes, nie Pfade.

**Umgesetzt (Phase 50, 2026-11-20), iOS-Pipeline T19, T20.1–T20.12:**
- [x] `checkWorkflow` (W1–W9) → T19.1–T19.11 grün.
- [x] `.github/flutter-version.txt`, `.github/workflows/ci.yml`, `.github/workflows/ios-release.yml`, Hilfsskripte `tool/ci/` (Flutter per `git clone` des Tags, Xcode 26 wählen, Simulator starten) → T19.12 grün.
  - `ci.yml`: Job `checks` (gitleaks 8.30.1 mit SHA-256-Prüfung, Format, analyze, `flutter test`, Katalog-Skripttests), `android` (Debug-APK, signiert wird nur am PC), `ios` (Gerätebuild ohne Signatur, Integrationstests und XCTest auf dem Simulator, `Podfile.lock` als Artefakt). `ios` läuft auf `main`, manuell und auf Branches `ci/*` (nur der Projektinhaber kann sie pushen; nötig, damit Pipeline-Änderungen vor `main` auf macOS laufen).
  - `ios-release.yml`: ein Job in `release`, temporärer Schlüsselbund, p12 und Profil aus den Environment-Secrets, Team und Profilname aus dem Profil, `flutter build ipa` mit manueller Signierung, Upload mit `xcrun altool` über den API-Schlüssel, Aufräumen mit `if: always()`. Build-Nummer = `git rev-list --count HEAD`, der Git-SHA geht als `GIT_SHA` per `--dart-define` in die App (E5).
  - Actions per Commit-SHA (Lizenzen am 2026-11-20 geprüft, gebündelte Abhängigkeiten laut `.licenses`): `actions/checkout` v7.0.1 `3d3c42e` (MIT; gebündelt MIT, ISC, Apache-2.0), `actions/upload-artifact` v7.0.2 `cf430e0` (MIT; gebündelt MIT, BlueOak-1.0.0). gitleaks 8.30.1 (MIT) als Programmdatei. Kein fastlane, kein Ruby, kein `actions/cache` (Cache-Poisoning im Release-Job).
- [x] `ios/Podfile` (iOS 15.0, nur `PERMISSION_BLUETOOTH=1`, CocoaPods-Statistik aus), Pods-Includes in `Debug.xcconfig`/`Release.xcconfig`, manuelle Signierung für Release über `DIVEDOWN_TEAM_ID`/`DIVEDOWN_PROFILE_NAME` → T20.7 (Podfile), T20.8 grün.
- [x] `Info.plist`: importierter Typ `com.garmin.fit` (Endung `fit`), Dokumenttyp „FIT-Datei“ (`Viewer`, `Alternate`), `LSSupportsOpeningDocumentsInPlace` = false, `ITSAppUsesNonExemptEncryption` = false → T20.3–T20.6 grün.
- [x] Swift: `SharedFileInbox.acceptedPath`, `SharedFileReceiver` (über `registrar.addSceneDelegate`, also ohne Eingriff in den `FlutterSceneDelegate`), `isExcludedFromBackup` im Backup-Kanal → T20.9–T20.12, **erst in der CI geprüft**.
- Gesamt am PC: `flutter test` 301/302 (rot: T20.7 `Podfile.lock`, entsteht beim ersten `pod install` in der CI), `flutter analyze` ohne Befund, Debug-APK baut.
- Ungeprüft ohne Mac: ob Swift und das Podfile bauen, ob `com.garmin.fit` die Dateien aus der Suunto-App trifft, ob ein Kaltstart über „Öffnen in“ die Datei an `SharedFileReceiver` liefert (Scene-Verbindung vor der Plugin-Registrierung), ob `altool --upload-app` mit Xcode 26 noch hochlädt.
- **Erste CI-Läufe auf macOS (2026-11-20/21, Branch `ci/ios-pipeline`):** Gerätebuild ohne Signatur grün (Xcode 26.3, iOS SDK 26.2), Swift, Podfile und libdivecomputer kompilieren. `Podfile.lock` aus der CI übernommen → T20.7 grün. CocoaPods verwaltet nur Flutter und das Plugin, alle anderen Plugins baut Flutter über Swift Package Manager, ohne entfernte Pakete. Folge: Die Makros von `permission_handler` kommen nicht aus dem Podfile, sondern aus `Info.plist` (Bluetooth); Benachrichtigungen schaltet die CI per `PERMISSION_NOTIFICATIONS=0` ab, ein eigener Schritt prüft, dass nur `PERMISSION_BLUETOOTH` an ist.
- **CI-Lauf 44950959040 (2026-11-21, `8ff8204`) komplett grün:** Integrationstests auf dem iOS-Simulator (iPhone 17 Pro): T4.5 9/9 (alle drei EON-Core-Tauchgänge durch libdivecomputer, für iOS gebaut), T20.12 grün (Swift-Seite von T11.9). XCTest T20.9–T20.11 grün. Makros von `permission_handler`: nur `PERMISSION_BLUETOOTH=1`, alle anderen 0. Vorbehalte: (1) Der Hänger der Läufe 1–3 (App gestartet, keine Testausgabe) trat nicht mehr auf, die Ursache ist nicht geklärt; möglicherweise wackelig. (2) T20.9 und T20.12 wurden in der CI nie rot gesehen, weil die Umsetzung vor dem ersten erfolgreichen macOS-Lauf kam; der Stub hätte `nil` geliefert bzw. `isExcludedFromBackup` gefehlt.

## T21: Stil „Riff“, Logbuch und Detail (ui-spec §1, §5.2, §5.3, Änderung 2026-11-22)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T21.1 | helles Theme | gebaut | Riff-Tokens: `surface` `#F2F8F8`, `primary` `#0B7A80`, `accent` `#B9412A`, `temperature` `#A35C00` usw. (neu: `surfaceTint`, `outline`, `accent`, `ndl`) | ✅ 2026-11-22: rot, alte Farben („Tiefe“) |
| T21.2 | dunkles Theme | gebaut | Riff-Tokens dunkel (`surface` `#0D1E22`, `primary` `#4CC9CE` …) | ✅ 2026-11-22: rot, alte Farben |
| T21.3 | Theme, `pubspec.yaml`, `assets/fonts/` | geprüft | alle Textstile in **Manrope**; TTF-Dateien und `OFL.txt` liegen bei, Eintrag in `THIRD_PARTY.md` | ✅ 2026-11-22: rot, Systemschrift, kein Ordner `assets/fonts` |
| T21.4 | Karten-Theme | gebaut | 20 dp Ecken, Rand `outline`, keine Erhebung | ✅ 2026-11-22: rot, 12 dp ohne Rand |
| T21.5 | Summe der Dauer 0 / 40 min / 7 h 40 min / 9 h 59 min 40 s / 61 h 29 min / 61 h 31 min | `UnitFormatter.underwater` | „0 min“, „40 min“, „7 h 40 min“, „10 h“, „61 h“, „62 h“ | ✅ 2026-11-22: rot wegen `UnimplementedError` (`underwater`) |
| T21.6 | Anna mit 3 Tauchgängen à 47 min | Logbuch | Avatar „A“ (vorgelesen „Taucher Anna“), Kacheln „Tauchgänge 3“ und „unter Wasser 2 h 21 min“, nichts mit „tiefst…“ | ✅ 2026-11-22: rot, Kopf fehlt (kein „A“) |
| T21.7 | 2 Tauchgänge | Logbuch | je eine Karte mit Sparkline (`ValueKey('sparkline')`), Zeile „14.11.2026 · 10:42 · 47 min“ | ✅ 2026-11-22: rot, keine Sparkline |
| T21.8 | Logbuch | angezeigt | FAB „Manuell eintragen“ in `accent` | ✅ 2026-11-22: rot, FAB ohne eigene Farbe (`primary`) |
| T21.9 | alle libdivecomputer-Ereignistypen | `eventLabel`, `isWarningEvent` | deutscher Text für jeden Typ (`deepstop` → „Tiefenstopp“ …), unbekannt „Ereignis (xyz)“; Warnungen markiert | ✅ 2026-11-22: rot, „deepstop“ unübersetzt bzw. `UnimplementedError` (`isWarningEvent`) |
| T21.10 | 9 Ereignisse, teils innerhalb 60 s | `groupEvents` | 5 Gruppen mit Anzahl, Abstand > 60 s beginnt neue Gruppe | ✅ 2026-11-22: rot wegen `UnimplementedError` (`groupEvents`) |
| T21.11 | Tauchgang verweist auf Suunto EON Core mit Adresse `…:3F:7A` | Detail | Quelle „Suunto EON Core ••3F7A“ | ✅ 2026-11-22: rot, steht nur „Tauchcomputer“ |
| T21.12 | Beispiel #42 (200 → 50 bar, 12 l, ohne Druck-Samples) bzw. mit Druck-Samples | Detail | Kachel „Flasche“ mit „12 l“ und „200 → 50 bar“; Ø-SAC „19,1 l/min“ mit „geschätzt aus 200 → 50 bar“ bzw. „gemessen“ | ✅ 2026-11-22: rot, Kachel „Flasche“ und Herkunft fehlen |
| T21.13 | Ereignisse 2× `deepstop`, 3× `safetystop` | Detail | „Tiefenstopp“ „2×“, „Sicherheitsstopp“ „3×“, Zeit „22:19“, kein „deepstop“ | ✅ 2026-11-22: rot, „deepstop“ wird angezeigt |
| T21.14 | Tauchgang mit 11 Samples und einer ohne | `listForDiver` | Liste trägt Zeit und Tiefe der Samples für die Sparkline, der manuelle bleibt leer | ✅ 2026-11-22: rot (`Bad state: No element`), die Liste lud keine Samples. Gefunden auf dem Handy: alle Sparklines waren Schätz-Rechtecke |

Abgenommen am 2026-11-22. Tests: `test/app/theme_test.dart` (T21.1–T21.4, angepasst), `test/domain/units/unit_formatter_test.dart` (T21.5), `test/features/logbook/riff_screens_test.dart` (T21.6–T21.8, T21.11–T21.13), `test/features/logbook/dive_texts_test.dart` (T21.9, T21.10).
Stubs: `DiveColors` hat die neuen Tokens mit Platzhalterwerten, `UnitFormatter.underwater`, `groupEvents`, `isWarningEvent`.

## T22: Profil zum Antippen und Luft zum Zeitpunkt (ui-spec §6, Wunsch vom 2026-11-22)
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T22.1 | 60 min konstant 10 m, 200 → 50 bar, 12 l, ohne Druck-Samples | `AirProfile.at` | geschätzt; Start 200 bar/0 l, Hälfte ≈ 125 bar/900 l, Ende 50 bar/1.800 l | ✅ 2026-11-22: rot wegen `UnimplementedError` (`AirProfile.at`) |
| T22.2 | 30 min auf 20 m, 30 min auf 5 m | `at(30 min)` | verbraucht ≈ 1.800 × 3,01 / 4,5125 l (Zeit × Umgebungsdruck, Salzwasser wie `SacCalculator`) | ✅ 2026-11-22: rot, wie T22.1 |
| T22.3 | wie T22.2; Zeit vor 0 bzw. nach Ende | `at` | „Luft jetzt“ = Ø-SAC × Umgebungsdruck; Zeiten außerhalb werden auf Start/Ende begrenzt | ✅ 2026-11-22: rot, wie T22.1 |
| T22.4 | Druck-Samples 200 − 2,5 bar/min | `at(20 min)` | gemessen: 150 bar, 600 l, „Luft jetzt“ 30 l/min | ✅ 2026-11-22: rot, wie T22.1 |
| T22.5 | Druck-Samples ab 210 bar, Flasche sagt 200 | `at(0)` | Samples gewinnen (210 bar, gemessen) | ✅ 2026-11-22: rot, wie T22.1 |
| T22.6 | kein Druck / keine Flasche / kein Volumen / keine Samples | `at` | `AirMissing.pressure` bzw. `.volume` | ✅ 2026-11-22: rot, wie T22.1 |
| T22.7 | Beispiel #42 (Minuten-Samples) | Detail geöffnet | Werte-Feld (`profile-values`) steht beim tiefsten Sample: „23:00“, „18,0 m“ | ✅ 2026-11-22: rot, Werte-Feld fehlt |
| T22.8 | Beispiel #42 | Tippen bei 25 % bzw. 100 %, Ziehen 25 → 75 % auf `profile-plot` | nächstes Sample: „12:00“, „9,4 m“, „Umgebung 1,9 bar“; „47:00“; „35:00“, „10,0 m“ | ✅ 2026-11-22: rot, wie T22.7 |
| T22.9 | Beispiel #42 ohne Druck-Samples | Tippen bei 100 % | „Noch in der Flasche ca. 50 bar“, „Bisher verbraucht ca. 1.800 l“, Schätz-Zeile, „Luft jetzt“, Hinweis „… Luft ist geschätzt …“ | ✅ 2026-11-22: rot, wie T22.7 |
| T22.10 | mit Druck-Samples | Tippen bei 100 % | „50 bar“ ohne „ca.“, kein „geschätzt“; Chips „Luft“ und „SAC“ | ✅ 2026-11-22: rot, wie T22.7 |
| T22.11 | ohne Druck-Samples | Detail | Chips „Temperatur“, „Luft (geschätzt)“, „NDL“, kein „SAC“; Tippen schaltet um | ✅ 2026-11-22: rot, keine Chips |
| T22.12 | ohne Druck bzw. ohne Volumen | Detail | Link „Start- und Enddruck eintragen“ öffnet Bearbeiten bzw. „Flaschengröße eintragen“ | ✅ 2026-11-22: rot, wie T22.7 |
| T22.13 | Beispiel #42 | Bildschirmleser, „Als Tabelle anzeigen“ | Label „Tiefenprofil: max. 18,4 m nach 23 min, Dauer 47 min“; Tabelle mit „0:00“ … „47:00“ | ✅ 2026-11-22: rot, Label und Link fehlen |

Tests: `test/domain/metrics/air_profile_test.dart` (T22.1–T22.6), `test/features/logbook/profile_chart_test.dart` (T22.7–T22.13). Stub: `lib/domain/metrics/air_profile.dart`.
Vertrag für die Oberfläche: Zeichenfläche `ValueKey('profile-plot')` bildet 0 … Dauer auf ihre volle Breite ab, Tippen springt zum nächsten Sample; Werte-Feld `ValueKey('profile-values')`.
Nicht in diesem Paket: Vollbild mit Zoom, Merken der Chips über App-Starts, Ereignis-Tooltips im Diagramm, Taucher-Wechsel über den Avatar (kommt mit den Einstellungen).
Diagramm ohne neue Abhängigkeit: Der bestehende `CustomPainter` wird ausgebaut, statt `fl_chart` einzubinden (ADR 0005 nannte es). So lässt sich das Antippen genau testen, und es gibt keine weitere Lizenz.

**Umgesetzt (Phase 50, 2026-11-22), T21, T22:**
- [x] Theme „Riff“ (`lib/app/theme.dart`): Tokens hell/dunkel, `DiveColors` um `surfaceTint`, `outline`, `accent`, `ndl` erweitert, Karten mit 20 dp und Rand, FAB in `accent`. Schrift Manrope (Medium, SemiBold, Bold, ExtraBold) aus `googlefonts/manrope` Commit `468c0db`, OFL-1.1 in `assets/fonts/OFL.txt`, in `THIRD_PARTY.md` und auf der Lizenzseite → T21.1–T21.4 grün.
- [x] `UnitFormatter.underwater`, `groupEvents`, `isWarningEvent`, deutsche Texte für alle 25 Ereignistypen, `ambientPressureBar` (gemeinsam mit `SacCalculator`), `AirProfile` (gemessen aus Samples, sonst nach Zeit × Umgebungsdruck verteilt) → T21.5, T21.9, T21.10, T22.1–T22.6 grün.
- [x] Logbuch: Avatar, Kacheln „Tauchgänge“ und „unter Wasser“, Karten mit `DiveSparkline`, Datum · Uhrzeit · Dauer. Bei großer Schrift steht die Tiefe unter dem Text → T21.6–T21.8 grün.
- [x] Detail: Kopf mit Verlauf und „Suunto EON Core ••3F7A“ (`DiveComputerRepository.findById`, `computerLabel`), Kennzahlen 3-spaltig mit Kachel „Flasche“ und Ø-SAC über die volle Breite („gemessen“ bzw. „geschätzt aus …“), Ereignisse gruppiert. `ProfileChart` (eigener `CustomPainter`, kein `fl_chart`): Chips, Tippen und Ziehen, Werte-Feld, Hinweis, Minutentabelle, höchstens zwei rechte Achsen → T21.11–T21.13, T22.7–T22.13 grün.
- Testaufbau korrigiert, Aussage unverändert: T21.3 (Pfadvergleich war fehlerhaft), T15.2/T15.3 (Zeile jetzt „14.11.2026 · 10:42 · 47 min“, weil der Kopf ebenfalls „47 min“ zeigt), T15.7 (Link liegt seit T22.12 im Werte-Feld, der Test scrollt hin). Die Monatsüberschrift bleibt in normaler Schreibweise (ui-spec §5.2 angepasst).
- Gesamt: `flutter test` 337/337, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-22:** Riff-Farben und Manrope, Kopf „73 Tauchgänge · 52 h unter Wasser“, Karten mit Mini-Profil, Detail #71 mit „Suunto EON Core ••CC2D“, Diagramm mit Temperatur, Werte-Feld beim tiefsten Punkt (6:00, 24,0 m, 29,2 °C, NDL 16 min, 3,4 bar), ohne Druck der Link „Start- und Enddruck eintragen“.
- Gefunden auf dem Handy und behoben: Sparklines zeigten nur das Schätz-Rechteck (T21.14, `listForDiver` lädt jetzt Zeit und Tiefe), die Ø-SAC-Kachel war nur so breit wie ihr Inhalt, der Chip „Luft (geschätzt)“ erschien auch ohne jeden Druck (jetzt ausgeblendet), „0 min“ berührte die Tiefenbeschriftung. `flutter test` 338/338.

## T23: Einstellungen, ein Taucher pro App (ui-spec §2, §5.11, Änderung 2026-11-22b)
Entscheidungen vom 2026-11-22: **ein Taucher pro App** (kein Wechsel, kein Anlegen/Löschen weiterer Taucher, Roadmap Punkt 6 entfällt) · Importe vergeben die nächste freie Nummer, **„Nummern nach Datum neu vergeben“ nur auf Wunsch** · eine neue Startnummer **verschiebt alle Nummern** mit · **Einheiten** erst später (nur metrisch) · Links über **`url_launcher`**.
| ID | A | W | D | Rot gesehen |
|---|---|---|---|---|
| T23.1 | Taucher Anna, Startnummer 5 | `DiverRepository.update` mit Name Lena | Name Lena, Startnummer bleibt 5 | ✅ 2026-11-22: rot wegen `UnimplementedError` (`update`) |
| T23.2 | #1 (März), #2 (Mai) | `shiftNumbers(+100)`, Startnummer 101 | #101, #102; nächste Nummer 103 | ✅ 2026-11-22: rot wegen `UnimplementedError` (`shiftNumbers`) |
| T23.3 | #1, #2 (November), #3 (März); gelöschter Tauchgang; keine Tauchgänge | `renumberByDate(start: 1)`, `numbersFollowDates` | März #1, Nov #2, #3; Anzahl 3; gelöschte zählen nicht und stören nicht; leer = 0 und „in Ordnung“ | ✅ 2026-11-22: rot wegen `UnimplementedError` |
| T23.4 | frische DB | `themeMode`, `setThemeMode(dark)` | System als Vorgabe, dunkel gemerkt | ✅ 2026-11-22: rot wegen `UnimplementedError` |
| T23.5 | EON Core mit einem Tauchgang | `listAll`, `forget` | gelistet; danach weg (auch per Adresse), der Tauchgang bleibt | ✅ 2026-11-22: rot wegen `UnimplementedError` (`listAll`) |
| T23.6 | Einstellungen | angezeigt | Abschnitte TAUCHER, GERÄTE, DARSTELLUNG, ÜBER DIVEDOWN; nichts zu Einheiten, Sichern oder Taucher hinzufügen | ✅ 2026-11-22: rot, nur „Open-Source-Lizenzen“ vorhanden |
| T23.7 | Taucher Anna | Name antippen, „Lena“ bzw. Leerzeichen | gespeichert und angezeigt bzw. „Bitte gib einen Namen ein.“ und „Speichern“ gesperrt | ✅ 2026-11-22: rot, kein Eintrag „Anna“ |
| T23.8 | ohne bzw. mit #1, #2 | „Nummerierung beginnt bei“ → 101 | ohne Tauchgänge sofort, nächste Nummer 101; mit: „Nummern verschieben? Aus #1–#2 werden #101–#102.“ → „Verschieben“ ergibt #101, #102; „Abbrechen“ ändert nichts | ✅ 2026-11-22: rot, Eintrag fehlt |
| T23.9 | #1 November, #2 März bzw. schon in Reihenfolge | „Nummern nach Datum neu vergeben“ | Rückfrage „… Der älteste bekommt #1.“ → März #1, Nov #2, Snackbar „2 Tauchgänge neu nummeriert“, Eintrag verschwindet; in Reihenfolge gar nicht sichtbar | ✅ 2026-11-22: rot, Eintrag fehlt |
| T23.10 | EON Core mit Tauchgang vom 13.11. bzw. ohne | Geräte | „Suunto EON Core ••3F7A“, „Zuletzt: 13.11.2026“; „EON Core vergessen“ → Rückfrage → „Noch kein Tauchcomputer verbunden.“, Tauchgang bleibt; ohne Tauchgang „Noch keine Tauchgänge“ | ✅ 2026-11-22: rot, Abschnitt fehlt |
| T23.11 | Darstellung | „Dunkel“, dann „Hell“ | `MaterialApp.themeMode` dunkel bzw. hell, gemerkt | ✅ 2026-11-22: rot, Segmentknopf fehlt |
| T23.12 | App-Info 1.0.0, Build 42, libdivecomputer 0.9.0 | Über DiveDown | „Version 1.0.0“ (seit T71 ohne Build), „libdivecomputer 0.9.0“, „Lizenz: GPL-3.0-or-later“, „Open-Source-Lizenzen“; „Datenschutzerklärung“ und „Quellcode“ öffnen die beiden Adressen | ✅ 2026-11-22: rot, Einträge fehlen |
| T23.13 | Logbuch bzw. Import | angezeigt | kein Avatar, kein „Importieren für: …“ (ein Taucher pro App) | ✅ 2026-11-22: rot, Avatar „A“ bzw. „Importieren für: Anna“ noch da (angepasst in T21.6, T12.10, T12.16, T12.31) |

Abgenommen am 2026-11-22. Tests: `test/data/local/settings_data_test.dart` (T23.1–T23.5), `test/features/settings/settings_test.dart` (T23.6–T23.12), T23.13 in den bestehenden Tests. Stubs: `DiverRepository.update`, `DiveNumbering` (`shiftNumbers`, `renumberByDate`, `numbersFollowDates`), `AppSettings.themeMode`/`setThemeMode`, `DiveComputerRepository.listAll`/`forget`, `appInfoProvider`, `urlOpenerProvider`.
Neue Abhängigkeiten (Lizenzen am 2026-11-22 an den eingesetzten Versionen geprüft): `url_launcher` 6.3.3 (BSD-3, ebenso `url_launcher_android` 6.3.35, `_ios` 6.4.2, `_platform_interface` 2.3.2 und die Desktop/Web-Pakete), `package_info_plus` 10.2.2 (BSD-3, `package_info_plus_platform_interface` 4.1.0 BSD-3, `http` 1.6.0 BSD-3; `web`, `win32`, `ffi` BSD-3 und `clock` Apache-2.0 waren schon da).

**Umgesetzt (Phase 50, 2026-11-22), T23:**
- [x] Daten: `DiverRepository.update`, `DiveNumbering` in `DriftDiveRepository` (`shiftNumbers` per SQL-Update, `renumberByDate` in einer Transaktion, `numbersFollowDates`), `AppSettings.themeMode` (Schlüssel `theme_mode` in `app_meta`), `DiveComputerRepository.listAll`/`forget` (Soft Delete) → T23.1–T23.5 grün.
- [x] Provider: `appInfoProvider` (`package_info_plus` und `getLibdivecomputerVersion`), `urlOpenerProvider` (`url_launcher`, externer Browser), `themeModeProvider` (wirkt auf `MaterialApp.themeMode`), `knownComputersProvider` (letzter Tauchgang je Gerät), `numbersFollowDatesProvider`.
- [x] `SettingsScreen` neu: Abschnitte TAUCHER (Name, Startnummer mit Rückfrage und Verschieben, Neu-Nummerieren nur wenn nötig), GERÄTE (mit „Vergessen“), DARSTELLUNG (Segmentknopf), ÜBER DIVEDOWN (Version, libdivecomputer, Lizenz, Open-Source-Lizenzen, Datenschutzerklärung, Quellcode) → T23.6–T23.12 grün.
- [x] Avatar im Logbuch und „Importieren für“ in Quellenwahl und Vorschau entfernt, Texte `importFor`/`diverAvatarSpoken` gelöscht → T23.13 grün.
- Gesamt: `flutter test` 357/357, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-22:** Abschnitte wie in §5.11; Name „Test“, Startnummer 1, „Nummern nach Datum neu vergeben“ wird angeboten (März-Tauchgang #72); „Suunto EON Core ••CC2D · Zuletzt: 13.11.2026“; „Version 1.0.0 (Build 1)“, „libdivecomputer 0.10.0“. „Datenschutzerklärung“ öffnet Chrome, „Zurück“ führt in die App zurück; dafür ist kein `<queries>`-Eintrag nötig. `url_launcher` und `package_info_plus` bringen keine Berechtigungen mit (INTERNET steht nur im Debug-Manifest der Flutter-Vorlage).

**Umgesetzt (Phase 50, 2026-11-22), T11.1–T11.8, T11.11–T11.15:**
- [x] `LogbookBackup`: `create` per `VACUUM INTO` (konsistente Kopie, auch mit WAL) plus Manifest, `inspect` liest nur die zwei bekannten Einträge in den Speicher (keine Pfade, Größe vor dem Entpacken), prüft Format, SHA-256, SQLite-Kopf und `AppDatabase.latestSchemaVersion`; `restore` schließt die DB, legt `before-restore.sqlite` neben die DB, entfernt `-wal`/`-shm`/`-journal` und spielt bei einem Fehler die Kopie zurück. `backupReminderDue` → T11.1–T11.8 grün.
- [x] Einstellungen speichern `last_backup_at`, `backup_baseline` (beim ersten Abruf gesetzt) und `backup_snoozed_until` in `app_meta`. `AppBackupActions` (Ordner `<support>/db/`, App-Version aus `package_info_plus`, Dateiname `DiveDown-Sicherung-JJJJ-MM-TT.divedown`), Teilen über `share_plus` aus `<cache>/share/` (Datei danach gelöscht), Dateiwahl mit 200-MB-Grenze (`SystemFilePicker(maxBytes:)`).
- [x] Oberfläche: Abschnitt DATEN, `showCreateBackup` und `runRestore` (Zusammenfassung, Rückfrage, Fehlertexte aus §5.12), Erinnerungskarte im Logbuch mit „Jetzt sichern“ und ✕ → T11.11–T11.15 grün.
- [x] Nach dem Wiederherstellen öffnet `AppStartupGate` die Datenbank neu (`restartAppProvider`, neuer `ProviderScope`), damit keine alten Daten in Providern hängen bleiben.
- Testaufbau korrigiert, Aussage unverändert: T9.20 scrollt zu „Open-Source-Lizenzen“ (liegt jetzt unter DATEN).
- Gesamt: `flutter test` 380/380, `flutter analyze` ohne Befund, Debug-APK baut.
- **Am S25 Ultra, 2026-11-22:** Abschnitt DATEN, Dialog „Logbuch sichern“ mit Hinweis und Warnung, Teilen-Dialog zeigt „DiveDown-Sicherung-2026-11-22.divedown“ (ohne Ziel geschlossen). Dabei T11.16 gefunden und behoben. `flutter test` 383/383.
- **Vom Nutzer am S25 Ultra geprüft, 2026-11-23:** Sicherung erstellt und geteilt, mit derselben Datei wiederhergestellt; die App startete neu und zeigte das vollständige Logbuch.

**Umgesetzt (Phase 50, 2026-11-23), T10, T14.1, T14.2:**
- [x] `sanitizeLogEntry`/`sanitizeLogText` (Positivliste der Kategorien, MAC, Seriennummer, Koordinaten auch als Paar, E-Mail, Benutzerpfade; HEXDUMP und fremde BLE-Geräte nur im Release verworfen), `FileDiagnosticLog` (eine Zeile pro Eintrag, Schreiben nacheinander, über 5 MB auf drei Viertel gekürzt, `prune` nach 7 Tagen, Export mit Kopf), `connectPluginLogs`, `recordError` (Stack auf 20 Zeilen, Pfade gefiltert) → T10.1–T10.12 grün.
- [x] App: Log in `<cache>/logs/diagnostic.log`, `main` öffnet es, kürzt es und hängt `FlutterError.onError` und `PlatformDispatcher.onError` an; `AppStartupGate` reicht es an `diagnosticLogProvider`; das Plugin schreibt über `connectPluginLogs` hinein; Sichern und Wiederherstellen schreiben Ergebnisse und Fehler. Kopf aus `package_info_plus`, `device_info_plus` (Hersteller und Modell, unter iOS `modelName`, nie der vom Nutzer vergebene Gerätename) und libdivecomputer.
- [x] Oberfläche: `DiagnosticsScreen` (`/diagnostics` über dem Tab-Gerüst) mit Info, Vorschau in eigenem Scrollbereich, „… N weitere Zeilen“, „Teilen“ (Datei `DiveDown-Diagnose-JJJJ-MM-TT.txt`), „Am besten per Mail.“; Einstellungen → HILFE; „Logs an Entwickler senden“ auf der Fehlerkarte des Tauchcomputer-Imports und bei „Wiederherstellen fehlgeschlagen“ → T10.13, T10.14 grün.
- [x] Plugin: `NativeLogger` schreibt nur in debuggable Builds nach logcat (Flag aus `ApplicationInfo` beim Anhängen, JUnit `NativeLoggerTest`) → T14.2 grün. libdivecomputer im Release (`NDEBUG`: Android RelWithDebInfo/Release, iOS Release/Profile über die Podspec) nur ab `WARNING` → T14.1 (ohne eigenen Test).
- Testaufbau korrigiert, Aussage unverändert: T9.20 scrollt mit `scrollUntilVisible` zu „Open-Source-Lizenzen“ (liegt jetzt unter DATEN und HILFE).
- Gesamt: `flutter test` 401/401, Plugin-JUnit 150/150, `flutter analyze` ohne Befund, Debug-APK baut.
- Noch offen: T14.3 (Zugangscodes in den sicheren Speicher), T14.4 (Manifest-Prüfung in der CI); die Swift-Seite des Plugins loggt weiter über `print`/`os_log` (nur in Xcode-Konsole sichtbar, nicht für andere Apps).
- **Am S25 Ultra geprüft, 2026-11-23:** HILFE → „Diagnose-Logs teilen“ zeigt die Einträge („App gestartet“), „Teilen“ bietet `DiveDown-Diagnose-2026-11-23.txt` an (ohne Ziel geschlossen). Gefunden und behoben: Zeilen waren abgeschnitten (jetzt Umbruch), der Kasten war auch bei einer Zeile 320 dp hoch (jetzt höchstens 320 dp), die Textdatei lief als ZIP (T10.15).

**Umgesetzt (Phase 50, 2026-11-23), T14.3, T14.4:**
- [x] `AccessCodeStore` (Plugin, Kotlin): AES-256-GCM, Schlüssel im Android Keystore, Werte in `ble_access_codes_v2`; alte Base64-Werte aus `ble_access_codes` werden beim ersten Lesen übernommen und gelöscht; unlesbare Werte verworfen. `BleIoStream.get/setAccessCode` nutzen ihn → JUnit `AccessCodeStoreTest` grün (Plugin-JUnit 154/154).
- [x] Beide Dateien aus `data_extraction_rules.xml` (Cloud-Backup, Geräte-Transfer) und `backup_rules.xml` ausgeschlossen → T14.3b grün.
- [x] iOS (`darwin/.../BleIoStream.swift`): Keychain, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`, alte `UserDefaults`-Werte einmal übernommen. **Nicht testbar ohne Mac**, kompiliert erst im CI-Build.
- [x] `checkAndroidManifest` und `tool/check_android_manifest.dart`; Schritt „Check the release manifest“ im CI-Job `android` (`processReleaseMainManifest`, kein Release-Build, keine Signatur) → T14.4 grün. Am PC gegen das echte Release-Manifest geprüft: OK.
- Gesamt: `flutter test` 409/409, `flutter analyze` ohne Befund, Debug-APK startet auf dem S25 ohne Fehler. Die Übernahme alter Zugangscodes ließ sich am Handy nicht prüfen: der EON Core braucht keine PIN, es gab keinen gespeicherten Code.

## T24: App-Icon in den Riff-Farben (ui-spec §1, Feinschliff 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T24.1 | Vorlagen in `assets/icon/` | gelesen | alle drei SVGs mit Kurve `#0B7A80`, keine alten Farben (`#0B1620`, `#3FA3E0`, `#5CB8E8`, `#2A3B4A`); Hauptvorlage mit Hintergrund `#F2F8F8` und Blase `#B9412A` | ✅ 2026-11-23: rot, Vorlagen noch in den alten Farben |
| T24.2 | Android 8+ (minSdk 26) | `mipmap-anydpi-v26/ic_launcher.xml` | adaptives Icon: Hintergrund `@color/ic_launcher_background` (`#F2F8F8`), Vordergrund als Vektor mit Kurve `#0B7A80` und Blase `#B9412A`, einfarbige Ebene für Android 13+ | ✅ 2026-11-23: rot, Dateien fehlen |
| T24.3 | alte Launcher | `mipmap-*dpi/ic_launcher.png` | 48/72/96/144/192 px, Hintergrund `#F2F8F8` | ✅ 2026-11-23: rot, noch das Flutter-Standard-Icon (transparent) |
| T24.4 | iOS `AppIcon.appiconset` | jede Größe aus `Contents.json` | Pixelgröße = Punkte × Faktor, RGB ohne Alphakanal (App Store lehnt Alpha im 1024er ab), Hintergrund `#F2F8F8` | ✅ 2026-11-23: rot, noch Flutter-Standard (Palette-PNG) |

Test: `test/app/app_icon_test.dart`. Keine neue Abhängigkeit: statt `flutter_launcher_icons` zeichnet `tool/render_app_icons.py` (Pillow, nur auf dem PC) die PNGs aus denselben Formen wie die SVG-Vorlagen; die Ergebnisse werden eingecheckt.

Abgenommen am 2026-11-23.

**Umgesetzt (Phase 50, 2026-11-23), T24:**
- [x] SVG-Vorlagen in Riff-Farben (Kurve `#0B7A80`, Blasen `#B9412A`, Hintergrund `#F2F8F8`, Fläche als Verlauf in `primary`) → T24.1 grün.
- [x] Adaptives Android-Icon: `mipmap-anydpi-v26/ic_launcher.xml`, Hintergrund `@color/ic_launcher_background`, Vordergrund und einfarbige Ebene als Vektor → T24.2 grün.
- [x] `tool/render_app_icons.py` zeichnet die alten Launcher-PNGs und alle 19 iOS-Größen (RGB ohne Alpha, unter 60 px die vereinfachte Variante) → T24.3, T24.4 grün.
- Gesamt: `flutter test` 414/414, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-23:** Icon im App-Menü hell mit Petrol-Kurve, Verlauf und Korallen-Blasen, nichts von der Samsung-Maske abgeschnitten. Themen-Icons (einfarbige Ebene) nicht eigens eingeschaltet.

## T25: Tauchplatz für Ausgewählte (ui-spec §5.9, Feinschliff 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T25.1 | importierter Tauchgang, ggf. mit GPS vom Gerät | `withSite(Elphinstone)`, `withSite(Hausriff ohne Position)`, `withSite(null)` | Name, Katalog-Kennung und Position übernommen, `toDive` trägt sie weiter; ohne Position bleibt das GPS des Geräts; `null` entfernt Name und Kennung, GPS bleibt | ✅ 2026-11-23: rot wegen `UnimplementedError` (`withSite`) |
| T25.2 | Vorschlag eigener Platz / Katalog / neuer Name; getippter Text | `ChosenSite.fromSuggestion`, `ChosenSite.typed` | Kennung und Position aus eigenem bzw. Katalog-Platz, neuer Name ohne; Text getrimmt, leer = kein Platz, höchstens 120 Zeichen | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T25.3 | Import mit Tauchplatz; geänderter Tauchgang (gleiche Kennung) bestätigt | `importDives` | neuer Tauchgang mit Platz gespeichert; beim Ersetzen füllt der Platz nur einen leeren Platz, ein vorhandener bleibt | ✅ 2026-11-23: rot wegen `UnimplementedError` (`withSite`) |
| T25.4 | Vorschau mit 3 Tauchgängen, der erste abgewählt | „Tauchplatz für Ausgewählte setzen“ → „Hausriff“ → „Übernehmen“, dann alle importieren | Blatt „Tauchplatz für 2 Tauchgänge“; „Hausriff“ an den beiden Einträgen; im Logbuch nur diese beiden mit „Hausriff“ | ✅ 2026-11-23: rot, Aktion fehlt |
| T25.5 | Vorschau mit 3 Tauchgängen | leer bzw. nur Leerzeichen; „Tauchplatz entfernen“; alles abgewählt | „Übernehmen“ gesperrt; „Tauchplatz entfernen“ erst, wenn ein Ausgewählter einen Platz hat, danach kein Platz mehr; ohne Auswahl ist die Aktion gesperrt | ✅ 2026-11-23: rot, Aktion fehlt |

Tests: `test/domain/import/import_site_test.dart` (T25.1, T25.2), `import_service_test.dart` (T25.3), `test/features/import/dive_computer_screen_test.dart` (T25.4, T25.5; die FIT-Vorschau ist dasselbe Widget). Stubs: `ChosenSite.fromSuggestion`/`typed`, `ImportedDive.withSite`. `SaveSelected` reicht jetzt die Tauchgänge mit den gesetzten Plätzen an beide Import-Seiten weiter.

Abgenommen am 2026-11-23.

**Umgesetzt (Phase 50, 2026-11-23), T25:**
- [x] `ChosenSite` (`fromSuggestion`, `typed`) in `domain/sites/site_suggestions.dart` → T25.2 grün.
- [x] `ImportedDive.site` mit `withSite`; die Geräteposition wird getrennt gehalten, sodass „Tauchplatz entfernen“ sie zurückbringt; `toDive` und `copyWith` tragen den Platz weiter → T25.1 grün.
- [x] `ImportService`: beim Ersetzen füllt der Platz aus der Vorschau nur einen leeren → T25.3 grün.
- [x] Vorschau: Aktion unter der Liste, Blatt mit `SiteField`, „Übernehmen“, „Tauchplatz entfernen“, Platz mit Ort-Icon am Eintrag; `SaveSelected` reicht die Tauchgänge mit Platz an Tauchcomputer- und FIT-Seite → T25.4, T25.5 grün.
- Gesamt: `flutter test` 424/424, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-23:** Nutzer erlaubte, #72 (FIT-Testdatei, 26.03.) zu löschen und neu zu importieren. Bereits vorhandener Tauchgang → Aktion gesperrt. Nach dem Löschen: Blatt „Tauchplatz für 1 Tauchgang“, Katalog-Vorschlag „Elphinstone · Red Sea, Ägypten“, „Übernehmen“ erst mit Text, danach „Elphinstone“ am Eintrag und „Tauchplatz entfernen“ im Blatt; im Logbuch „Tauchgang 74, Elphinstone, 26. März“. Gefunden und behoben: Das Blatt lag unter der Navigationsleiste bzw. mit Tastatur unter der Statusleiste (`useSafeArea`, `SafeArea` unten); mit Tastatur ist „Übernehmen“ teils verdeckt, aber erreichbar (Blatt scrollt, Tastatur schließt nach Vorschlagswahl).

## T26: Vorschau-Extras: Mini-Profil und „Vergleichen“ (ui-spec §5.9, Feinschliff 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T26.1 | Vorschau mit 3 Tauchgängen | angezeigt | jeder Eintrag mit Mini-Profil wie im Logbuch | ✅ 2026-11-23: rot, keine Sparkline in der Vorschau |
| T26.2 | Tauchgang vom 13.11. schon im Logbuch (18,7 m, 45 min), neu 18,4 m, 47 min | „Vergleichen“ → „Importieren“ | „Vergleichen“ nur am ähnlichen Eintrag; Blatt „Tauchgänge vergleichen“ mit Spalten „Neu“ und „Im Logbuch“ (Datum, Tiefe, Dauer …) und beiden Profilen in einem Diagramm; „Importieren“ wählt ihn aus | ✅ 2026-11-23: rot, „Vergleichen“ fehlt |
| T26.3 | wie T26.2, ähnlicher Eintrag ausgewählt | „Vergleichen“ → „Nicht importieren“ | wieder abgewählt, Knopf „2 Tauchgänge importieren“ | ✅ 2026-11-23: rot, „Vergleichen“ fehlt |

Tests: `test/features/import/dive_computer_screen_test.dart` (FIT nutzt dieselbe Vorschau). Keine Stubs nötig, nur Oberfläche.

Abgenommen am 2026-11-23.

**Umgesetzt (Phase 50, 2026-11-23), T26:**
- [x] Vorschau: `DiveSparkline` unter Tiefe und Dauer jedes Eintrags (ausgegraut, wenn nicht auswählbar) → T26.1 grün.
- [x] `CompareSheet` (`features/import/compare_sheet.dart`): Tabelle „Neu“/„Im Logbuch“ mit fetten Abweichungen und „–“ für fehlende Werte, beide Profile auf gemeinsamen Achsen (ohne Messpunkte die geschätzte Form); die Spaltenköpfe mit Farbmuster sind die Legende (eine eigene Legende hätte „Neu“ doppelt gezeigt); „Importieren“/„Nicht importieren“ → T26.2, T26.3 grün.
- Gesamt: `flutter test` 427/427, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-23:** Mini-Profil in der FIT-Vorschau; Abstand rechts ergänzt, die Kurve reichte bis an den Rand. Mit Zustimmung des Nutzers #74 (FIT-Testdatei) gelöscht und einen ähnlichen Tauchgang von Hand eingetragen (26.03., 11:03, 58,7 m, 74 min): Vorschau zeigt „Ähnlicher Tauchgang vorhanden (26.03., 58,7 m, 74 min)“ und „Vergleichen“; das Blatt zeigt Datei gegen Von Hand mit fetten Abweichungen und beide Profile; „Importieren“ wählt aus, „Nicht importieren“ wählt ab. Danach FIT-Tauchgang mit Elphinstone als #75 importiert und den Testtauchgang wieder gelöscht.

## T27: Profil im Vollbild mit Zoom (ui-spec §6, §8, Feinschliff 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T27.1 | Tauchgang 0 … 2800 s | `TimeWindow.full`, `zoom(2, 0,5)`, `zoom(4, 0)`, `zoom(1000, …)`, `zoom(0,1, …)`, `pan(±…)` | ganzer Tauchgang; Zoom hält den Moment unter den Fingern fest (700 … 2100 s); nie schmaler als 2 min, nie breiter als der Tauchgang, nie außerhalb; Verschieben um einen Teil der sichtbaren Länge, stoppt an den Rändern | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T27.2 | Detail eines Tauchgangs mit Messpunkten | „Vollbild“, dann „Schließen“ | eigene Seite ohne Tab-Leiste mit Diagramm, Werte-Feld und „#42 …“; Querformat und ausgeblendete Systemleisten angefordert; nach „Schließen“ zurück im Detail, Ausrichtung frei und Systemleisten wieder da | ✅ 2026-11-23: rot, „Vollbild“ fehlt |
| T27.3 | Vollbild | zwei Finger auseinander, dann Doppeltipp | Zeitachse gezoomt, Ausschnitt „m:ss – m:ss“ angezeigt (innerhalb des Tauchgangs); Doppeltipp zeigt wieder alles, Ausschnitt verschwindet | ✅ 2026-11-23: rot, „Vollbild“ fehlt |
| T27.4 | Vollbild gezoomt | Tippen am linken Rand des Diagramms | Werte-Feld zeigt den Moment am Anfang des Ausschnitts (±1 min), nicht 0:00 | ✅ 2026-11-23: rot, „Vollbild“ fehlt |
| T27.5 | Tauchgang ohne Messpunkte (geschätztes Profil) | Detail | kein „Vollbild“ | grün von Anfang an (es gibt noch keinen Knopf), sichert ab, dass er dort nicht auftaucht |

Tests: `test/features/logbook/time_window_test.dart` (T27.1), `profile_fullscreen_test.dart` (T27.2–T27.5). Stub: `TimeWindow` (`features/logbook/time_window.dart`).

Abgenommen am 2026-11-23.

**Umgesetzt (Phase 50, 2026-11-23), T27:**
- [x] `TimeWindow` (`features/logbook/time_window.dart`): Zoom um den Fingerpunkt, 2 min bis ganzer Tauchgang, Verschieben bis an die Ränder → T27.1 grün.
- [x] `ProfileChart`: sichtbarer Zeitbereich statt immer 0 … Ende, Zeitachsen-Teilung passt sich an (1/2/5/15/30 min), Kurven auf das Diagramm beschnitten; Knopf „Vollbild“ neben „Als Tabelle anzeigen“ (nur mit Messpunkten); Vollbild-Layout quer nebeneinander, hoch untereinander; zwei Finger zoomen und verschieben, Doppeltipp setzt zurück, Ausschnitt „m:ss – m:ss“ über dem Diagramm.
- [x] `ProfileFullscreenScreen` (Route `/logbook/dive/:id/profile` über der Tab-Leiste): Querformat und `immersiveSticky` beim Öffnen, beim Schließen freie Ausrichtung und `edgeToEdge`; „Start- und Enddruck eintragen“ schließt das Vollbild zuerst → T27.2–T27.4 grün, T27.5 weiter grün.
- Beim Umsetzen gefunden: Im Vollbild kam ein einzelner Tipp nie an, weil die Doppeltipp-Erkennung ihn schluckte. Jetzt setzt das Aufsetzen des ersten Fingers den Zeitpunkt (`Listener`). Testkorrektur: Die Hilfsfunktion `_textOf` suchte nur unterhalb des Ausschnitt-Texts, nicht ihn selbst (`matchRoot: true`).
- Gesamt: `flutter test` 436/436, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-23:** #71 (EON Core) im Vollbild quer ohne Systemleisten; Tippen und Ziehen setzen den Zeitpunkt passend zur Position (38:50, 50:10). Zoomen mit zwei Fingern, Verschieben, Doppeltipp und Schließen hat der Nutzer selbst geprüft („Passt“).

## T28: „Zuletzt: EON Core, vor 3 Tagen“ auf der Import-Seite (ui-spec §5.5, Feinschliff 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T28.1 | Tauchgangsstart (Wanduhrzeit), jetzt 23.11.2026 08:15 | `daysSince` | Kalendertage, nicht Stunden: heute 0, 22.11. 23:50 → 1, 20.11. → 3, über Monatsgrenze 23; Start in der Zukunft → 0 | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T28.2 | EON Core, neuester Tauchgang heute / gestern / vor 3 / vor 30 / vor 45 Tagen | `lastUsedText` | „Zuletzt: EON Core, heute“ · „…, gestern“ · „…, vor 3 Tagen“ · „…, vor 30 Tagen“ · „…, 09.10.2026“ | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T28.3 | EON Core mit Tauchgang vor 3 Tagen, D5 mit Tauchgang vor 40 Tagen; bzw. EON Core ohne Tauchgänge | Import-Seite | Karte „Tauchcomputer“ zeigt unter „Per Bluetooth übertragen“ „Zuletzt: EON Core, vor 3 Tagen“ (Gerät mit dem neuesten Tauchgang); ohne Tauchgänge keine Zeile | ✅ 2026-11-23: rot, Zeile fehlt (der Fall ohne Tauchgänge ist schon grün) |

Grundlage ist wie in den Einstellungen (§5.11) der **neueste Tauchgang** des Geräts, nicht der Zeitpunkt der letzten Übertragung (der wird nicht gespeichert, wenn keine neuen Tauchgänge kamen). Tests: `test/features/import/last_used_test.dart` (T28.1, T28.2), `dive_computer_screen_test.dart` (T28.3). Stub: `features/import/last_used.dart`.

Abgenommen am 2026-11-23.

**Umgesetzt (Phase 50, 2026-11-23), T28:**
- [x] `daysSince` und `lastUsedText` (`features/import/last_used.dart`): Kalendertage als reine Daten in UTC (keine Verschiebung durch Sommerzeit), „heute“/„gestern“/„vor N Tagen“ bis 30, danach das Datum → T28.1, T28.2 grün.
- [x] Import-Seite: dritte, leisere Zeile in der Karte „Tauchcomputer“ für das bekannte Gerät mit dem neuesten Tauchgang (aus `knownComputersProvider`) → T28.3 grün.
- Testkorrektur: `last_used_test.dart` lädt die deutschen Datumsdaten (`initializeDateFormatting('de')`), wie es die App beim Start tut.
- Gesamt: `flutter test` 440/440, `flutter analyze` ohne Befund, Debug-APK baut.
- **Auf dem S25 Ultra geprüft, 2026-11-23:** „Tauchcomputer · Per Bluetooth übertragen · Zuletzt: EON Core, vor 10 Tagen“ (neuester EON-Core-Tauchgang vom 13.11.).

## T29: Neues App-Icon „Brille mit Clownfisch“ (ui-spec §1, Wunsch vom 2026-11-23)

Gewählt am 2026-11-23 aus den Entwürfen A–D: **Variante D**, eine Einglas-Maske (Rahmen `#13303A`, Glas und Band `#0B7A80`) auf hellem Grund `#F2F8F8`; im Glas spiegelt sich ein orangefarbener Clownfisch (`#F26B1D`, zwei weiße, dunkel umrandete Streifen), dazu ein heller Lichtstreifen und drei Luftblasen in Petrol über der Maske. Ersetzt das Motiv „Tiefenkurve“ von T24; Hintergrund, Größen und RGB ohne Alpha (T24.2–T24.4) bleiben. Die Korallen-Blase entfällt.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T29.1 | Vorlagen in `assets/icon/` | gelesen | alle drei SVGs mit Rahmen `#13303A` und Fisch `#F26B1D`, ohne die alte Kurve | ✅ 2026-11-23: rot, noch die Tiefenkurve |
| T29.2 | Android 8+ | `drawable/ic_launcher_foreground.xml`, `…_monochrome.xml` | Vordergrund-Vektor mit Rahmen, Glas, Fisch und Weiß; einfarbige Ebene als Silhouette mit ausgespartem Glas (`evenOdd`), ohne alte Kurve | ✅ 2026-11-23: rot, noch die Tiefenkurve |
| T29.3 | iOS 1024 px | Pixel lesen | Rahmen (243, 576) navy, Glas (704, 576) petrol, Fisch (538, 531) orange, Streifen (496, 531) weiß, Band (128, 550) petrol, je ±24 pro Kanal | ✅ 2026-11-23: rot, dort ist noch Hintergrund |
| T29.4 | kleine Größen | Pixel lesen | xxxhdpi 192 px: Fisch (101, 100) orange, Rahmen (46, 108) navy; iOS 58 px: Fisch (30, 30) orange | ✅ 2026-11-23: rot, Pixel zeigen die alte Kurve bzw. Hintergrund |

Abgenommen am 2026-11-23.

Test: `test/app/app_icon_test.dart` (Gruppe T29; die Prüfung auf die Korallen-Blase in T24.1/T24.2 ist gestrichen). Weiter keine neue Abhängigkeit: `tool/render_app_icons.py` zeichnet die PNGs. Auf Android liegt das Motiv auf ca. 76 % verkleinert in der Schutzzone, damit Band und Blasen nicht abgeschnitten werden.

**Umgesetzt (Phase 50, 2026-11-23), T29:**
- [x] SVG-Vorlagen neu im Raster 160 (Maske, Glas, Clownfisch mit per Clip-Pfad begrenzten Streifen, Blasen); kleine Variante ohne Feinheiten → T29.1 grün.
- [x] Android: Vordergrund-Vektor mit denselben Pfaden (Viewport 160, Motiv 76 %), Streifen über `clip-path`; einfarbige Ebene als Silhouette (`evenOdd`) → T29.2 grün.
- [x] `tool/render_app_icons.py` liest dieselben Pfad-Strings (eigener Parser für M/L/H/V/Q/Z) und zeichnet alle iOS-Größen und alten Launcher neu → T29.3, T29.4 grün.
- Testkorrektur: Prüfpunkt fürs Glas von (384, 512) auf (704, 576) verlegt; der alte lag auf der Kerbe der Schwanzflosse.
- Gesamt: `flutter test` 444/444, `flutter analyze` ohne Befund, Debug-APK baut. Noch nicht auf dem Handy angesehen.

## T30: Ausrüstung in den Einstellungen (ui-spec §5.11, ADR 0007, Wunsch vom 2026-11-23)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T30.1 | Datenbankdatei in Schema v1 (`test/fixtures/db/schema_v1.sql`) mit Taucher und Tauchgang #7 „Elphinstone“ | öffnen | Migration auf v2: Tauchgang unverändert, Blei leer, keine Ausrüstung; Ausrüstung lässt sich speichern; `user_version` 2 | ✅ 2026-11-23: rot, keine Migrationsstrategie |
| T30.2 | Lampe, zwei Atemregler („apeks XTX50“, „Mares“), Jacket, Anzug | speichern, auflisten, ändern, löschen | Liste nach Art (Anzug, Jacket, Atemregler … Lampe), dann Name ohne Groß-/Kleinschreibung; Änderung von Name und „Standard“ gespeichert; gelöschtes Teil fehlt in der Liste | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T30.3 | Anzug und Jacket als Standard, ein gelöschtes Standard-Teil, eine Lampe | Tauchgang speichern | ohne Auswahl: nur die nicht gelöschten Standard-Teile; mit Auswahl (auch leer): genau diese; Aktualisieren ohne Auswahl (wie beim Ersetzen durch einen Import): Verknüpfungen bleiben, später angelegte Standard-Teile kommen nicht dazu; `forDive` liefert auch gelöschte Teile | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T30.4 | drei Teile, zwei davon Standard; bzw. keine | Einstellungen | Abschnitt „AUSRÜSTUNG“ zwischen „TAUCHER“ und „GERÄTE“, sortiert nach Art, Zeile mit Art und Etikett „Standard“, dann „Ausrüstung hinzufügen“; ohne Teile der Hinweistext aus §5.11 | ✅ 2026-11-23: rot, Abschnitt fehlt |
| T30.5 | keine Teile | „Ausrüstung hinzufügen“ | ohne Bezeichnung „Bitte eine Bezeichnung eingeben.“, ohne Art „Bitte eine Art wählen.“, nichts gespeichert; mit Jacket, Name, Notiz und „Standard“ gespeichert und zurück in den Einstellungen | ✅ 2026-11-23: rot, Knopf fehlt |
| T30.6 | Jacket „Hydros Pro“ (Standard), Tauchgang damit | bearbeiten, umbenennen, über das Menü löschen | Titel „Ausrüstung bearbeiten“, neuer Name gespeichert; Dialog „… löschen? Bei bisherigen Tauchgängen bleibt es eingetragen.“; danach weg aus der Liste, im Tauchgang-Detail weiter sichtbar | ✅ 2026-11-23: rot wegen `UnimplementedError` |

Tests: `test/data/local/equipment_data_test.dart` (T30.1–T30.3), `test/features/settings/equipment_settings_test.dart` (T30.4–T30.6). T23.6 prüft statt „kein …hinzufügen“ jetzt „kein Taucher hinzufügen“, weil „Ausrüstung hinzufügen“ dazukommt. Stubs: `domain/equipment/equipment.dart`, `DriftEquipmentRepository`; Tabellen `equipment`, `dive_equipment` und Spalte `dives.weight_kg` sind schon im Schema (v2, ohne Migration).

## T31: Blei und Ausrüstung am Tauchgang (ui-spec §5.3, §5.4, ADR 0007)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T31.1 | Formular-Entwurf | prüfen, `toDive`, `fromDive` | Blei leer oder 0–40 (Komma oder Punkt), sonst „außerhalb“ bzw. „keine Zahl“; `toDive` setzt kg und die Auswahl (nicht geladen → null, dann gilt das Standard-Set); `fromDive` zeigt „6“ bzw. „6,5“, unverändertes Formular behält Blei und Ausrüstung | ✅ 2026-11-23: rot, Feld wird nicht geprüft/übernommen |
| T31.2 | Tauchgänge mit und ohne Blei an Elphinstone, Daedalus, Walensee | `lastWeightAt` | neuester mit Blei am selben Namen (ohne Groß-/Kleinschreibung, Leerzeichen am Rand) oder derselben Katalog-ID; bearbeiteter und gelöschte zählen nicht; sonst null | ✅ 2026-11-23: rot wegen `UnimplementedError` |
| T31.3 | früherer Tauchgang an Elphinstone mit 6 kg | neuer Tauchgang, Tauchplatz „Elphinstone“ | Feld „Blei (kg)“ mit Dezimal-Tastatur; „Zuletzt bei Elphinstone: 6 kg“ · „Übernehmen“ setzt 6, danach verschwindet die Zeile; anderer Platz → keine Zeile; 45 kg → „Blei muss zwischen 0 und 40 kg liegen.“ | ✅ 2026-11-23: rot, Feld fehlt |
| T31.4 | Standard-Set Anzug und Jacket, dazu Lampe; bzw. keine Ausrüstung | Formular | neue Tauchgänge: Standard vorausgewählt, Auswahl wird gespeichert; Bearbeiten: Teile des Tauchgangs, auch ein gelöschtes; ohne Ausrüstung Hinweis mit Link „Ausrüstung anlegen“, der „Ausrüstung hinzufügen“ über dem Formular öffnet | ✅ 2026-11-23: rot, Chips fehlen |
| T31.5 | Tauchgang mit 6,5 kg, Anzug und Lampe; bzw. ohne beides | Detail | Abschnitt „AUSRÜSTUNG“ mit „6,5 kg“ und den Teilen; ohne Blei und Teile kein Abschnitt | ✅ 2026-11-23: rot, Abschnitt fehlt bzw. Stub wirft |

Tests: `test/domain/dive/weight_draft_test.dart` (T31.1), `test/data/local/equipment_data_test.dart` (T31.2, Blei speichern), `test/features/logbook/equipment_dive_test.dart` (T31.3–T31.5). Stubs: `DiveRepository.lastWeightAt`, Felder `Dive.weightKg`/`equipmentIds`, `ManualDiveDraft.weight`/`equipmentIds`, `ManualDiveField.weight`, `ManualDiveError.weightOutOfRange` (Text schon in `app_de.arb`).

## T32: Neue Importe hervorheben (ui-spec §5.2)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T32.1 | Logbuch mit #1, FIT-Datei mit einem Tauchgang | importieren | Snackbar „1 Tauchgang importiert“; der neue Eintrag trägt „Neu“ (vorgelesen „Neu importiert“), #1 nicht; nach 2,5 s noch, nach 3,5 s und Überblendung nicht mehr | ✅ 2026-11-23: rot, keine Markierung |
| T32.2 | direkt nach dem Import | zu „Einstellungen“ und zurück zum Logbuch | keine Markierung mehr | ✅ 2026-11-23: rot, schon die erste Markierung fehlt |

Test: `test/features/logbook/import_highlight_test.dart`.

Abgenommen am 2026-11-23 (T30–T32).

**Umgesetzt (Phase 50, 2026-11-23), T30–T32:**
- [x] Schema v2 mit Migration (`onUpgrade`: Spalte `dives.weight_kg`, Tabellen `equipment`, `dive_equipment`) → T30.1 grün.
- [x] `DriftEquipmentRepository` (Soft Delete, Sortierung nach Art und Name ohne Groß-/Kleinschreibung); `DriftDiveRepository` verknüpft beim Speichern das Standard-Set bzw. die Auswahl, lädt `equipmentIds` mit dem Tauchgang und speichert Blei → T30.2, T30.3 grün. Ersetzt ein Import einen Tauchgang, bleibt das Blei (wie Notizen und Bewertung).
- [x] Einstellungen: Abschnitt „AUSRÜSTUNG“ und Seite „Ausrüstung hinzufügen/bearbeiten“ (`/settings/equipment/…`, ohne Tab-Leiste) mit Art, Bezeichnung, Notiz, „Standard“, Löschen über das Menü → T30.4–T30.6 grün.
- [x] Formular: Feld „Blei (kg)“, Hinweis „Zuletzt bei …“ mit „Übernehmen“ (`lastWeightAt`, aktualisiert sich beim Ändern des Tauchplatzes), Filter-Chips für die Ausrüstung; Detail: Abschnitt „AUSRÜSTUNG“ → T31.1–T31.5 grün.
- [x] Logbuch: Import-Vorschau meldet die Ids der gespeicherten Tauchgänge (`recentlyImportedProvider`); die Liste hebt sie 3 s hervor (Hintergrund, Rand links, „Neu“, vorgelesen „Neu importiert“), scrollt zum ersten, blendet in 600 ms über (ohne bei „Animationen reduzieren“) und beendet die Markierung beim Tab-Wechsel → T32.1, T32.2 grün.
- Testkorrekturen: T30.2 sortierte „apeks“/„Aqualung“ falsch erwartet (p vor q), jetzt „apeks“/„Mares“; T31.4 prüft beim Link „Ausrüstung anlegen“ die geöffnete Seite statt des Pfads, weil sie per `push` über dem Formular liegt.
- Gesamt: `flutter test` 472/472, `flutter analyze` ohne Befund, Debug-APK baut. Noch nicht auf dem Handy angesehen.

## T33: Release-APK mit eigenem Schlüssel (security.md S, A3; ADR 0005)

Die Release-APK wird bisher mit dem Debug-Schlüssel signiert. Neu: eigener Upload-Schlüssel, nur auf dem PC (nie in der CI), Pfad und Passwörter in `android/key.properties` (in `.gitignore`), Keystore außerhalb des Repos. Fehlt die Datei, bricht **nur das Packen** eines Release-Builds mit einem Hinweis auf die Anleitung ab; Debug-Builds und die Manifest-Prüfung der CI (`processReleaseMainManifest`) laufen weiter.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T33.1 | `android/app/build.gradle.kts` | gelesen | Build-Typ `release` nutzt `signingConfigs.getByName("release")`, nicht `"debug"` | ✅ 2026-11-23: rot, noch der Debug-Schlüssel |
| T33.2 | dito | gelesen | Signatur `release` liest `storeFile`, `storePassword`, `keyAlias`, `keyPassword` aus `rootProject.file("key.properties")` | ✅ 2026-11-23: rot, fehlt |
| T33.3 | ohne `key.properties` | gelesen | `GradleException` mit Verweis auf `docs/entwickler/android-release-einrichtung.md`, ausgelöst in `doFirst` (beim Packen, nicht beim Konfigurieren); die Anleitung existiert | ✅ 2026-11-23: rot, fehlt |
| T33.4 | `android/.gitignore` | gelesen, `git check-ignore` | `key.properties`, `**/*.jks`, `**/*.keystore` ausgeschlossen | ✅ 2026-11-23: schon grün (Absicherung) |
| T33.5 | von Hand auf dem PC | `flutter build apk --release` ohne bzw. mit `key.properties`; `gradlew :app:processReleaseMainManifest` | ohne: Abbruch mit Hinweis; mit: `apksigner verify --print-certs` zeigt das eigene Zertifikat; Manifest-Prüfung läuft ohne Schlüssel | ✅ 2026-11-23: ohne Schlüssel Abbruch in `:app:packageRelease` mit Hinweis, Manifest-Prüfung ok; mit Wegwerf-Schlüssel (danach gelöscht) signiert, `key.properties` von Git ignoriert |

Abgenommen am 2026-11-23.

Test: `test/tool/android_signing_test.dart`. Nach dem Anlegen des Schlüssels kommt der SHA-256-Fingerabdruck des Zertifikats in die README (security.md, „Keine Prüfanleitung für die APK“). **Wichtig:** Eine mit dem Debug-Schlüssel installierte App lässt sich nicht durch die Release-APK ersetzen; vorher „Logbuch sichern“, App deinstallieren, Release-APK installieren, „Logbuch wiederherstellen“.

**Umgesetzt (Phase 50, 2026-11-23), T33:**
- [x] `build.gradle.kts`: Signatur `release` aus `android/key.properties`, Build-Typ `release` nutzt sie; ohne Datei bricht nur das Packen ab (`doFirst` an `validateSigningRelease`, `packageRelease`, `bundleRelease`) → T33.1–T33.3 grün, T33.4 weiter grün.
- [x] Anleitung `docs/entwickler/android-release-einrichtung.md` (PKCS12-Keystore außerhalb des Repos, Fingerabdruck, Umstieg von der Debug-App über Sichern/Wiederherstellen).
- [x] T33.5 von Hand geprüft (siehe Tabelle).
- [x] 2026-11-27: Schlüssel vom Nutzer erzeugt (PKCS12, RSA 4096, Alias `divedown`), SHA-256 `83:4A:…:27:E5` in der README unter „Android-APK prüfen“ und in der Anleitung §8. Release-APK vom Nutzer mit `key.properties` gebaut, `apksigner verify --print-certs` zeigt genau diesen SHA-256 (Build-Tools 36.0.0).
- Offen beim Nutzer: S25 von der Debug-App umstellen (§6). Die Registrierung bei Google ist in der Schweiz noch nicht Pflicht (korrigiert 2026-11-27, Anleitung §8); sie kommt, sobald Google es verlangt, über die Android Developer Console, nicht über „App erstellen“ in der Play Console.

## T34: iOS-Builds mit Xcode 27 (ITMS-90725, Mail von Apple vom 2026-11-24)

Build 85 wurde mit Xcode 26 (iOS 26.2 SDK) gebaut. Ab April 2027 nimmt App Store Connect nur noch Builds mit Xcode 27 / iOS-27-SDK an. GitHub bietet seit Oktober 2026 das Runner-Image `xcode-27` (macOS 27, Xcode 27) an. Die Umstellung wird zuerst auf einem Branch `ci/xcode-27` in der CI geprüft (der iOS-Job läuft auf `ci/*`), erst danach geht sie nach `main`.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T34.1 | `ci.yml` (Job `ios`), `ios-release.yml` (Job `testflight`) | gelesen | `runs-on: xcode-27` | ✅ 2026-11-24: rot, `macos-15` |
| T34.2 | dito | gelesen | Schritt „Select Xcode 27“ ruft `tool/ci/select_xcode.sh` | ✅ 2026-11-24: rot, „Select Xcode 26“ |
| T34.3 | `tool/ci/select_xcode.sh` | gelesen | wählt `/Applications/Xcode_27*`, bricht ohne mit „No Xcode 27“ ab, kein Xcode 26 mehr | ✅ 2026-11-24: rot, wählt Xcode 26 |
| T34.4 | Branch `ci/xcode-27` gepusht | CI-Lauf | Job `ios` grün: Build für das Gerät ohne Signatur, Simulator-Integrationstests, XCTest; Protokoll zeigt Xcode 27 und iOS-SDK 27 | ❌ 2026-11-24, Lauf 45350250592: Xcode 27.2 (27B52), SDK 27.2, Gerätebuild grün; Integrationstest `eon_core_parse_test` zweimal über dem Zeitlimit (kalter Simulator-Build mit Xcode 27 > 7 min, mit Xcode 26 3,7 min; der abgebrochene xcodebuild lief weiter und blockierte den zweiten Versuch). Behoben: eigener Schritt „Simulator build“ vor den Tests, `pkill -f xcodebuild` vor dem zweiten Versuch. ✅ 2026-11-24, Lauf 45354798066: alle Jobs grün (Android erst im zweiten Versuch, Maven Central antwortete „429 Too Many Requests“) |

Abgenommen am 2026-11-24.

Test: `test/tool/xcode_version_test.dart`. T19.12 erlaubt für den iOS-Job jetzt `macos-…` oder `xcode-…` als Runner (vorher nur `macos-…`).

**Umgesetzt (2026-11-24), T34:**
- [x] `ci.yml` (Job `ios`) und `ios-release.yml` laufen auf `xcode-27`, `select_xcode.sh` wählt Xcode 27 → T34.1–T34.3 grün.
- [x] Eigener Schritt „Simulator build“ vor den Integrationstests, `pkill -f xcodebuild` vor dem zweiten Versuch → T34.4 grün (Xcode 27.2, SDK 27.2).
- Der nächste TestFlight-Build wird mit dem iOS-27-SDK gebaut; die Warnung ITMS-90725 entfällt dann.

## T35: Feedback in der App (ui-spec §5.14, Wunsch vom 2026-11-24)

Entschieden am 2026-11-24: zwei Einträge unter „Hilfe“, Diagnose-Protokoll wählbar (Standard an), nur E-Mail an `divedown-app@proton.ch`. Die App sendet nichts selbst (keine Internet-Berechtigung), sie öffnet einen Mail-Entwurf. Dafür vorgesehen: Paket **`flutter_email_sender` 11.2.0** (Apache-2.0, GPL-3-verträglich; Uploader nicht verifiziert; öffnet unter Android die Mail-App per Intent, unter iOS `MFMailComposeViewController`). Lizenzen der Unterpakete und das zusammengeführte Android-Manifest (keine INTERNET-Berechtigung, T14.4) werden beim Einbau geprüft; besteht eines davon nicht, bauen wir den Entwurf über die eigenen Plattform-Kanäle.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T35.1 | Text und Gerätedaten (Kopf des Diagnose-Protokolls) | `buildFeedbackMail` | an `divedown-app@proton.ch`; Betreff „DiveDown: Fehler“ bzw. „DiveDown: Verbesserungsvorschlag“; Text ohne Leerraum am Rand, Leerzeile, `--`, „DiveDown 1.0.0 (Build 85)“, „iOS 27.1 · iPhone17,1“, „libdivecomputer 0.10.0“; Anhang unverändert durchgereicht | ✅ 2026-11-24: rot wegen `UnimplementedError` |
| T35.2 | Einstellungen | angezeigt | unter „HILFE“: „Fehler melden“, „Verbesserung vorschlagen“, dann „Diagnose-Logs teilen“ | ✅ 2026-11-24: rot, Einträge fehlen |
| T35.3 | Protokoll mit einer Zeile; bzw. leer | „Fehler melden“ | ohne Text Fehlermeldung und keine Mail; Schalter „Diagnose-Protokoll anhängen“ an, Hinweistexte aus §5.14; Mail mit Text, Gerätedaten und Anhang `DiveDown-Diagnose-<Datum>.txt` (Inhalt wie „Diagnose-Logs teilen“); Schalter aus → kein Anhang; leeres Protokoll → kein Schalter, kein Anhang; „Protokoll ansehen“ öffnet §5.13; nach der Mail bleibt die Seite mit dem Text offen | ✅ 2026-11-24: rot, Seite fehlt |
| T35.4 | – | „Verbesserung vorschlagen“ | ohne Text „Bitte beschreibe deine Idee kurz.“; Mail mit eigenem Betreff, ohne Anhang und ohne Schalter | ✅ 2026-11-24: rot, Seite fehlt |
| T35.5 | keine Mail-App | „Mail vorbereiten“ | Dialog „Keine Mail-App gefunden“ / „Schreib an divedown-app@proton.ch.“; „Adresse kopieren“ legt die Adresse in die Zwischenablage, Snackbar „Adresse kopiert“ | ✅ 2026-11-24: rot, Seite fehlt |
| T35.6 | von Hand auf dem S25 Ultra | „Fehler melden“ mit Protokoll | Gmail (o. ä.) öffnet sich mit Empfänger, Betreff, Text und Anhang | ✅ 2026-11-24: vom Nutzer am S25 Ultra geprüft, Mail-App öffnet den Entwurf mit Anhang („Hat funktioniert, Anhang ist dabei“) |

Abgenommen am 2026-11-24.

Tests: `test/domain/feedback/feedback_mail_test.dart` (T35.1), `test/features/settings/feedback_test.dart` (T35.2–T35.5). Stubs: `domain/feedback/feedback_mail.dart` (`buildFeedbackMail`, `FeedbackMailer`), `feedbackMailerProvider`. Der Dateiname des Anhangs folgt dem bestehenden „Diagnose-Logs teilen“ (`DiveDown-Diagnose-<Datum>.txt`), §5.14 ist entsprechend angepasst.

**Umgesetzt (2026-11-24), T35:**
- [x] Neue Abhängigkeit `flutter_email_sender` 11.2.0 mit `…_method_channel` 2.0.1, `…_platform_interface` 1.1.0, `…_linux` 1.0.0, `…_web` 1.0.1, `…_windows` 1.0.0: alle Apache-2.0 (LICENSE-Dateien im Pub-Cache geprüft), dazu `plugin_platform_interface` und `ffi` (BSD-3) sowie `url_launcher` (schon vorhanden). Zusammengeführtes Release-Manifest: keine INTERNET-Berechtigung (`check_android_manifest.dart` OK), neu nur der Provider `${applicationId}.file_provider` für den Anhang.
- [x] `buildFeedbackMail` → T35.1 grün. `EmailSenderFeedbackMailer` übergibt den Anhang direkt aus dem Speicher (`EmailAttachment.data`); jede Ausnahme des Pakets gilt als „keine Mail-App“.
- [x] Seiten „Fehler melden“ und „Verbesserung vorschlagen“ (`/feedback/bug`, `/feedback/idea`, ohne Tab-Leiste), Einträge unter „HILFE“ → T35.2–T35.5 grün.
- Testkorrektur: T23.12 scrollt vor dem Tippen auf „Datenschutzerklärung“ und „Quellcode“ (`ensureVisible`), weil die Links durch die zwei neuen Zeilen unter 1600 px liegen.
- Gesamt: `flutter test` 489/489, `flutter analyze` ohne Befund, Format sauber, Debug-APK baut. T35.6 am Handy vom Nutzer geprüft.

## T36: Hauptaktion über der Tastatur (ui-spec §4, §5.4, §5.11, §5.14; Test am iPhone vom 2026-11-26)

Fehler aus dem Test am iPhone: In „Fehler melden“ und „Verbesserung vorschlagen“ verdeckt die Tastatur den Knopf „Mail vorbereiten“. Unter iOS hat ein mehrzeiliges Feld keine Taste, die die Tastatur schließt (Return macht eine neue Zeile), und es gibt keine Zurück-Taste wie unter Android. Die Nachricht lässt sich also nicht abschicken.
Ursache: Der Knopf liegt in `Scaffold.bottomNavigationBar`. Flutter verkleinert für die Tastatur nur den `body`. Betroffen sind alle Seiten auf dem Root-Navigator (ohne Tab-Leiste) mit Knopf unten: Feedback und „Ausrüstung hinzufügen/bearbeiten“. „Manuell eintragen“ liegt in der Tab-Leiste; dort schiebt das äußere `Scaffold` schon alles über die Tastatur.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T36.1 | iOS, 390 × 844, „Fehler melden“ | Text eingeben, Tastatur (336 px) offen | „Mail vorbereiten“ (mind. 56 px hoch) ganz über der Tastatur; Antippen öffnet den Entwurf | ✅ 2026-11-26: rot, Knopf endet bei y = 836 statt ≤ 508 |
| T36.2 | dito, „Verbesserung vorschlagen“ | dito | dito | ✅ 2026-11-26: rot, dito |
| T36.3 | dito, „Manuell eintragen“ | „Dauer“ eingeben, Tastatur offen | „Speichern“ über der Tastatur | ✅ 2026-11-26: schon grün (Absicherung, Seite in der Tab-Leiste) |
| T36.4 | dito, „Ausrüstung hinzufügen“ | „Bezeichnung“ eingeben, Tastatur offen | „Speichern“ über der Tastatur | ✅ 2026-11-26: rot, Knopf endet bei y = 836 |
| T36.5 | die vier Seiten, Tastatur offen | Seite nach oben wischen | Feld verliert den Fokus, die Tastatur schließt sich | ✅ 2026-11-26: rot, Fokus bleibt |
| T36.6 | von Hand am iPhone (TestFlight) | „Fehler melden“, Text tippen, „Mail vorbereiten“ | Knopf sichtbar über der Tastatur, Mail-Entwurf öffnet sich; Wischen schließt die Tastatur | ✅ 2026-11-27: vom Kollegen am iPhone geprüft („funktioniert soweit“); dabei die falsche Adresse gefunden → T41 |

**Umgesetzt (2026-11-26), T36:**
- [x] `lib/app/bottom_action.dart`: `BodyWithBottomAction` legt die Hauptaktion im `body` unter den scrollbaren Inhalt, sodass sie mit der Tastatur nach oben wandert; Feedback und Ausrüstung nutzen es → T36.1, T36.2, T36.4 grün.
- [x] `keyboardDismissBehavior: onDrag` an den Listen von Feedback, Ausrüstung und „Manuell eintragen“ → T36.5 grün, T36.3 weiter grün.
- Gesamt: `flutter test` 497/497, `flutter analyze` ohne Befund, Format sauber. T36.6 steht noch aus (nächster TestFlight-Build).

Test: `test/features/keyboard_actions_test.dart` (alle mit `TargetPlatform.iOS`, Tastatur über `tester.view.viewInsets`).

**Review (Phase 60, 2026-11-26, `review.md`):** keine kritischen Befunde. Tests zu den wichtigen Befunden, alle rot gesehen:
- W1: `health_import_test.dart` „T6.9 any other error also ends the search“: ✅ rot, `StateError` unbehandelt, Suche bleibt hängen.
- W3: `health_dive_mapper_test.dart` „T6.3 readings after the end are dropped“: ✅ rot, Sample bei 130 s trotz Ende 100 s.
- N4: T6.10 prüft zusätzlich `Semantics(enabled: false)`: ✅ rot, Zustand fehlt.
- W2 (Tiefenabfrage scheitert → als „ohne Tiefe“ gezählt) betrifft nur die Swift-Seite; Dart behandelt `query_failed` schon als `HealthReadFailure` (T6.2). Nachweis über T6.13 (Zeichenkette im Swift-Code) und die CI-Kompilierung.

**Review-Befunde behoben (2026-11-26):**
- [x] W1: `_search` fängt jeden Fehler, zeigt „Apple Health konnte nicht gelesen werden.“ mit „Erneut versuchen“ und protokolliert nur den Typ → Test grün.
- [x] W2: Scheitert in Swift die Tiefenabfrage, kommt `query_failed` (→ `HealthReadFailure`) statt eines leeren Workouts; Temperatur und Puls bleiben bei einem Fehler leer. Nachweis: CI-Kompilierung.
- [x] W3: `mapHealthDive` verwirft Tiefenwerte nach dem Ende → Test grün.
- [x] N2: ui-spec §5.10 beschreibt den Ablauf mit der Berechtigung beim Suchen und die Begründung. N3: Kanalname und Inhalt oben korrigiert. N4: deaktivierte Kachel mit `Semantics(enabled: false)` → Test grün. N5: Zeitraum während der Suche gesperrt.
- [x] Ins Repo: `docs/entwickler/apple-watch-test.md` (Anleitung für T6.14), `ios-release-einrichtung.md` §9 (Profil mit HealthKit erneuern, Review Notes).
- Bewusst offen: N1 (ohne Zeitzone im Workout gilt die Zeitzone des Telefons beim Import, z. B. nach der Heimreise; die Watch speichert sie bei „Tiefe“ in der Regel), N6 (weitere Randfälle in Tests), N7 (Pulsachse ohne Einheit, die Legende „Puls“ und das Werte-Feld „/min“ nennen sie), N8.
- Gesamt: `flutter test` 532/532, `flutter analyze` ohne Befund, Format sauber.

**CI-Lauf 45898807045 (2026-11-26), Gerätebuild rot:** `'underwaterDiving' is only available in iOS 17.0 or newer` (`HealthDiveChannel.swift:93`). Unter iOS 16 lassen sich Tauch-Trainings nicht vom Rest unterscheiden, deshalb gilt der Import ab iOS 17 (Kachel: „Benötigt iOS 17 oder neuer.“). Wer eine Watch Ultra mit aktuellem watchOS nutzt, hat ohnehin iOS 17 oder neuer. Tests: T6.10 und T6.13 (keine iOS-16-Prüfung mehr im Swift-Code) rot gesehen, danach grün.
- ✅ CI-Lauf 45900422619 (2026-11-26, Commit `0fe2540`): alle Jobs grün, iOS-Gerätebuild und Simulator-Build mit `HealthDiveChannel.swift` (Xcode 27), Integrationstests und Swift-Unit-Tests. Abgenommen zum Mergen (Review ohne kritische Befunde). Offen: T6.14 am Gerät mit der Watch Ultra.

**Release-Lauf 45910791826 (2026-11-27):** Signieren und Bauen grün (das Profil enthält HealthKit), der Upload abgelehnt mit ITMS-90683: Apple verlangt `NSHealthUpdateUsageDescription` für jede App mit HealthKit-Entitlement, auch wenn sie nur liest. Entschieden am 2026-11-27: Text ergänzen („DiveDown schreibt nichts in Apple Health. Apple verlangt diesen Hinweis für alle Apps mit Zugriff auf Apple Health.“), Schreibzugriff wird weiter nie angefragt. T6.13 erwartet jetzt den Text (✅ rot gesehen, dann grün), T20.2 verbietet den Schlüssel nicht mehr; security.md §4 angepasst.
- ✅ Release-Lauf 45952636586 (2026-11-27, `main` `52a4475`): signiert, gebaut und zu TestFlight hochgeladen, mit Apple-Health-Import und dem Text `NSHealthUpdateUsageDescription`. CI auf `main` grün (Lauf 45947909972, Android im zweiten Versuch wegen Maven Central 429). Offen: T6.14 am Gerät mit der Watch Ultra, T36.6.

## T37: Ebenen im Profil (ui-spec §6, Wunsch vom 2026-11-27)

Rückmeldung: „NDL“ ändert im Diagramm nichts (der EON Core schickt keine Nullzeit), „SAC“ ist nicht verständlich. Entschieden am 2026-11-27: NDL entfällt, „Luft“ → „Flaschendruck“, „SAC“ → „Luftverbrauch“; Temperatur und Puls bleiben (Puls nur mit Pulswerten, also bei der Apple Watch). Die NDL bleibt im Werte-Feld, wenn sie in den Daten steht. Die Kachel „Ø-SAC“ im Detail bleibt unverändert.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T37.1 | Tauchgang mit Druck-Samples, Temperatur und NDL | Detail | Chips genau „Temperatur“, „Flaschendruck“, „Luftverbrauch“ (kein „NDL“); NDL weiter im Werte-Feld | ✅ 2026-11-27: rot, Chips „Luft“, „NDL“, „SAC“ |
| T37.2 | dito, Temperatur und Flaschendruck an | „Luftverbrauch“ antippen | Hinweis „Höchstens zwei Werte mit eigener Achse. „Temperatur“ ist jetzt aus.“, an sind Flaschendruck und Luftverbrauch | ✅ 2026-11-27: rot, Chip „Luftverbrauch“ fehlt |
| T37.3 | geschätzte Luft (nur Start- und Enddruck) | Detail | „Flaschendruck (geschätzt)“, kein „Luftverbrauch“ (T22.11 angepasst) | ✅ 2026-11-27: rot, Chip heißt noch „Luft (geschätzt)“ |

Tests: `test/features/logbook/profile_chart_test.dart` (Gruppe T37, T22.10 und T22.11 auf die neuen Namen), `heart_rate_test.dart` (kein Flaschendruck bei der Watch).


**Umgesetzt (2026-11-27), T37:**
- [x] `profile_chart.dart`: Ebene und Band „NDL“ entfernt (der Wert bleibt im Werte-Feld), Chips „Flaschendruck“, „Flaschendruck (geschätzt)“, „Luftverbrauch“ (`app_de.arb`, Schlüssel `chipNdl` entfällt) → T37.1–T37.3 grün. Das Farbtoken `ndl` bleibt im Theme (ui-spec §1).
- Gesamt: `flutter test` 540/540, `flutter analyze` ohne Befund. Noch nicht am Handy angesehen.

## T38: Begrüßung und gemerkte Ebenen (ui-spec §5.1, §6; 2026-11-27)

Gefunden beim Durchsehen: Die Begrüßung verspricht „weitere Taucher“, obwohl es seit 2026-11-22 nur einen gibt; die Ebenen im Profil werden entgegen ui-spec §6 („Zustand wird gemerkt“) nicht gemerkt. Abgenommen vom Nutzer am 2026-11-27.

Regel fürs Merken: Gespeichert werden die eingeschalteten Ebenen (`app_meta` `profile_layers`, z. B. `pressure,consumption`). Beim Öffnen gelten die gespeicherten, soweit der Tauchgang sie hat; fehlt der Flaschendruck und gibt es Puls, tritt der Puls an seine Stelle (wie beim Standard, T6.11). Nichts gespeichert → Standard (Temperatur und Flaschendruck bzw. Puls). Alles aus bleibt aus.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T38.1 | erster Start | Begrüßung | „Wer taucht? Den Namen kannst du später in den Einstellungen ändern.“ | ✅ 2026-11-27: rot, alter Text |
| T38.2 | `DriftAppSettings` | speichern, lesen | ohne Wahl `null`; Liste in Reihenfolge; leer bleibt leer; unbekannte Namen (z. B. `ndl`) werden übersprungen | ✅ 2026-11-27: rot wegen `UnimplementedError` |
| T38.3 | zwei Tauchgänge mit Sender | bei A „Luftverbrauch“ einschalten, B öffnen, App neu starten | bei B und nach dem Neustart an: Flaschendruck und Luftverbrauch | ✅ 2026-11-27: rot, B zeigt wieder Temperatur und Flaschendruck |
| T38.4 | gespeichert Flaschendruck + Luftverbrauch; Tauchgang mit geschätzter Luft | Detail | nur „Flaschendruck (geschätzt)“ an | ✅ 2026-11-27: rot wegen `UnimplementedError` |
| T38.5 | gespeichert Temperatur + Flaschendruck; Watch-Tauchgang | Detail | Temperatur und Puls an | ✅ 2026-11-27: rot wegen `UnimplementedError` |
| T38.6 | gespeichert: nichts | Detail | kein Chip an | ✅ 2026-11-27: rot wegen `UnimplementedError` |

Tests: `test/features/onboarding/welcome_test.dart` (T38.1), `test/data/local/settings_data_test.dart` (T38.2), `test/features/logbook/profile_chart_test.dart` Gruppe T38 (T38.3–T38.6). Stubs: `ProfileLayer`, `AppSettings.profileLayers`/`setProfileLayers`.


**Umgesetzt (2026-11-27), T38:**
- [x] Begrüßung: „Wer taucht? Den Namen kannst du später in den Einstellungen ändern.“ → T38.1 grün.
- [x] `ProfileLayer` (domain), `DriftAppSettings.profileLayers`/`setProfileLayers` (`app_meta` `profile_layers`, unbekannte Namen übersprungen), `profileLayersProvider` → T38.2 grün.
- [x] `ProfileChart` liest die gemerkte Wahl (Regel oben), Antippen speichert sie; gilt auch im Vollbild → T38.3–T38.6 grün, T22.10/T22.11, T37 und T6.11 weiter grün.
- Gesamt: `flutter test` 546/546, `flutter analyze` ohne Befund.

## T39: Statistik (ui-spec §5.15, Wunsch vom 2026-11-27)

Abgenommen am 2026-11-27 (mit tiefstem Tauchgang; „es fehlt nichts“). Rechnung rein in Dart (`lib/domain/metrics/logbook_stats.dart`), Seite `lib/features/logbook/statistics_screen.dart` unter `/logbook/statistics`.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T39.1 | Tauchgänge 2025/2026, mit und ohne Temperatur, Gleichstände | `logbookStats` | Anzahl, Summe der Dauer; tiefster, längster, kältester (Gleichstand: früherer; Kälte nur mit Temperatur); pro Jahr aufsteigend |✅ 2026-11-27: rot wegen `UnimplementedError` |
| T39.2 | „Elphinstone“ 3×, „ elphinstone “ 1×, 6 weitere Plätze, Tauchgänge ohne Platz | `logbookStats` | höchstens 5 Plätze, Elphinstone mit 4 in der Schreibweise des neuesten; Gleichstand: zuletzt besucht zuerst; ohne Platz zählt nicht |✅ 2026-11-27: rot wegen `UnimplementedError` |
| T39.3 | 12 Tauchgänge mit Druck und Größe, 2 ohne | `logbookStats` | SAC-Verlauf: die letzten 10 mit Wert, älteste zuerst |✅ 2026-11-27: rot wegen `UnimplementedError` |
| T39.4 | keine Tauchgänge | `logbookStats`; Seite | leer; Text „Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.“ |✅ 2026-11-27: rot wegen `UnimplementedError` bzw. Seite fehlt (Route unbekannt) |
| T39.5 | Logbuch mit Tauchgängen | Kachel antippen | Seite „Statistik“, Tab-Leiste bleibt; Überblick mit Werten, „Länder 2“ (aus `visitedCountriesProvider`); „Tiefster Tauchgang“ antippen öffnet ihn |✅ 2026-11-27: rot, Antippen bleibt auf `/logbook`, kein „Statistik öffnen“ |
| T39.6 | Tauchgänge 2025 und 2026 | Seite | Jahre mit Zahlen; vorgelesen „2026: 3 Tauchgänge“ |✅ 2026-11-27: rot, Seite fehlt |
| T39.7 | Tauchplätze, SAC | Seite | „TAUCHPLÄTZE“ mit „3×“; Luftverbrauch „Ø … · zuletzt …“; mit weniger als zwei Werten der Hinweistext |✅ 2026-11-27: rot, Seite fehlt |
| T39.8 | Tauchgang mit zwei Flaschen, ein gelöschter | `listWithTanksForDiver` | nur der nicht gelöschte, mit allen Flaschen, ohne Samples | ✅ 2026-11-27: rot wegen `UnimplementedError` (beim Umsetzen gefunden: die Logbuch-Liste lädt keine Flaschen, der Luftverbrauch blieb leer) |

Tests: `test/domain/metrics/logbook_stats_test.dart` (T39.1–T39.4), `test/features/logbook/statistics_test.dart` (T39.4–T39.7). Stub: `logbookStats`.

**Umgesetzt (2026-11-27), T39:**
- [x] `logbookStats` (Rekorde mit Gleichstand-Regel, Kälte nur mit Temperatur, Jahre, Top 5 Plätze, SAC-Verlauf der letzten 10) → T39.1–T39.4 grün; dazu der Randfall „keine Temperatur → kein kältester Tauchgang“ (rot gesehen, dann grün).
- [x] `DriftDiveRepository.listWithTanksForDiver` (Flaschen aller Tauchgänge in einer Abfrage), `statisticsDivesProvider` → T39.8 grün.
- [x] Seite `/logbook/statistics` (in der Tab „Logbuch“): Überblick, Rekorde öffnen den Tauchgang, Balken pro Jahr (je Zeile ein eigener Eintrag für den Screenreader), Tauchplätze, Luftverbrauch als Linie mit „Ø … · zuletzt …“ bzw. Hinweis; Kacheln im Logbuch öffnen sie („Statistik öffnen“) → T39.5–T39.7 grün.
- Gesamt: `flutter test` 558/558, `flutter analyze` ohne Befund, Format sauber. Noch nicht am Handy angesehen.

## T40: Sichtweite, Strömung, Tauchgangsart (ui-spec §5.3, §5.4; Wunsch vom 2026-11-27)

Abgenommen am 2026-11-27: Sichtweite in 4 Stufen mit Metern, Strömung in 4 Stufen als Chips, Tauchgangsart mit Mehrfachauswahl (Riff, Wrack, Steilwand, Höhle, Nacht, See, Ausbildung, Drift), Vorschlag „Zuletzt bei …“ für alle drei in einer Zeile. Schema v3: Spalten `dives.visibility`, `dives.current_strength`, `dives.kinds` (Namen, durch Komma getrennt). Fixture `test/fixtures/db/schema_v2.sql` (vor der Änderung aus dem Code erzeugt).

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T40.1 | Datenbankdatei in Schema v2 mit Tauchgang #7 (6 kg Blei) | öffnen | Migration auf v3: Tauchgang unverändert, Bedingungen leer und speicherbar; `user_version` 3 | ✅ 2026-11-27: rot, Werte werden nicht gespeichert |
| T40.2 | Tauchgang mit „sehr gut“, „stark“, Wrack + Nacht | speichern, laden, auflisten, ohne Angaben neu speichern | gleich zurück, auch in der Liste die Arten; danach leer | ✅ 2026-11-27: rot, dito |
| T40.3 | importierter Tauchgang mit Bedingungen | gleiche Kennung, andere Daten, bestätigt | Messwerte ersetzt, Bedingungen bleiben | ✅ 2026-11-27: rot, dito |
| T40.4 | Tauchgänge an Elphinstone mit/ohne Bedingungen, ein gelöschter | `lastConditionsAt` | neuester mit mindestens einer Angabe (Name ohne Groß-/Kleinschreibung oder Katalog-ID); ausgenommener und gelöschte zählen nicht; sonst null | ✅ 2026-11-27: rot wegen `UnimplementedError` |
| T40.5 | Formular-Entwurf | `fromDive`, `toDive` | Bedingungen übernommen bzw. gesetzt; ohne Angaben leer | ✅ 2026-11-27: rot, Felder werden nicht übernommen |
| T40.6 | neues Formular | Chips wählen, speichern | Überschriften und alle 16 Chips; je eine Sichtweite und Strömung (nochmal Antippen hebt auf), mehrere Arten; gespeichert | ✅ 2026-11-27: rot, Felder fehlen |
| T40.7 | früherer Tauchgang an Elphinstone mit Sicht gut, Strömung leicht, Riff | Tauchplatz „Elphinstone“ | „Zuletzt bei Elphinstone: Sicht gut · Strömung leicht · Riff“, „Übernehmen“ setzt alle drei, dann weg; anderer Platz oder schon etwas gewählt → keine Zeile | ✅ 2026-11-27: rot, Zeile bzw. Chips fehlen |
| T40.8 | Tauchgang mit „sehr gut“, „keine“, Wrack + Nacht; bzw. ohne | Detail | „BEDINGUNGEN“, „Sicht sehr gut (> 20 m) · keine Strömung“, „Wrack · Nacht“; ohne Angaben kein Abschnitt | ✅ 2026-11-27: rot, Abschnitt fehlt |

Tests: `test/data/local/conditions_data_test.dart` (T40.1–T40.4), `test/domain/dive/conditions_draft_test.dart` (T40.5), `test/features/logbook/conditions_dive_test.dart` (T40.6–T40.8). Stubs: Enums `WaterVisibility`, `WaterCurrent`, `DiveKind`, Felder an `Dive` und `ManualDiveDraft`, `DiveRepository.lastConditionsAt`; Texte schon in `app_de.arb`.


**Umgesetzt (2026-11-27), T40:**
- [x] Schema v3 mit Migration (`onUpgrade` `from < 3`: Spalten `visibility`, `current_strength`, `kinds`), `database.g.dart` mit `build_runner` neu erzeugt → T40.1 grün. Speichern/Laden, Arten in fester Reihenfolge, unbekannte Namen übersprungen → T40.2 grün. Ersetzt ein Import den Tauchgang, bleiben die Bedingungen → T40.3 grün.
- [x] `lastConditionsAt` über die gemeinsame Abfrage `_newestAtSite` (gleiche Regeln wie beim Blei) → T40.4 grün; Entwurf übernimmt die drei Felder → T40.5 grün.
- [x] Formular: Abschnitte „Sichtweite“, „Strömung“ (`ChoiceChip`, nochmal Antippen hebt auf), „Tauchgangsart“ (`FilterChip`) unter dem Wassertyp, Vorschlag „Zuletzt bei …“ · „Übernehmen“ solange nichts gewählt ist → T40.6, T40.7 grün. Detail: Abschnitt „BEDINGUNGEN“ vor „AUSRÜSTUNG“ → T40.8 grün.
- Testkorrekturen: T30.1 erwartet nach der Migration jetzt `latestSchemaVersion` (läuft bis v3) statt fest 2. Das Formular ist länger, deshalb öffnen `equipment_dive_test.dart` und `conditions_dive_test.dart` es mit 2400 px Höhe (Felder außerhalb des Bildes baut die Liste nicht). In `conditions_dive_test.dart` schließt `_site` die Tastatur und `_tap` wartet, bis das Scrollen fertig ist.
- Gesamt: `flutter test` 568/568, `flutter analyze` ohne Befund, Format sauber. Noch nicht am Handy angesehen. Sicherungen aus v2 werden beim Wiederherstellen auf v3 migriert (Schema ≤ aktuelles, T11.4).

**Review (Phase 60, 2026-11-27, `review.md`, T7.3 und T37–T40):** keine kritischen Befunde; Migration v1/v2 → v3 und Wiederherstellen alter Sicherungen ohne Befund. Tests zu den Befunden:
- W1 (gemerkte Ebenen, Detail hinter dem Vollbild zeigt alte Auswahl): `profile_chart_test.dart` „a choice in full screen shows in the detail behind it“: ✅ rot, Detail zeigt nur „Flaschendruck“.
- W2 (Statistik ohne Fehlerzustand, ui-spec §4): `statistics_test.dart` T39.9: ✅ rot, Fehlertext fehlt.
- N1 (Sicherung aus Schema v2 in der v3-App): `logbook_backup_test.dart` „a backup from schema v2 restores into this app“: sofort grün (Absicherung).
- [x] W1: `ProfileChart` hat keine eigene Auswahl mehr, nur noch die gemerkte (`profileLayersProvider`); Detail und Vollbild stimmen immer überein → Test grün.
- [x] W2: Statistik mit Fehlerzustand (Icon, „Die Statistik konnte nicht geladen werden.“, „Erneut versuchen“) → T39.9 grün; beim Laden bleibt die Fläche leer (lokale Abfrage, nichts flackert).
- [x] W3: Roadmap zeigt die Identitätsprüfung als erledigt; Quelle zur Android-Entwicklerverifizierung in Roadmap und Anleitung §8.
- [x] N2: Kommentare an die richtigen Klassen. Ins Repo: ADR 0004, Nachtrag mit Schema v1–v3 und der Regel „Schemaänderung = Fixture + Migrationstest + Test für alte Sicherung“.
- Bewusst offen: N3 (Statistik lädt über `logbookProvider` die Sparkline-Profile mit, bei ~500 Tauchgängen unkritisch), N4 (Umschalten streicht gemerkte Ebenen, die der Tauchgang nicht hat, z. B. Puls), N5 (SAC-Abschnitte im Painter je Frame), N6 (Statistik-SAC fehlt ohne Ø-Tiefe), N7 (`DiveColors.ndl` ungenutzt, Token bleibt), N8 (Semantik der Kacheln).
- Gesamt: `flutter test` 571/571, `flutter analyze` ohne Befund, Format sauber.

## T41: Richtige Feedback-Adresse (ui-spec §5.14; Test am iPhone vom 2026-11-27)

Fehler: Die App schickt Feedback an `divedown-app@proton.ch`. Richtig ist **`divedown-app@proton.me`**. Betroffen: `feedbackAddress` (Empfänger, Hinweistext, Dialog „Keine Mail-App“, „Adresse kopieren“), ui-spec §5.14, `docs/datenschutz.md`.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T41.1 | T35.1 und T35.3–T35.5 mit der neuen Adresse | wie dort | Mail an, Hinweistext, Dialog und kopierte Adresse: `divedown-app@proton.me` | ✅ 2026-11-27: rot, noch `proton.ch` (3 Tests) |

Tests: `test/domain/feedback/feedback_mail_test.dart`, `test/features/settings/feedback_test.dart` (Adresse ersetzt).


**Umgesetzt (2026-11-27), T41:** `feedbackAddress` = `divedown-app@proton.me`, dazu ui-spec §5.14 und `docs/datenschutz.md` (die Datenschutzerklärung auf GitHub Pages zeigt die Adresse nach dem Merge nach `main`) → T41.1 grün. Die Einträge zu T35 oben bleiben als Verlauf mit der alten Adresse stehen. Gesamt: `flutter test` alle grün, `flutter analyze` ohne Befund.

**Release 2026-11-27:** CI auf `main` grün (Lauf 45999396627, `af79f26`), iOS-Release-Lauf 46006424840 grün: signiert, gebaut und zu TestFlight hochgeladen mit T7.3 und T37–T41 (Schema v3). Noch nicht am Handy angesehen.

**Am Gerät geprüft (2026-11-27):** Build 142 aus dem internen Test von Google Play auf dem S25 Ultra vom Nutzer durchgesehen (T7.3, T37–T41): „funktioniert soweit alles“. Auf dem iPhone (TestFlight, `af79f26`) die Feedback-Mail mit der neuen Adresse `divedown-app@proton.me` geprüft (T41).

## T42: Android über den internen Test von Google Play (ADR 0005, Nachtrag 2026-11-27; security.md G6)

Entschieden am 2026-11-27: Familie und Freunde installieren DiveDown unter Android über den internen Test. Der bestehende Schlüssel `divedown` (T33) wird App-Signaturschlüssel bei Google, hochgeladen wird mit einem **eigenen, neuen Upload-Schlüssel**. Damit gibt es am PC zwei Schlüssel: die APK wird weiter mit `divedown` signiert (`android/key.properties`), das App-Bundle für Google mit dem Upload-Schlüssel (`android/upload-key.properties`). Welcher gilt, hängt am Gradle-Task: Wird ein App-Bundle gebaut (`bundle…`), nimmt der Build-Typ `release` die Signatur `upload`, sonst `release`.
Anleitung: `docs/entwickler/play-interner-test.md`.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T42.1 | `android/app/build.gradle.kts` | gelesen | Signatur `upload` liest `storeFile`, `storePassword`, `keyAlias`, `keyPassword` aus `rootProject.file("upload-key.properties")`; der Build-Typ `release` nimmt `upload`, wenn ein Task mit `bundle` gebaut wird, sonst `release` (T33.1 weiter grün) | ✅ 2026-11-27: rot, keine Signatur `upload` |
| T42.2 | dito, ohne `upload-key.properties` | gelesen | `bundleRelease` bricht in `doFirst` mit `GradleException` und Verweis auf `docs/entwickler/play-interner-test.md` ab; die Anleitung existiert; die APK braucht die Datei nicht | ✅ 2026-11-27: rot, Prüfung und Anleitung fehlen |
| T42.3 | `android/.gitignore` | gelesen, `git check-ignore` | `upload-key.properties` und `**/*.p12` ausgeschlossen (T33.4 weiter grün) | ✅ 2026-11-27: rot, beide nicht in `.gitignore` |
| T42.4 | von Hand am PC | `flutter build appbundle --release`, `flutter build apk --release` | App-Bundle mit dem Upload-Zertifikat signiert (`keytool -printcert -jarfile`); APK weiter mit `83:4A:…:27:E5`; ohne `upload-key.properties` Abbruch mit Hinweis | ✅ 2026-11-27 (teilweise): Bundle Build 142 (73 MB) vom Nutzer gebaut, `keytool -printcert -jarfile` zeigt `99:15:…:F9:0B`. Noch offen: APK nach der Gradle-Änderung erneut mit `83:4A:…` prüfen, Abbruch ohne `upload-key.properties` von Hand |
| T42.5 | von Hand in der Play Console | App angelegt, Play App Signing mit eigenem Schlüssel, Bundle im internen Test | „App-Integrität“ zeigt als App-Signaturschlüssel SHA-256 `83:4A:…:27:E5` und als Upload-Schlüssel den neuen | ✅ 2026-11-27: App mit Paketname angelegt (die Console fragt ihn beim Anlegen ab); Google hatte einen eigenen Schlüssel erzeugt (Installationsbasis 0 %), per „Schlüssel ändern“ → PEPK ersetzt. Console zeigt App-Signaturschlüssel `83:4A:…:27:E5`, Upload-Schlüssel `99:15:1C:63:B4:5E:68:83:1B:CB:DB:FE:1D:4D:D1:CD:DB:24:92:0D:09:3B:EA:16:1F:BE:1E:D8:E8:A4:F9:0B` |
| T42.6 | von Hand am S25 Ultra mit der Debug-App | Logbuch sichern, Debug-App deinstallieren, über den Testlink aus dem Play Store installieren, Logbuch wiederherstellen | alle Tauchgänge da; installierte App mit `83:4A:…:27:E5` (`adb` holt `base.apk`, `apksigner verify --print-certs`) | ✅ 2026-11-27 (Zertifikat): Debug-App deinstalliert, erster Versuch ca. 6 min nach dem Veröffentlichen scheiterte mit „Bei uns ist ein Fehler aufgetreten“ (App als „(unreviewed)“ sichtbar), nach ca. 30 min und geleertem Play-Cache installiert. `dumpsys`: versionCode 142, Installer `com.android.vending`, Splits `base` + `config.arm64_v8a`; `base.apk` mit SHA-256 `834a…27e5`. Logbuch nicht wiederhergestellt (Entscheidung des Nutzers, 2026-11-27); Wiederherstellen ist mit T11.16 am Handy geprüft. Beide Android-Schlüssel als Kopie auf `P:\IT Projekte\Sicherung-Signaturschluessel` |
| T42.7 | dito | Build `+N+1` hochladen | Update kommt über den Play Store, ohne neu zu installieren; Logbuch bleibt | ✅ 2026-11-27: Build 151 (T43) im internen Test veröffentlicht, auf dem S25 als Update über Build 142 angekommen, vom Nutzer bestätigt („Update ist da, funktioniert alles perfekt“); nicht per `adb` nachgeprüft (Handy nicht verbunden) |

**Umgesetzt (2026-11-27), T42.1–T42.3:**
- [x] `build.gradle.kts`: Signatur `upload` aus `android/upload-key.properties`; der Build-Typ `release` nimmt sie, wenn Gradle einen Task mit `bundle` baut (`flutter build appbundle` → `bundleRelease`), sonst weiter `release`. Ohne die passende Datei bricht nur das Packen ab, mit Verweis auf die jeweilige Anleitung → T42.1, T42.2 grün, T33.1–T33.4 weiter grün.
- [x] `android/.gitignore`: `upload-key.properties`, `**/*.p12` → T42.3 grün.
- [x] Anleitung `docs/entwickler/play-interner-test.md` (App anlegen, eigener App-Signaturschlüssel per PEPK, Upload-Schlüssel, Bundle, interner Test, Updates, Sichern, Umstieg des S25). Build-Nummer für Android wie bei iOS = Anzahl der Commits (`--build-number=$(git rev-list --count HEAD)`), `pubspec.yaml` bleibt bei `+1`.
- `flutter test test/tool` 35/35, `flutter analyze` ohne Befund, Format sauber, `gradlew :app:processReleaseMainManifest` liest das Skript ohne Schlüssel. Offen: T42.4–T42.7 von Hand.

## T43: Tauchgang als Bild teilen (ui-spec §5.16, security.md G7; Wunsch vom 2026-11-27)

Abgenommen am 2026-11-27: Entwurf A (Karte unten) mit verschiebbarer Karte, Größe 50–100 %, Deckkraft 0–100 % (unter 50 % weiße Schrift), Profil mit Tiefen- und Zeitachse; Ziel: im Weihnachts-Build (bis 19.12.). Keine neuen Abhängigkeiten (`file_picker` mit `FileType.image`, `share_plus`).
Aufbau: Inhalt und Achsen rein in Dart (`lib/domain/share/share_card.dart`), Lage der Karte als Wert mit Regeln (`ShareCardLayout`), **ein** Painter zeichnet Vorschau und Bild (`lib/features/logbook/share_card_painter.dart`), damit die Vorschau genau dem geteilten Bild entspricht. Seite `lib/features/logbook/share_dive_screen.dart` unter `/logbook/dive/:id/share` (Root-Navigator, ohne Tab-Leiste).

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T43.1 | Tauchgang #42 „Elphinstone“ am 14.11.2026 mit allen Feldern (Koordinaten, Notizen, Puls, NDL, Druck, Bedingungen, Taucher „Philipp“); bzw. ohne Platz, ohne Temperatur | `shareCardContent` | Titel „Elphinstone“, Zeile „14.11.2026 · #42“, Kennzahlen „18,4 m“ · „47 min“ · „23 °C“; ohne Platz „Tauchgang #42“, ohne Temperatur nur zwei Kennzahlen. Kein Text enthält Koordinaten, Notizen, Taucher, Puls oder NDL (Positivliste, security G7) | ✅ 2026-11-27: rot wegen `UnimplementedError` (`shareCardContent`) |
| T43.2 | Profile mit max. 12 m / 18,4 m / 41 m und 9 / 47 / 75 min; ohne Samples | `shareCardContent` | Tiefenmarken alle 5 m bis 15 m (0, 5, 10, 15), sonst alle 10 m (0, 10, 20 bzw. 0 … 50), „m“ an der ersten; 3–5 Zeitmarken in runden Schritten (z. B. 0, 15, 30, 45), „min“ an der letzten; Kurve aus den Samples; ohne Samples Rechteckprofil, als geschätzt markiert | ✅ 2026-11-27: rot wegen `UnimplementedError` (`shareCardContent`) |
| T43.3 | `ShareCardLayout` | Standard, Grenzen, Knöpfe, Speichern | Standard 100 % / 95 % / unten; Größe auf 0,5–1,0 und Deckkraft auf 0–1 begrenzt; Position so begrenzt, dass die Karte ganz im Bild bleibt; „Oben/Mitte/Unten“ setzen die Lage waagrecht mittig; unter 0,5 Deckkraft helle Schrift; als Text gespeichert und gelesen, Kaputtes → Standard | ✅ 2026-11-27: rot wegen `UnimplementedError` (`ShareCardLayout`) |
| T43.4 | `DriftAppSettings` | `shareCardLayout`, `setShareCardLayout` | ohne Wahl `null`; gespeicherte Lage kommt gleich zurück (`app_meta` `share_card`) | ✅ 2026-11-27: rot wegen `UnimplementedError` (`shareCardLayout`) |
| T43.5 | Tauchgang ohne bzw. mit Foto (PNG 4000 × 3000 mit eXIf-Chunk) | `renderShareImage` | PNG 1080 × 1920; **keine** Chunks `eXIf`, `tEXt`, `iTXt`, `zTXt`; ohne Foto Hintergrund `primary`; mit Foto Pixel aus dem Foto (formatfüllend, mittig) | ✅ 2026-11-27: rot wegen `UnimplementedError` (`renderShareImage`) |
| T43.6 | Foto-Datei: gültig, 60 MB, kaputt; Auswahl abgebrochen | `SharePhotoLoader` | gültig → Bild, auf höchstens 1920 px der kürzeren Seite verkleinert dekodiert; > 50 MB → `tooLarge` ohne Dekodieren; kaputt → `unreadable`; abgebrochen → `null` | ✅ 2026-11-27: rot wegen `UnimplementedError` (`loadSharePhoto`) |
| T43.7 | Bild teilen | `shareFileProvider` mit `DiveDown-2026-11-14-42.png` | Datei in `<cache>/share/`, Medientyp `image/png` (für Instagram; T11.16 weiter grün) | ✅ 2026-11-27: rot, `application/octet-stream` |
| T43.8 | Detail eines Tauchgangs | Icon „Tauchgang teilen“ | Seite „Tauchgang teilen“ ohne Tab-Leiste mit Vorschau, „Foto wählen“, Reglern „Größe“ und „Deckkraft“, Knöpfen „Oben/Mitte/Unten“ und „Teilen“; vorgelesen „Vorschau: Tauchangaben auf farbiger Fläche“ | ✅ 2026-11-27: rot, Icon „Tauchgang teilen“ fehlt |
| T43.9 | Seite offen | Regler, Knopf „Oben“, Karte ziehen; Seite schließen und wieder öffnen | Vorschau ändert sich; Lage wird gemerkt und beim nächsten Öffnen verwendet; Karte bleibt beim Ziehen im Bild | ✅ 2026-11-27: rot, Regler und Vorschau fehlen |
| T43.10 | Foto gewählt; Foto kaputt; Auswahl abgebrochen | „Foto wählen“, „Foto entfernen“ | Vorschau mit Foto und „Foto entfernen“; kaputt → Snackbar „Das Foto konnte nicht geöffnet werden.“; abgebrochen → unverändert; entfernt → wieder farbige Fläche | ✅ 2026-11-27: rot, „Foto wählen“ fehlt |
| T43.11 | „Teilen“ | antippen; Teilen scheitert | PNG `DiveDown-<Datum>-<Nr>.png` geht an das Teilen-Menü, Protokoll nur „share image created“; Fehler → Snackbar „Teilen hat nicht geklappt. Versuch es noch einmal.“, Seite bleibt | ✅ 2026-11-27: rot, „Teilen“ fehlt |
| T43.12 | Release-Manifest, `Info.plist` | gelesen | weiter keine Rechte für Fotos, Speicher, Kamera; keine Schlüssel `NSPhotoLibrary…`, `NSCamera…` (T14.4, iOS-Konfigurationstest) | ✅ 2026-11-27: Manifest rot (`check_android_manifest.dart` kennt `READ_MEDIA_IMAGES` nicht als verboten); iOS sofort grün (Absicherung) |
| T43.13 | von Hand am S25 und iPhone | Foto im Hochformat (mit Ort), Karte klein oben, Deckkraft 20 %, an Instagram-Story teilen | Bild wie in der Vorschau, Foto richtig gedreht, Instagram öffnet die Story mit dem Bild; auf dem iPhone auch ein HEIC-Foto; geteiltes Bild ohne Ort | ✅ Android 2026-11-27 (S25, Build 151 aus dem internen Test): Foto im Hochformat richtig herum, Karte verkleinert, verschoben, durchsichtig, Teilen in eine Instagram-Story wie in der Vorschau, vom Nutzer bestätigt. ⏳ iPhone (HEIC) steht aus |

Tests: `test/domain/share/share_card_test.dart` (T43.1–T43.3), `test/data/local/settings_data_test.dart` (T43.4), `test/features/logbook/share_image_test.dart` (T43.5), `test/data/platform/share_photo_loader_test.dart` (T43.6), `test/data/platform/share_folder_test.dart` (T43.7), `test/features/logbook/share_dive_test.dart` (T43.8–T43.11), bestehende Manifest- und iOS-Tests (T43.12).

**Umgesetzt (2026-11-27), T43.1–T43.12:**
- [x] `shareCardContent` (Positivliste, Datum, Kennzahlen über `UnitFormatter`, Tiefenachse wie §6, Zeitachse mit dem kleinsten runden Schritt für höchstens fünf Marken, Rechteckprofil ohne Samples) → T43.1, T43.2 grün. `ShareCardLayout` (Lage als Anteil des freien Platzes, damit die Karte bei jeder Größe im Bild bleibt; Grenzen, Oben/Mitte/Unten, `lightText`, Text `scale,opacity,x,y`) → T43.3 grün; `DriftAppSettings` `share_card` → T43.4 grün.
- [x] `ShareCardPainter` zeichnet Vorschau und Bild (Foto formatfüllend, Karte mit Kennzahlen und Profil mit Achsen, helle Schrift mit Schatten unter 50 %); `renderShareImage` → PNG 1080 × 1920 ohne Metadaten-Chunks → T43.5 grün.
- [x] `loadSharePhoto`/`decodeSharePhoto` (über `ImageDescriptor` mit gleichem Faktor für beide Seiten verkleinert, Fehler → `unreadable`); `SystemFilePicker(imagesOnly: true)` nutzt `FileType.image` → T43.6 grün. Medientyp `image/png` → T43.7 grün.
- [x] Seite `ShareDiveScreen` (Vorschau mit verschiebbarer Karte, Zusammenziehen mit zwei Fingern, Regler, Oben/Mitte/Unten, Foto wählen/entfernen, „Teilen“ mit Fortschritt, Fehler als Snackbar, Protokoll nur „share image created“), Icon „Tauchgang teilen“ im Detail → T43.8–T43.11 grün.
- [x] `tool/android_manifest_policy.dart`: `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED` verboten → T43.12 grün.
- Gesamt: `flutter test` 606/606, `flutter analyze` ohne Befund, Format sauber. Offen: Review (Phase 60), T43.13 am S25 und iPhone.

**Review (Phase 60, 2026-11-27, `review.md`):** keine kritischen Befunde, 3 wichtige (W1 Seite bei kleinem Handy und großer Schrift, W2 Lade-/Fehlerzustand, W3 Testlücken), 7 kleine. EXIF-Orientierung vom Prüfer nachgemessen: richtig. Behoben W1–W3, N1–N5, N7, jeweils mit Test (Einzelheiten in `review.md`); N6 bleibt. `flutter test` 618/618.

**Release 2026-11-27 (T43):** CI auf `main` grün (Lauf 46059259403, `7306459`), iOS-Release-Lauf 46066752930 grün: Build 151 signiert und zu TestFlight hochgeladen („UPLOAD SUCCEEDED“). Android: Build 151 im internen Test von Google Play, auf dem S25 als Update angekommen. Offen: T43.13 auf dem iPhone (HEIC).

## T44: Nur iPhone (ADR 0005; Entscheidung vom 2026-11-29)

Für den App Store verlangt Apple Screenshots für jedes unterstützte Gerät. Das Projekt war für iPhone **und** iPad eingestellt (`TARGETED_DEVICE_FAMILY = "1,2"`), also wären iPad-Screenshots in 13 Zoll nötig gewesen. Entschieden: **nur iPhone**. Auf dem iPad läuft die App weiter, im iPhone-Format.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T44.1 | `ios/Runner.xcodeproj/project.pbxproj` | gelesen | jede `TARGETED_DEVICE_FAMILY` ist `1` (iPhone) |✅ 2026-11-29: rot, `1,2` |
| T44.2 | `ios/Runner/Info.plist` | gelesen | kein `UISupportedInterfaceOrientations~ipad` mehr (gilt nur fürs iPad) |✅ 2026-11-29: rot, Schlüssel vorhanden |

Test: `test/ios/ios_config_test.dart`.

## T45: App-Store-Screenshots im Simulator (Entscheidung vom 2026-11-29)

Screenshots für den Store kommen nicht vom Handy, sondern aus der CI: ein eigener Workflow `screenshots.yml` (nur von Hand, `workflow_dispatch`) startet einen iPhone-Simulator der größten Klasse („Pro Max“, 6,9 Zoll), füllt die App mit **erfundenen** Beispiel-Tauchgängen und nimmt fünf Bilder auf. Ergebnis als Artefakt `app-store-screenshots`. Keine echten Daten, keine echten Namen.

Werkzeug: `flutter drive` mit `test_driver/screenshots.dart` (`integrationDriver`, schreibt die PNGs) und `integration_test/screenshots/app_store.dart` (außerhalb des Musters `*_test.dart`, läuft also nicht bei den normalen Integrationstests). `flutter_driver` kommt aus dem Flutter-SDK (BSD-3) und war schon über `integration_test` im Projekt; neu ist nur der direkte Eintrag als Entwicklungs-Abhängigkeit.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T45.1 | Beispiel-Logbuch `integration_test/screenshots/demo_logbook.dart` | in eine leere Datenbank schreiben | Taucher „Lena“, mindestens 12 Tauchgänge über 2025 und 2026 an mindestens 5 Plätzen, mit Profil, gemessenem Druck, Temperatur und Bedingungen, dazu Ausrüstung; alle bestehen die Plausibilitätsprüfung (T1) |✅ 2026-11-29: rot wegen `UnimplementedError` |
| T45.2 | `.github/workflows/screenshots.yml` | gelesen | nur `workflow_dispatch`; Job auf `xcode-27` mit `select_xcode.sh`, `install_flutter.sh`, `boot_simulator.sh "Pro Max"`, `flutter drive` mit Treiber und Ziel von oben, Prüfung `check_screenshots.sh`, Upload als `app-store-screenshots`; erfüllt W1–W9 (T19.12) |✅ 2026-11-29: rot, Workflow fehlt |
| T45.3 | `boot_simulator.sh`, `check_screenshots.sh` | gelesen | ein optionaler Namensfilter wählt den Simulator; die Prüfung verlangt genau 5 PNGs in 1320 × 2868 oder 1290 × 2796 Pixel |✅ 2026-11-29: rot, kein Namensfilter, Prüfskript fehlt |
| T45.4 | `integration_test/screenshots/app_store.dart`, `test_driver/screenshots.dart` | gelesen | Aufnahmen `01-logbuch`, `02-tauchgang`, `03-statistik`, `04-eintragen`, `05-importieren`; der Treiber schreibt nach `build/screenshots/` |✅ 2026-11-29: rot, Dateien fehlen |
| T45.5 | von Hand | Workflow starten, Artefakt laden | fünf Bilder in der richtigen Größe, Inhalt lesbar und ohne private Daten | ✅ 2026-11-29 Lauf 46274199063 grün: 5 PNGs in der geprüften Größe, Artefakt `app-store-screenshots` (1,3 MB, bis 29.12.2026). Inhalt: Blick des Nutzers steht aus |

Tests: `test/tool/screenshots_test.dart` (T45.1–T45.4).

**Umgesetzt (2026-11-29), T44, T45.1–T45.4:**
- [x] T44: `TARGETED_DEVICE_FAMILY = 1` in allen drei Konfigurationen von Runner, `UISupportedInterfaceOrientations~ipad` entfernt → T44.1, T44.2 grün.
- [x] T45: Beispiel-Logbuch (Taucherin „Lena“, 14 erfundene Tauchgänge 2025/2026 an 8 Plätzen mit Profil alle 20 s, Druck, Temperatur, Bedingungen, Blei, Bewertung; 5 Ausrüstungsteile), Aufnahme-Ziel `integration_test/screenshots/app_store.dart` (feste Uhrzeit 02.12.2026 19:30, In-Memory-Datenbank), Treiber `test_driver/screenshots.dart`, `boot_simulator.sh` mit Namensfilter, `check_screenshots.sh`, Workflow `screenshots.yml` → T45.1–T45.4 grün; `flutter_driver` als direkte Entwicklungs-Abhängigkeit (SDK, war transitiv da).
- Gesamt: `flutter test` 625/625, `flutter analyze` ohne Befund. Offen: T45.5 (Workflow läuft erst, wenn die Datei auf `main` ist; GitHub startet `workflow_dispatch` nur für Workflows auf dem Standard-Branch).

## T46: Review Antigravity, Paket 1 (Datenschutz im Log, Abstürze, Speicherfehler; `review-antigravity.md`, 2026-11-29)

Unabhängiges Gesamt-Review von Antigravity (`review-antigravity.md`). Vor der Einreichung im App Store werden die Befunde zu Datenschutz und Abstürzen behoben (Paket 1, abgenommen am 2026-11-29). Jeder Befund wurde vorher im Code nachgeprüft.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T46.1 | iOS: `Unmatched peripheral <UUID> (Annas AirPods)`; Android: `Unnamed device <MAC> …`; `… bytes=20 data=0a1b…`; volle CoreBluetooth-UUID (K1) | Release-Filter | fremde Geräte verworfen; `data=<hex>` → `data=[entfernt]` (Debug behält sie); UUIDs → `••` + letzte 4 Zeichen | ✅ 2026-11-29: rot, Zeilen kommen durch |
| T46.2 | `NativeLogger.swift` (K1) | gelesen | `print(...)` in die Systemkonsole nur unter `#if DEBUG` (wie Android `NativeLogger.kt`) | ✅ 2026-11-29: rot, `print` ohne `#if DEBUG` |
| T46.3 | `libdc_jni.cpp`, `CMakeLists.txt` (K2) | gelesen | alle Ausgaben über das Makro `LOGCAT`, das außerhalb von Debug-Builds (`DIVEDOWN_NO_LOGCAT`) nichts tut | ✅ 2026-11-29: rot, 9 direkte `__android_log_print` |
| T46.4 | Fehler im Android Keystore beim Lesen/Schreiben eines BLE-Zugangscodes (K2) | `AccessCodeStore`, JNI | kein Absturz: `get` → null (der Computer fragt die PIN neu), `set` ohne Wirkung; `libdc_jni` räumt eine Java-Ausnahme nach beiden Aufrufen ab | ✅ 2026-11-29: rot, nichts abgefangen (Kotlin-Test `keystoreErrorsAreNoCrash`, läuft nicht in der CI, W19) |
| T46.5 | Zählung des Health-Imports unter Kategorie `health` (K8) | Filter | wird geschrieben (Positivliste um `health` ergänzt; T10.7 prüft jetzt `gps`) | ✅ 2026-11-29: rot, `health` verworfen |
| T46.6 | Tauchgang mit Katalog-ID, aber ohne Ortsnamen (K9) | „Zuletzt bei …“ für Blei und Bedingungen | kein Absturz, kein Vorschlag | ✅ 2026-11-29: rot, `Null check operator` |
| T46.7 | Wiederherstellen; die Kopie des alten Logbuchs scheitert (K4) | `restore` | `RestoreFailed` statt Ausnahme, altes Logbuch unverändert | ✅ 2026-11-29: rot, `FileSystemException` |
| T46.8 | Wiederherstellen scheitert (K4) | nach „OK“ | die App öffnet das Logbuch neu (die Datenbank war für den Versuch geschlossen) | ✅ 2026-11-29: rot, kein Neustart |
| T46.9 | Speichern scheitert in Manuell eintragen, Ausrüstung, Willkommen, Import-Vorschau (K10) | antippen | Dialog „Speichern fehlgeschlagen. Deine Eingaben sind noch da. Versuch es erneut.“ mit „Logs an Entwickler senden“, bei vollem Speicher der Dialog aus ui-spec §4; Eingaben bleiben, Button wieder aktiv, Seite verlassbar | ✅ 2026-11-29: rot, kein Dialog, Seite gesperrt |
| T46.10 | FIT-Datei: unerwarteter Fehler beim Lesen (K10) | öffnen | Meldung „Diese Datei konnte nicht gelesen werden …“ statt ewigem Laden | ✅ 2026-11-29: rot, Fehler nicht abgefangen |
| T46.11 | Speicher voll in der echten Datenbank (im Hintergrund-Isolate, `createInBackground`); Review T46 W1 | Fehler prüfen | als „Speicher voll“ erkannt, auch eingepackt in `DriftRemoteException`/`DriftWrappedException` | ✅ 2026-11-29: rot, nicht erkannt |
| T46.12 | Wiederherstellen: Schreiben **und** Zurückkopieren scheitern, oder das Schließen der Datenbank scheitert (Review T46 W2) | `restore` | `RestoreFailed`, keine Ausnahme; die App startet danach immer neu | ✅ 2026-11-29: rot, Ausnahme fliegt |
| T46.13 | Willkommen: Taucherin angelegt, aber „aktiv setzen“ scheitert; nochmal „Los geht’s“ (Review T46 W7) | antippen | keine zweite Taucherin, die App geht weiter | ✅ 2026-11-29: rot, zwei Taucherinnen |
| T46.3/T46.4 (Nachtrag) | `ExceptionDescribe` schreibt nach logcat; PIN speichern scheitert (Review T46 W4, W5) | gelesen | `DESCRIBE_EXCEPTION` im Release leer; Speichern der PIN bricht den Download nie ab | ✅ 2026-11-29: rot |

Tests: `test/data/diagnostics/log_sanitizer_test.dart` (T46.1, T46.5), `test/plugin/native_logging_test.dart` (T46.2–T46.4), `AccessCodeStoreTest.kt` (T46.4), `test/data/local/conditions_data_test.dart` (T46.6), `test/data/backup/logbook_backup_test.dart` (T46.7, T46.12), `test/app/storage_full_test.dart` (T46.11), `test/features/settings/backup_test.dart` (T46.8), `test/features/save_failure_test.dart` (T46.9, T46.10, T46.13).

**Umgesetzt (2026-11-29), T46.1–T46.10:**
- [x] `sanitizeLogEntry`: im Release verworfen `Unmatched device|peripheral` und `Unnamed device`, `data=<hex>` → `data=[entfernt]`; immer UUIDs → `••` + letzte 4 → T46.1 grün. Kategorie `health` auf der Positivliste, Konstante jetzt in `log_sanitizer.dart` → T46.5 grün (T10.7 und `file_diagnostic_log_test` prüfen statt `health` jetzt `gps`).
- [x] `NativeLogger.swift`: `print` nur unter `#if DEBUG` → T46.2 grün. `libdc_jni.cpp`: alle Ausgaben über `LOGCAT`, außerhalb von Debug durch `DIVEDOWN_NO_LOGCAT` (`CMakeLists.txt`, Generator-Ausdruck) leer → T46.3 grün.
- [x] `AccessCodeStore.get/set` fangen `GeneralSecurityException` und `ProviderException`; `libdc_jni` ruft nach `getAccessCode`/`setAccessCode` `clear_jni_exception` (Lesen → nicht gefunden, Schreiben → `LIBDC_STATUS_IO`) → T46.4 grün (Dart-Teil; der Kotlin-Test läuft erst mit W19 in der CI).
- [x] `lastWeightAt`/`_newestAtSite` nur über Tauchgänge mit Ortsnamen → T46.6 grün.
- [x] `LogbookBackup.restore`: scheitert die Kopie des alten Logbuchs, `RestoreFailed` ohne etwas zu ersetzen; Löschen von `-wal`/`-shm` im `try` → T46.7 grün. `runRestore` startet nach `RestoreFailed` die App neu → T46.8 grün.
- [x] `showSaveFailed` (`lib/features/common/save_failed_dialog.dart`) mit `isStorageFull` (`lib/app/storage_full.dart`: `SQLITE_FULL`, `ENOSPC`), Texte `saveFailed`, `storageFull`; protokolliert nur die Fehlerart. Eingebaut in Manuell eintragen, Ausrüstung (Speichern, Löschen), Willkommen, Import-Vorschau; `savedIdsOrThrow` meldet einen Import, bei dem nichts gespeichert werden konnte, statt „0 Tauchgänge importiert“ → T46.9 grün. FIT: unerwarteter Fehler beim Lesen → `unreadable` → T46.10 grün.
- [x] Doku (Review §5.1): `docs/datenschutz.md` nennt App Store und TestFlight, mit den Zahlen aus App Store Connect; `security.md` R5 mit Nachtrag zu ADR 0008.
- Gesamt: `flutter test` 642/642, `flutter analyze` ohne Befund, Format sauber. Offen: Review (Phase 60).

**Review (Phase 60, 2026-11-29, `review.md`, Abschnitt „Review T46“):** keine kritischen Befunde, 8 wichtige. Behoben mit Test (T46.11–T46.13 und Nachtrag zu T46.3/T46.4): W1 `isStorageFull` packt `DriftRemoteException`/`DriftWrappedException` aus (sonst nie erkannt, die Datenbank läuft im Hintergrund-Isolate); W2 `restore` wirft nie, auch nicht beim Schließen oder Zurückkopieren; W3 Neustart nach `RestoreFailed` im `finally`, `restartAppProvider` und Protokoll vor dem Schließen gelesen, Neustart auch, wenn die Seite weg ist; W4 `DESCRIBE_EXCEPTION` statt `ExceptionDescribe` (im Release leer); W5 PIN speichern meldet immer `SUCCESS`; W7 Willkommen legt beim zweiten Versuch keine zweite Taucherin an; W8 `security.md` §7 und R5, ADR 0005, ADR 0008 („Empfehlung“ als überholt markiert). Dazu N: `restore failed` protokolliert nur die Fehlerart, verwaister Kommentar in `store_health_dive_source.dart` entfernt. **Offen:** W6 (ein teilweise gescheiterter Import meldet die gescheiterten nicht) → Paket 2; Android-Release-Build und Kotlin-Test laufen erst beim nächsten Release bzw. mit W19. `flutter test` 646/646.

## T47: Review Antigravity, Paket 2 (Import und Sicherung robuster; `review-antigravity.md`, 2026-11-29)

Befunde K3, K5, K6, K7, K11, W6 (aus dem Review von T46), W7. Jeder vorher im Code nachgeprüft.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T47.1 | Tauchcomputer mit gespeicherter Seriennummer meldet diesmal keine (K3, A1) | Download speichern | Fingerprint bleibt, Seriennummer bleibt; die Tauchgänge werden gespeichert (beim nächsten Mal als Duplikate erkannt) | ✅ 2026-11-29: rot, Fingerprint überschrieben |
| T47.2 | Seriennummer `""`, Leerzeichen, `"0"`, `"00000000"` (K3) | `normalizeSerial`, Download | gilt als keine Seriennummer; sonst ohne äußere Leerzeichen | ✅ 2026-11-29: rot, `normalizeSerial` fehlt |
| T47.3 | 2.005 Tauchgänge in einem Download (K7, security.md D) | Download | nur die ersten 2.000 (`maxDivesPerDownload`) | ✅ 2026-11-29: rot, Grenze fehlt |
| T47.4 | Datenbank in Schema v1 auf der Platte; neue Installation (K5, G4, T8.4) | App-Start | vor der Migration `db/before-migration.sqlite` mit v1 und den Daten; ohne Migration keine Kopie | ✅ 2026-11-29: rot, keine Kopie |
| T47.5 | Sicherung, die entpackt über der Grenze liegt; `user_version` anders als im Manifest; SQLite-Kopf mit kaputtem Inhalt; `schemaVersion` 0 oder `diveCount` < 0 (K6) | prüfen und wiederherstellen | `tooLarge` (ohne zu entpacken), `corrupt`, `corrupt`, `invalid`; das Logbuch wird nicht angefasst | ✅ 2026-11-29: rot, Grenze `maxUnpackedBytes` fehlt |
| T47.6 | Temperatur `NaN`/unendlich, negative Zeit, zwei Drücke einer Flasche zur selben Zeit, Kopfwerte außerhalb der Grenzen, Flaschenwerte außerhalb (K11) | Plausibilität | Samples verworfen; erster Druck bleibt; Kopf-Temperaturen aus den behaltenen Samples, Ø-Tiefe sonst leer; unplausible Flaschenwerte leer | ✅ 2026-11-29: rot, kommen durch |
| T47.7 | Tauchplatz „ Überlingen “ (W7) | „Zuletzt bei …“ mit „ÜBERLINGEN“, „überlingen“ | gefunden (SQLite `LOWER()` kennt keine Umlaute) | ✅ 2026-11-29: rot, nicht gefunden |
| T47.8 | Import von 3 Tauchgängen, nur der erste lässt sich speichern (W6 aus Review T46) | importieren | „1 Tauchgang importiert, 2 konnten nicht gespeichert werden.“ | ✅ 2026-11-29: rot, nur „1 Tauchgang importiert“ |
| T47.9 | `libdc_download.c`, `HealthDiveChannel.swift` (K7) | gelesen | höchstens 100.000 Samples pro Tauchgang und 2.000 Tauchgänge schon im C-Code; Apple Health höchstens 2.000 Trainings pro Suche | ✅ 2026-11-29: rot, unbegrenzt |
| T47.10 | Gespeicherte Seriennummer `"0"` aus der Zeit vor T47; jetzt meldet das Gerät `S` (Review T47, Wichtig 2) | speichern | gilt als keine gespeicherte Nummer: Fingerprint und `S` werden geschrieben | ✅ 2026-11-29: rot, `SerialMismatch` |
| T47.4 (Nachtrag) | Die Kopie vor der Migration scheitert (Speicher voll; Review T47, Wichtig 3) | App-Start | die App öffnet trotzdem, die letzte gute Kopie bleibt (erst `….part`, dann umbenennen) | ✅ 2026-11-29: rot, Start scheitert |
| T47.9 (Nachtrag) | Tauchgang mit mehr als 100.000 Samples (Review T47, Wichtig 1) | C-Code | C kappt erst nach 100.001, damit Dart ablehnt statt ein gekürztes Profil zu behalten | ✅ 2026-11-29: rot, kappt bei 100.000 |

Tests: `test/domain/import/dive_computer_registry_test.dart` (T47.1, T47.2, T47.10), `test/domain/import/dive_computer_import_test.dart` (T47.2, T47.3), `test/app/startup_test.dart` (T47.4), `test/data/backup/logbook_backup_test.dart` (T47.5), `test/domain/import/plausibility_test.dart` (T47.6), `test/data/local/conditions_data_test.dart` (T47.7), `test/features/save_failure_test.dart` (T47.8), `test/plugin/native_limits_test.dart` (T47.9).

**Umgesetzt (2026-11-29), T47.1–T47.9:**
- [x] `normalizeSerial` (leer, Leerzeichen, nur Nullen → keine); `DiveComputerRegistry.finish`: bekanntes Gerät mit Seriennummer, aber diesmal keine → `FingerprintKept` → T47.1, T47.2 grün.
- [x] `maxDivesPerDownload = 2000` in `DiveComputerImport.download`; in `libdc_download.c` `DIVEDOWN_MAX_SAMPLES 100000` (`push_sample` hört auf zu wachsen) und `DIVEDOWN_MAX_DIVES 2000` (`dive_callback` beendet die Aufzählung); `HealthDiveChannel.maxWorkouts = 2000` statt `HKObjectQueryNoLimit` → T47.3, T47.9 grün.
- [x] `copyBeforeMigration` in `openAppDatabase`: liest `user_version` aus dem SQLite-Kopf, kopiert bei älterem Schema nach `db/before-migration.sqlite` → T47.4 grün; T8.4 nachgetragen.
- [x] `LogbookBackup._read`: Summe der entpackten Größen aus dem ZIP-Verzeichnis gegen `maxUnpackedBackupBytes` (512 MB) vor dem Entpacken; `schemaVersion ≥ 1`, `diveCount ≥ 0`; `user_version` im Kopf gleich Manifest; `PRAGMA quick_check` auf einer temporären Kopie `db/restore-check.sqlite` → T47.5 grün.
- [x] `checkPlausibility`: Temperatur als „nicht innerhalb“ (fängt NaN), negative Zeiten, ein Druck je Flasche und Zeit; `ImportedDive.checked` setzt Kopf-Temperaturen aus den behaltenen Samples, unplausible Ø-Tiefe und Flaschenwerte (Volumen 0–50 l, Druck 0–400 bar) leer → T47.6 grün.
- [x] `_newestAtSite` (jetzt auch für `lastWeightAt`) vergleicht Namen in Dart statt mit SQLite `LOWER()` → T47.7 grün.
- [x] `PartlySaved` aus `savedIdsOrThrow`; die Vorschau meldet „N importiert, M konnten nicht gespeichert werden.“ (`importNotSaved`) → T47.8 grün.
- Nicht umgesetzt aus K11: verworfene Samples protokollieren (G1) und eine eigene Obergrenze für FIT-Datensätze (A2, die Datei ist schon auf 10 MB begrenzt) → Paket 3.
- Gesamt: `flutter test` 665/665, `flutter analyze` ohne Befund. Offen: Review (Phase 60).

**Review (Phase 60, 2026-11-29, `review.md`, Abschnitt „Review T47“):** keine kritischen Befunde, 4 wichtige. Behoben mit Test: W1 C kappt erst nach 100.001 Samples, damit Dart den Tauchgang ablehnt (T47.9); W2 gespeicherte Seriennummer wird ebenfalls normalisiert, Altdaten `"0"` blockieren nichts mehr (T47.10); W3 Kopie vor der Migration erst als `….part`, dann umbenannt, ein Fehler hält den Start nicht auf (T47.4). W4 (keine Warnung, wenn ein bekanntes Gerät keine Seriennummer meldet): **Spec angepasst** statt Warnung, `security.md` A1 mit Nachtrag; es gibt nichts zu vergleichen, und nichts geht verloren. Nice-to-have bleibt für Paket 3 (u. a. `quick_check` im UI-Isolate, Hinweis bei 2.000 Tauchgängen, Ursache bei Teilerfolg). `flutter test` 667/667.

## T48: Review Antigravity, Paket 3a (Sicherheit und Daten; `review-antigravity.md`, 2026-11-29)

Befunde W1, W2, W8, W9, W10, W11, dazu N5 (Name `.`). Jeder vorher im Code nachgeprüft. **Bewusst nicht umgesetzt** (Begründung unter „Umgesetzt“): W3, W4 teilweise, W5 (nur Doku), W9 Teil 1.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T48.1 | Android „Teilen“ mit `file://`-URI; Name `.` oder mit Steuerzeichen (W1, N5) | annehmen | nur `content://` wird gelesen; `.` → „Datei“, Steuerzeichen entfernt | ✅ 2026-11-29: rot, `acceptsScheme` fehlt (Kotlin-Test) bzw. MainActivity prüft nicht |
| T48.2 | `serialNumber=…`, `serial_number: …`, Seriennummer mit Bindestrichen; Koordinaten `27.8123N`, `27.812, 33.920`, `27,8123`, `27°48'44"N`; Benutzerordner mit Leerzeichen (W2) | Log-Filter | gekürzt bzw. entfernt; Tiefen, Dauern, Versionen bleiben | ✅ 2026-11-29: rot, kommen durch |
| T48.3 | Start 101, Tauchgänge #5 und #101; neuer Start 1 (W8) | Startnummer ändern | Hinweis „Dann bekäme Tauchgang #5 die Nummer −95. Wähle als Start mindestens 97.“, nichts geändert; sonst Verschieben und neuer Start in einer Transaktion | ✅ 2026-11-29: rot, `firstDiveNumber` fehlt, kein Hinweis |
| T48.4 | Import ersetzt Tauchgang mit Ortsnamen ohne Koordinaten; Tauchgang < 30 s; Mindesttemperatur über Maximum; mehr O₂ im Trimix (W9) | speichern bzw. bearbeiten | Koordinaten bleiben leer; Dauer „1“ gültig, 20 s bleiben; Maximum ≥ Minimum; He so, dass O₂ + He ≤ 100 % | ✅ 2026-11-29: rot |
| T48.5 | Suunto Ocean meldet sich als `S19 1DFC LE`; Fingerprint `zz12` (W10) | Scan bzw. Adapter | als nicht unterstützte Suunto Ocean ausgegraut (Android und iOS); Fingerprint leer statt `FormatException` | ✅ 2026-11-29: rot |
| T48.6 | Health-Reihe zu kurz, NaN oder unendlich; Health-Dialog ohne Kanal; `sdkInt` ohne Antwort; Teilen-Nachricht keine Map (W11) | Kanal | `HealthReadFailure` bzw. 0 bzw. `unreadable`, kein Absturz | ✅ 2026-11-29: rot |
| T48.7 | Tauchgang, den der Adapter nicht lesen kann (Review T48, Wichtig 3) | Download | übersprungen **und** gemeldet (`onDropped` → Diagnose-Protokoll, Kategorie `import`), die übrigen kommen | ✅ 2026-11-29: rot, `adapter` fehlt |
| T48.8 | `avg 12.345 13.456`, `temp 21.500 22.250`, `/home/max failed: code 5`, `10:00:00.123456`, `fw 1.0.1234`, `12.3456s`; dagegen `27.812N 33.920E`, `27°48.7'N`, `{"serial":"…"}`, `Serial 8765…` (Review T48, Wichtig 1, 2, Nice-to-have) | Log-Filter | Messwerte, Zeiten, Versionen bleiben; Benutzerordner ohne den Rest der Zeile; Orte und Seriennummern weiter entfernt | ✅ 2026-11-29: rot, zu viel bzw. zu wenig entfernt |
| T48.9 | Gespeichert min 24 °C, max 22 °C, Temperatur nicht geändert (Review T48) | speichern | beide bleiben wie sie waren | ✅ 2026-11-29: rot, max still auf 24 gesetzt |

Tests: `SharedFileIntakeTest.kt`, `UnsupportedComputersTest.kt` (laufen erst mit W19 in der CI), `test/plugin/platform_intake_test.dart` (T48.1, T48.5), `test/data/diagnostics/log_sanitizer_test.dart` (T48.2), `test/data/local/settings_data_test.dart`, `test/features/settings/settings_test.dart` (T48.3), `test/domain/import/import_service_test.dart`, `test/domain/dive/manual_dive_draft_test.dart` (T48.4), `test/data/import/divecomputer/parsed_dive_adapter_test.dart` (T48.5), `test/data/platform/health_channel_test.dart`, `share_channel_test.dart`, `device_channel_test.dart` (T48.6).

**Umgesetzt (2026-11-29), T48.1–T48.6:**
- [x] `SharedFileIntake.acceptsScheme` (nur `content`), `MainActivity` prüft vor dem Lesen, `describe` mit Rückfall auf den letzten Pfadteil, Zustellung nur an eine lebende Activity; `displayName` ohne Steuerzeichen und ohne `.` → T48.1 grün (Kotlin-Teil mit W19).
- [x] Log-Filter: `serialNumber`/`serial_number`, Bindestriche; Koordinaten mit Komma, Himmelsrichtung, als Paar ab drei Nachkommastellen, in Grad/Minuten/Sekunden; Benutzername mit Leerzeichen → T48.2 grün.
- [x] `shiftNumbers(…, firstDiveNumber:)` in einer Transaktion; Einstellungen lehnen eine Startnummer ab, die eine Nummer unter 1 ergäbe (`settingsShiftBelowOne`) → T48.3 grün.
- [x] `_replace`: Koordinaten gehören zum Namen; `ManualDiveDraft`: Dauer mindestens „1“, Maximum ≥ Minimum, He ≤ 100 % − O₂ → T48.4 grün.
- [x] Suunto Ocean `S19 hhhh LE` in `UnsupportedComputers.kt` und `BleScanner.isSuuntoOceanName`; `_hexToBytes` mit `tryParse`; ein Tauchgang, den der Adapter nicht lesen kann, wird übersprungen statt den Download aufzuhängen → T48.5 grün.
- [x] Kanäle: Health fängt jede `Error`-Art und nicht endliche Werte, Dialog ohne Kanal → `no_channel`; `sdkInt` → 0; Teilen-Nachricht ohne Map → `unreadable` → T48.6 grün.
- **Bewusst nicht umgesetzt:**
  - W3 (`NSFileProtectionComplete`, Keychain `WhenUnlocked`): Sperrt jemand das iPhone während Download oder Import, könnte SQLite keine Journal-Datei mehr anlegen und das Speichern schlüge fehl. Es bleibt der iOS-Standard (geschützt bis zur ersten Entsperrung nach dem Start), die Datenbank liegt außerhalb jeder Sicherung. security.md A5 sagt „wo machbar“; hier ist es nicht ohne Datenverlust-Risiko machbar.
  - W4 teilweise: `before-restore.sqlite` bleibt absichtlich liegen, sie ist der einzige Weg zurück nach einer falschen Sicherung und liegt im ausgeschlossenen Ordner `db/`. Die iOS-Inbox räumt Dart nach dem Lesen auf; ein Absturz genau dazwischen ist selten. `share/` und der Cache des Dateiauswahl-Dialogs kommen mit Paket 3c.
  - W5: Doku statt Code, ADR 0004 Nachtrag 2026-11-29 (die Sicherung ist bewusst die ganze Datei).
  - W9 Teil 1 (zwei ähnliche Tauchgänge im selben Download): von einem Tauchcomputer praktisch ausgeschlossen; der zweite wird nicht gelöscht, sondern als „Bitte bestätigen“ übersprungen.
- Ohne eigenen Test: Mail-Versand fängt weiter nur `FlutterEmailSenderException` (W11, Rest).
- Gesamt: `flutter test` 683/683, `flutter analyze` ohne Befund. Offen: Review (Phase 60).

## T49: Review Antigravity, Paket 3b (Bedienung; `review-antigravity.md`, 2026-11-29)

Befunde W12, W13, W17 (Auswahl, was man in der App sieht). Jeder vorher im Code nachgeprüft.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T49.1 | Zahl 1 in „weitere Zeilen“, Sicherungs-Zusammenfassung, „neu nummeriert“, gesprochene Dauer (W17) | Text | „1 weitere Zeile“, „1 Tauchgang“, „1 Tauchgang neu nummeriert“, „1 Minute“; sonst Plural | ✅ 2026-11-29: rot, kein Plural (`diagnosticsMore` war `String`) |
| T49.2 | Feld Wassertemperatur (W13) | Tastatur | mit Minus (`signed: true`), da bis −5 °C erlaubt | ✅ 2026-11-29: rot, ohne Minus |
| T49.3 | Tauchgang ohne Druck, Info-Symbol beim Luftverbrauch (W13) | antippen | der Hinweis erscheint (vorher tat Antippen nichts) | ✅ 2026-11-29: rot |
| T49.4 | „Sicherung erstellen“, Teilen-Dialog ohne Ziel geschlossen (W13) | sichern | kein „Sicherung erstellt“, `lastBackupAt` bleibt leer | ✅ 2026-11-29: rot, als gesichert gezählt |
| T49.5 | Lesefehler in Statistik und Tauchgang-Detail (W12, ui-spec §4) | öffnen | Karte mit „Erneut versuchen“ **und** „Logs an Entwickler senden“; im Detail „Der Tauchgang konnte nicht geladen werden.“ statt „gibt es nicht mehr“ | ✅ 2026-11-29: rot |
| T49.6 | Vollbild-Profil eines gelöschten Tauchgangs (W12) | öffnen | Hinweis und ✕ zum Schließen statt leerer Seite | ✅ 2026-11-29: rot, leer |
| T49.7 | Diagnose-Protokoll nicht lesbar (W12) | Seite öffnen | „Das Protokoll konnte nicht gelesen werden.“ statt leerer Seite | ✅ 2026-11-29: rot, leer |
| T49.8 | Samples alle 7 s (Apple Watch) (W13) | Minutentabelle | eine Zeile je Minute (erster Wert der Minute) statt nur `timeS % 60 == 0` | ✅ 2026-11-29: rot, `minuteRows` fehlt |

Tests: `test/l10n/plurals_test.dart` (T49.1), `test/features/logbook/manual_dive_test.dart` (T49.2), `test/features/logbook/dive_detail_test.dart` (T49.3, T49.5), `test/features/settings/backup_test.dart` (T49.4), `test/features/logbook/statistics_test.dart` (T49.5), `test/features/error_states_test.dart` (T49.6, T49.7), `test/features/logbook/profile_chart_test.dart` (T49.8). `shareFileProvider` meldet jetzt, ob geteilt wurde; die Fakes in `diagnostics_test`, `share_dive_test` geben `true` zurück.

**Review (Phase 60, 2026-11-29, `review.md`, Abschnitt „Review T48“):** keine kritischen Befunde, 5 wichtige. Behoben mit Test: Wichtig 1/2 und Nice-to-have Log-Filter (Paar nur mit Komma oder mit N/S/E/W, Himmelsrichtung nur groß, nichts nach `.`/`:`/Ziffer oder vor Buchstaben; Benutzername mit Leerzeichen nur vor einem Trenner; Grad mit Dezimalminuten; Seriennummer als JSON und `Serial 123`) → T48.8; Wichtig 3 übersprungener Tauchgang wird protokolliert (`onDropped`, Kategorie `import`, nur die Fehlerart) → T48.7; Nice-to-have Maximum nur bei geänderter Temperatur angehoben → T48.9. Ohne Dart-Test (Kotlin, läuft mit W19): Wichtig 4, `MainActivity` liest mit **einem** Hintergrund-Thread, Teilen-Nachrichten in einer Liste, nichts geht verloren, wenn Dart noch nicht hört. Wichtig 5 (W3): Begründung ergänzt, siehe unten. Bleibt: `sdkInt() ?? 0` führt auf den Weg mit Standort-Berechtigung; der fragt mehr als nötig, funktioniert aber auf jeder Android-Version, und ohne Antwort des Kanals ist das die sichere Seite.
- **W3, Nachtrag:** Auch `NSFileProtectionCompleteUnlessOpen` hilft nicht: SQLite legt bei jeder Schreib-Transaktion eine **neue** `-journal`-Datei an, die bei gesperrtem Gerät nicht erstellt werden kann. Der BLE-Zugangscode (Keychain `AfterFirstUnlockThisDeviceOnly`) wird nur beim Verbinden gelesen, also bei entsperrtem Gerät; `WhenUnlocked` brächte keinen Schutzgewinn, verlangte aber eine Umstellung bereits gespeicherter Einträge ohne Test am Gerät. Bleibt wie es ist.
- `flutter test` (ohne die roten T49-Tests): grün.

**Umgesetzt (2026-11-29), T49.1–T49.8:**
- [x] Plurale `diagnosticsMore` (jetzt `int` mit Tausenderpunkt), `restoreSummary`, `settingsRenumbered`, `durationSpoken` → T49.1 grün.
- [x] Wassertemperatur mit `signed: true` → T49.2 grün. Info-Symbol beim Luftverbrauch zeigt den Hinweis als Snackbar → T49.3 grün.
- [x] `shareFileProvider` gibt zurück, ob geteilt wurde (`ShareResultStatus.dismissed` → false); „Logbuch sichern“ zählt einen abgebrochenen Dialog nicht als Sicherung → T49.4 grün.
- [x] `LoadErrorCard` (`lib/features/common/`) mit „Erneut versuchen“ und „Logs an Entwickler senden“ in Logbuch, Statistik, Tauchgang-Detail und Teilen-Seite; Lesefehler im Detail: „Der Tauchgang konnte nicht geladen werden.“ (`detailLoadError`) → T49.5 grün.
- [x] Vollbild-Profil ohne Tauchgang: Hinweis und ✕ → T49.6 grün. Diagnose-Seite bei Lesefehler: `diagnosticsReadError` → T49.7 grün.
- [x] `minuteRows`: erster Messpunkt jeder Minute → T49.8 grün. `TextPainter` im Profil wird nach dem Zeichnen freigegeben (W13.3, ohne eigenen Test).
- **Offen für Paket 3c:** „Logs an Entwickler senden“ auch bei FIT-, Health- und Tauchcomputer-Fehlern (W12, ui-spec §5.7, §5.8); Warn-Ereignisse in Fehlerfarbe mit Text beim Antippen und Achsenbeschriftung für Druck und Luftverbrauch (W13.1, W13.2); Hinweis „unplausible Messwerte entfernt“ und Sperre der Vorschau während des Speicherns (W13.6); Fortschritt beim Wiederherstellen (W13.7); `mounted`-Prüfungen (W14).
- **Bewusst nicht:** Skeleton-Zeilen ab 300 ms (W12): die Daten kommen aus der lokalen Datenbank, im Test am iPhone war nie eine Wartezeit zu sehen; kommt, wenn sich das ändert. Deutsche Texte in `lib/domain/` (`Luft`, Betreff der Feedback-Mail; W17.2): die Domäne kennt keine Lokalisierung, und die App ist nur deutsch (constitution §2). `depth.replaceFirst(' m', '')`: es gibt nur metrische Einheiten (`UnitFormatter.metric`), mit imperialen Einheiten wird das angepasst.
- Gesamt: `flutter test` 699/699, `flutter analyze` ohne Befund. Offen: Review (Phase 60).

**Review (Phase 60, 2026-11-29, `review.md`, Abschnitt „Review T49“):** keine kritischen, keine wichtigen Befunde. share_plus geprüft: Android meldet `dismissed`/`success`, iOS `success`/`dismissed`, ein echtes Teilen zählt auf beiden als gesichert. Aus den Nice-to-haves übernommen: Vollbild schließt mit `canPop()`, sonst zum Tauchgang; Import-Reihenfolge von `load_error_card.dart`. Bleibt: Tests für die Navigation von „Logs an Entwickler senden“ und für Plural 0 und „1.234“ (Paket 3c, W20).

## T50: Review Antigravity, Paket 3c (CI, Lieferkette, Rest; `review-antigravity.md`, 2026-11-29)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T50.1 | Kotlin-Unit-Tests von App und Plugin (W19) | CI, Android-Job | laufen mit `./gradlew :app:testDebugUnitTest :libdivecomputer_plugin:testDebugUnitTest` | ✅ 2026-11-29: rot, laufen nie |
| T50.2 | Flutter wird per Tag geklont (W19) | `install_flutter.sh` | Commit gegen `.github/flutter-commit.txt` geprüft (Tags lassen sich verschieben) | ✅ 2026-11-29: rot, keine Prüfung |
| T50.3 | `ios-release.yml` (W19) | gelesen | prüft die `permission_handler`-Makros wie `ci.yml`; kein ungenutztes `--dart-define=GIT_SHA` | ✅ 2026-11-29: rot |
| T50.4 | `contents: write`/`id-token: write` oben, `secrets['…']`, `toJSON(secrets)`, Bedingung mit `\|\| true`, `${{ github.ref_name }}`/`${{ inputs.* }}` in `run:` (W19) | Policy W3, W4, W5, W7 | jeweils gemeldet | ✅ 2026-11-29: rot, nicht erkannt |
| T50.5 | `<uses-permission-sdk-23>` mit INTERNET; leeres `dataExtractionRules` (W19) | Manifest-Policy | M1 bzw. M5 | ✅ 2026-11-29: rot |
| T50.6 | `lib/data/import/fit/*.dart` (W18) | gelesen | jede Datei beginnt mit dem Herkunftskopf; `fit_dive_parser.dart` (Ablauf von `FitParserService`) hatte keinen | ✅ 2026-11-30: rot |
| T50.7 | Fehlermeldungen des Plugins unter Android (W18) | gelesen | kein „Please update Submersion“ (constitution §3: Name nicht verwenden) | ✅ 2026-11-30: rot, 3 Stellen |
| T50.8 | `lib/features/` (W18, design.md §2) | Imports | nichts aus `data/` außer den zwei begründeten Ausnahmen (Sicherungs-Typen, Foto-Lader); Log-Kategorien kommen aus der Domäne | ✅ 2026-11-30: rot, `data/diagnostics` in 5 Dateien |
| T50.9 | Verbindung zum Tauchcomputer abgebrochen; Apple Health nicht lesbar; FIT-Datei unerwartet nicht lesbar oder Zeitüberschreitung (W12, ui-spec §4, §5.7, §5.8) | Fehleranzeige | zusätzlich „Logs an Entwickler senden“; nicht bei „zu groß“ und „kein Tauchgang“ | ✅ 2026-11-30: rot, fehlt |
| T50.10 | Import-Vorschau, „importieren“ läuft (W13.6) | Auswahl | Kästchen gesperrt, bis gespeichert ist | ✅ 2026-11-30: rot, bedienbar |
| T50.11 | Text in `primary`, `onSurfaceMuted`, `onSurface` auf `surfaceTint`, `surface`, `surfaceRaised`, hell und dunkel (W15) | Kontrast | jeweils ≥ 4,5 : 1 (WCAG AA) | ✅ 2026-11-30: rot, hell `primary` auf `surfaceTint` 4,30 : 1 |
| T50.12 | Tauchgang mit 3.600 Samples (1 h, jede Sekunde) und ein kurzer mit 3 (W16) | Logbuch-Liste laden | höchstens 121 Punkte je Tauchgang, mit Anfang, Ende und tiefstem Punkt, zeitlich sortiert; kurze Profile ganz | ✅ 2026-11-30: rot, 3.600 |
| T50.13 | Teilen-Layout `NaN,…`/`…,Infinity,…` (N3); Liste für die Statistik (N4); Ebenen-Chips im Profil (W15.2) | lesen bzw. anzeigen | Standard-Layout; neueste zuerst wie `listForDiver`; Chips mit Häkchen, nicht nur Farbe | ✅ 2026-11-30: rot |
| T50.14 | Tauchgang mit flachem Grund: 2.400 Samples genau auf Maximaltiefe (Review T50, Wichtig 3) | Logbuch-Liste | weiter höchstens 121 Punkte; nur der erste tiefste Punkt kommt extra dazu | ✅ 2026-11-30: rot, Hunderte Punkte |
| T50.15 | `${{ SECRETS.X }}`, `GitHub.Event`, `github['event']`, `secrets[matrix.k]`, `secrets [ 'X' ]`, `${{ secrets }}`, `secrets: inherit`, `contents: write` an einem Job außerhalb von release; `id-token: write` nur im Kommentar (Review T50, Wichtig 4, 5) | Policy | gemeldet; der Kommentar nicht | ✅ 2026-11-30: rot |

Tests: `test/tool/workflow_policy_test.dart` (T50.1–T50.4), `test/tool/android_manifest_policy_test.dart` (T50.5), `test/tool/provenance_test.dart` (T50.6–T50.8), `dive_computer_screen_test`, `health_import_test`, `fit_import_test` (T50.9), `test/features/save_failure_test.dart` (T50.10), `test/app/theme_test.dart` (T50.11), `test/data/local/list_profile_test.dart` (T50.12), `share_card_test`, `dive_repository_test`, `profile_chart_test` (T50.13), `list_profile_test`, `workflow_policy_test` (T50.14, T50.15).

**Umgesetzt (2026-11-29), T50.1–T50.5:**
- [x] `ci.yml`, Android-Job: Schritt „Kotlin unit tests“ (`:app:testDebugUnitTest`, `:libdivecomputer_plugin:testDebugUnitTest`) → T50.1 grün; damit laufen auch die Kotlin-Tests aus T46.4, T48.1, T48.5 zum ersten Mal.
- [x] `install_flutter.sh` prüft den Commit gegen `.github/flutter-commit.txt` (3.47.0 = `4cf24164…`); gilt für alle Workflows → T50.2 grün. Beim nächsten Flutter-Update beide Dateien ändern.
- [x] `ios-release.yml`: Makro-Prüfung vor dem Hochladen, ungenutztes `GIT_SHA` entfernt → T50.3 grün.
- [x] Workflow-Policy: W3 kein `write` oben, nirgends `id-token: write`; W4 auch `secrets['…']` und `toJSON(secrets)`; W5 Bedingung nur in genau der erlaubten Form; W7 auch `github.ref_name` und `inputs.*` → T50.4 grün. Manifest-Policy: `uses-permission-sdk-23`, leere Backup-Regeln → T50.5 grün.
- Dependabot (G6 „liefert nur Warnungen“): das sind die **Dependabot alerts** in den Repo-Einstellungen, keine `dependabot.yml` mit Update-PRs. Einschalten muss der Projektinhaber unter Settings → Code security.
- [x] Herkunftskopf in `fit_dive_parser.dart` → T50.6 grün (der Test prüft die Liste aus `THIRD_PARTY.md`; `shared_file_reader.dart` ist eigener Code). „Please update DiveDown“ statt „Submersion“ in drei Plugin-Meldungen → T50.7 grün. Log-Kategorien liegen jetzt in `lib/domain/diagnostics/diagnostic_log.dart` (`log_sanitizer.dart` exportiert sie weiter); `features/` importiert aus `data/` nur noch die zwei begründeten Ausnahmen → T50.8 grün.
- [x] „Logs an Entwickler senden“ bei abgebrochener Verbindung, bei Apple-Health-Lesefehler und bei unerwarteten FIT-Fehlern (nicht bei „zu groß“, „kein Tauchgang“) → T50.9 grün. Import-Vorschau: Auswahl während des Speicherns gesperrt → T50.10 grün.
- [x] W14: In den Einstellungen (Name, Startnummer, Neu nummerieren, Tauchcomputer vergessen) wird der `ProviderContainer` vor dem `await` geholt und danach aktualisiert; ein geschlossener Bildschirm wirft so nicht mehr, und das Logbuch wird trotzdem neu geladen. Tauchgang löschen: erst `context.mounted`, dann `ref`. Ohne eigenen Test (der Fehler tritt nur auf, wenn man die Seite während des Speicherns verlässt). Die übrigen Stellen aus W14 prüften schon `mounted`.
- [x] W15 Kontrast: helles `primary` `#0A6D72` (5,1 : 1 auf `surfaceTint`), helles `onSurfaceMuted` `#4A666E` (5,2 : 1); kaum sichtbar dunkler, die Tiefenkurve bleibt `#0B7A80`; ui-spec §1 nachgetragen → T50.11 grün. Das App-Icon behält seine Farbe.
- [x] W16 Teil 1: `_loadProfiles` dünnt in SQLite (Fensterfunktionen) auf höchstens `sparklinePoints` = 120 Punkte je Tauchgang aus, Anfang, Ende und tiefster Punkt bleiben; IDs in Blöcken zu 500 → T50.12 grün. Teil 2 und 3 (Monatsüberschriften und Schnellscroll ab 500 Einträgen, Layouts unter 360 dp, Querformat, Tablet) bleiben offen: seit T44 nur iPhone, und kein Tester hat mehr als ein paar Dutzend Tauchgänge.
- [x] N3 `ShareCardLayout.decode` lehnt nicht endliche Werte ab; N4 `listWithTanksForDiver` neueste zuerst; W15.2 Ebenen-Chips mit Häkchen → T50.13 grün. Ohne eigenen Test: N2 Entfernung bei Gegenpunkten ohne NaN (`h` auf 0–1 begrenzt), `_cut` trennt kein Emoji.
- **Offen nach Paket 3 (bewusst später):** Warn-Ereignisse in Fehlerfarbe mit Text, Achsenbeschriftung für Druck und Luftverbrauch (W13.1, W13.2); Hinweis „unplausible Messwerte entfernt“ in der Vorschau und Protokoll verworfener Samples (W13.6, K11-Rest); Fortschritt beim Wiederherstellen (W13.7); Farbe als einziges Merkmal bei Warn-Ereignissen und gelöschter Ausrüstung, 200 %-Schrift in Statistik und Formular, Abstände < 8 dp, Semantics im Vergleich (W15.2–W15.5); Monatsüberschriften, Schnellscroll, kleine Displays (W16.2, W16.3); Testlücken aus W20 (fragile Konfig-Tests, Dark-Theme-Kontrast in Widget-Tests, Navigation von „Logs senden“); übrige N-Punkte (N1, N4-Rest, N5). Keiner davon betrifft Datenschutz, Datenverlust oder Abstürze.
- Gesamt: `flutter test` 716/716, `flutter analyze` ohne Befund. Offen: Review (Phase 60).

**Review (Phase 60, 2026-11-30, `review.md`, Abschnitt „Review T50“):** keine kritischen Befunde, 7 wichtige. Behoben: Wichtig 3 nur der **erste** tiefste Punkt kommt extra dazu (`ROW_NUMBER … ORDER BY depth_m DESC, time_s`) → T50.14 grün; Wichtig 4/5 Policy ohne Groß-/Kleinschreibung, `secrets` per Ausdruck, mit Leerzeichen, bloß oder per `inherit`, `github['event']`, `write` an Jobs außerhalb von release, `id-token` aus dem YAML statt aus dem Text → T50.15 grün. Ohne eigenen Test: Wichtig 1 Tauchgang löschen aktualisiert die Liste über den Container und bietet „Rückgängig“ auch, wenn die Seite schon weg ist; Wichtig 2 Startnummer liest beide Repositories vor dem ersten `await`. Wichtig 6: der Kotlin-Schritt lief am 2026-11-29 auf dem Branch grün (Lauf 46289097639), mit allen Kotlin-Tests. Wichtig 7: die Makro-Prüfung im Release nutzt denselben Pfad wie `ci.yml` und scheitert laut, wenn er fehlt; sie zeigt sich beim nächsten Release. Nice-to-have: Doc-Kommentar von `LogEntry` an die richtige Stelle. Die Farben im Teilen-Bild (`share_card_painter.dart`) sind bewusst eigene; die App-Store-Screenshots werden mit dem nächsten Lauf von `screenshots.yml` neu erzeugt. `flutter test` 720/720.

**Release 2026-11-30 (T44–T50):** CI auf `main` grün (Lauf 46511286393, `39dc248`), iOS-Release-Lauf 46520902582 grün: Build 192 auf TestFlight. 2026-12-01: `screenshots.yml` neu gestartet (Lauf 46712733197) für die geänderten Farben aus T50.11; Store-Angaben als Vorlage in `docs/entwickler/app-store-eintrag.md`.

## T51: App-Store-Screenshots nachbessern (Lauf 46712733197 vom 2026-12-01)

Der Lauf war grün (5 PNGs in 1320 × 2868, Farben aus T50.11, nur erfundene Daten), aber auf allen Bildern steht das Band „DEBUG“ (`flutter drive` baut im Debug-Modus), und die Statistik zeigt „Länder 0“. „Länder“ zählt nur Tauchgänge an Katalog-Plätzen; wer Plätze von Hand eintippt, sieht ebenfalls „0“.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T51.1 | Beispiel-Logbuch `demo_logbook.dart` | in eine leere Datenbank schreiben | die Tauchgänge hängen an Katalog-Plätzen; `visitedCountries` enthält mindestens 3 Länder, darunter `EG` und `CH` | ✅ 2026-12-01: rot, leere Menge |
| T51.2 | `integration_test/screenshots/app_store.dart` | gelesen | schaltet das Band „DEBUG“ ab (`WidgetsApp.debugAllowBannerOverride = false`); die App selbst bleibt unverändert | ✅ 2026-12-01: rot, fehlt |
| T51.3 | Statistik, kein Tauchgang an einem Katalog-Platz (ui-spec §5.15) | öffnen | Zeile „Länder“ fehlt; mit Ländern bleibt sie (T39.5) | ✅ 2026-12-01: rot, „Länder 0“ |

Tests: `test/tool/screenshots_test.dart` (T51.1, T51.2), `test/features/logbook/statistics_test.dart` (T51.3).

**Umgesetzt (2026-12-01), T51.1–T51.3:**
- [x] Das Beispiel-Logbuch legt eigene Katalog-Einträge für seine 8 Plätze an (Ägypten, Schweiz, Österreich; IDs `demo-…`, weil das Aufnahme-Ziel den Start mit dem echten Katalog überspringt) und verknüpft die Tauchgänge samt Koordinaten; der Nachttauchgang im Zürichsee ist jetzt einer im Attersee → T51.1 grün.
- [x] `WidgetsApp.debugAllowBannerOverride = false` im Aufnahme-Ziel → T51.2 grün.
- [x] Statistik zeigt „Länder“ nur bei mindestens einem Land; ui-spec §5.15 nachgetragen → T51.3 grün, T39.5 weiter grün.
- Gesamt: `flutter test` 723/723, `flutter analyze` ohne Befund, Format sauber.
- 2026-12-01: `screenshots.yml` Lauf 46719006002 (`7d153fc`) grün: 5 PNGs in 1320 × 2868, kein Band „DEBUG“, Statistik „Länder 3“, nur erfundene Daten. Damit sind die Bilder für den Store fertig (Artefakt bis 31.12.2026).

## T52: Ereignisse und gelöschte Ausrüstung nicht nur über Farbe (Review Antigravity W13.1, W15.2-Rest; ui-spec §5.3, §6, §7)

Aus „Offen nach Paket 3“ unter T50. Ereignis-Punkte auf der Kurve waren alle in `depth`, Antippen zeigte keinen Text; in der Ereignis-Liste unterschieden sich Warnungen nur über die Punktfarbe; gelöschte Ausrüstung nur über `onSurfaceMuted`. ui-spec §5.3 (Punkte 4 und 5) und §6 (Ereignisse) am 2026-12-01 nachgetragen.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T52.1 | Tauchgang mit „Aufstieg zu schnell“ (40:00) und „Sicherheitsstopp“ (45:00); bzw. nur Sicherheitsstopp | Profil zeichnen | Warnung als Dreieck in `error`, sonst Punkt in `primary`; ohne Warnung nichts in `error` | ✅ 2026-12-01: rot, alles als Punkt in `depth` |
| T52.2 | dito, Zeitpunkt am tiefsten Punkt (23:00) | 60 s neben den Sicherheitsstopp tippen; 30 s neben die Warnung; weit weg (12:00) | Zeitpunkt springt auf 45:00 bzw. 40:00, Werte-Feld zeigt „Sicherheitsstopp“ bzw. „Aufstieg zu schnell“ mit Warn-Dreieck; weit weg keine Ereignis-Zeile | ✅ 2026-12-01: rot, kein Sprung, kein Text |
| T52.3 | dito | Ereignis-Liste im Detail | Warnung mit Warn-Dreieck, vorgelesen „Warnung: Aufstieg zu schnell“; Sicherheitsstopp ohne Dreieck | ✅ 2026-12-01: rot, nur farbiger Punkt |
| T52.4 | Tauchgang mit zwei Ausrüstungsteilen, eines gelöscht | Detail; Bearbeiten | am gelöschten Chip „(gelöscht)“, am anderen nicht | ✅ 2026-12-01: rot, kein Zusatz |

Test: `test/features/logbook/dive_events_test.dart` (T52.1–T52.4; der Fall „nur Sicherheitsstopp“ in T52.1 ist eine Absicherung und schon grün).

**Umgesetzt (2026-12-01), T52.1–T52.4:**
- [x] Profil: Warnungen als gefülltes Dreieck in `error`, andere Ereignisse als Punkt in `primary` (vorher `depth`) → T52.1 grün. Ein Tipp höchstens 16 dp neben einem Ereignis setzt den Zeitpunkt darauf; das Werte-Feld zeigt oben eine Zeile mit dem Text, bei Warnungen mit `warning_amber_rounded` in `error`, vorgelesen „Warnung: …“ → T52.2 grün. Gilt auch im Vollbild (gleiches `_pick`).
- [x] Ereignis-Liste: Warn-Dreieck statt rotem Punkt, `semanticsLabel` „Warnung: …“; andere Punkte jetzt in `primary` wie in ui-spec §5.3 → T52.3 grün.
- [x] `EquipmentName` (in `equipment_texts.dart`) zeigt gelöschte Teile gedämpft mit „(gelöscht)“ als eigenem Text, im Detail und im Formular → T52.4 grün. Neue Texte `eventWarningSpoken`, `equipmentDeletedSuffix`.
- Test-Anpassung während der Umsetzung: Farben werden per `toARGB32()` verglichen (die Farbe aus dem Theme und die aus `Paint.color` sind nicht `==`, obwohl gleich), und „Warnung: …“ wird ohne `^` gesucht, weil die Zeile die Uhrzeit mit vorliest.
- Gesamt: `flutter test` 729/729, `flutter analyze` ohne Befund, Format sauber. Damit sind W13.1 und W15.2 aus „Offen nach Paket 3“ (T50) erledigt.

## T53: Hinweis auf entfernte Messwerte und Protokoll (Review Antigravity W13.6, K11-Rest; ui-spec §5.9, security.md G1)

Aus „Offen nach Paket 3“ unter T50. `checkPlausibility` zählt entfernte Messpunkte und Druckwerte (`PlausibilityWarnings`), aber die Zahl geht verloren: die Vorschau zeigt den Hinweis aus §5.9 nicht, und entgegen G1 wird nichts geloggt. Außerdem zeigt die Vorschau bei einem ähnlichen Tauchgang „Gleiche Kennung, aber abweichende Daten“, solange der Vergleichs-Tauchgang nicht geladen ist. ui-spec §5.9 und security.md G1 am 2026-12-01 nachgetragen. Die Sperre während des Speicherns aus W13.6 ist seit T50.10 erledigt.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T53.1 | Tauchgang mit einem 80-°C-Messpunkt und einem Druck von 999 bar; ein sauberer | `ImportService.preview`, `importDives` | Ergebnis nennt `samplesDropped` 1, `pressuresDropped` 1; beim sauberen leer; auch für den gespeicherten | ✅ 2026-12-01: rot wegen `UnimplementedError` |
| T53.2 | dito | importieren; nur Vorschau | eine Zeile `INFO import implausible values removed: samples 1, pressures 1`, ohne die Werte 80 und 999; die Vorschau loggt nichts | ✅ 2026-12-01: rot, keine Zeile (Vorschau: Absicherung, grün) |
| T53.3 | FIT-Vorschau mit 2 von 3 bzw. 1 von 2 Tauchgängen mit entferntem Messpunkt; ohne; nur ein exaktes Duplikat | öffnen | „Bei 2 Tauchgängen …“ bzw. „Bei 1 Tauchgang wurden unplausible Messwerte entfernt.“; sonst keine Zeile | ✅ 2026-12-01: rot, keine Zeile (die beiden „keine Zeile“-Fälle: Absicherung, grün) |
| T53.4 | Vorschau mit ähnlichem Tauchgang, der nicht (mehr) zu laden ist | öffnen | „Ähnlicher Tauchgang vorhanden“, nie „Gleiche Kennung, aber abweichende Daten“ | ✅ 2026-12-01: rot, „Gleiche Kennung …“ |

Tests: `test/domain/import/import_warnings_test.dart` (T53.1, T53.2), `test/features/import/implausible_preview_test.dart` (T53.3, T53.4).

**Umgesetzt (2026-12-01), T53.1–T53.4:**
- [x] `ImportResult.warnings` (aus `checkPlausibility`) an `Saved`, `SkippedDuplicate`, `NeedsConfirmation`, `Failed`; `PlausibilityWarnings.removedValues` (Messpunkte oder Drücke entfernt, Sortieren zählt nicht) → T53.1 grün.
- [x] `ImportService` bekommt das Diagnose-Log (`importServiceProvider`) und schreibt beim Speichern je betroffenem Tauchgang `implausible values removed: samples N, pressures M`; die Vorschau loggt nichts → T53.2 grün.
- [x] Vorschau: Info-Zeile mit `previewValuesRemoved` (Einzahl/Mehrzahl) unter der Quelle, exakte Duplikate zählen nicht → T53.3 grün. Ähnlicher Tauchgang ohne geladenen Vergleich: `previewSimilarPlain` „Ähnlicher Tauchgang vorhanden“ → T53.4 grün.
- Gesamt: `flutter test` 738/738, `flutter analyze` ohne Befund, Format sauber. Damit ist W13.6 aus „Offen nach Paket 3“ (T50) erledigt, ebenso das Protokoll verworfener Samples (K11-Rest).

## T54: Befunde aus dem Review T51–T53 (`review.md`, 2026-12-02)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T54.1 | gelöschtes Teil, kurzer und langer Name, 320 dp, 200 % Schrift (W1) | Detail; Bearbeiten | kein Überlauf, „(gelöscht)“ ganz im Bild | ✅ 2026-12-02: rot, 63 px zu breit |
| T54.2 | Warnung bei 40:00, 320 dp, 200 % (W2) | Ereignis-Liste | Uhrzeit in einer Zeile | ✅ 2026-12-02: rot, 200 px hoch |
| T54.3 | Warnung und Sicherheitsstopp, hell und dunkel (W3, N4) | Profil zeichnen | Punkt mit größerem Kreis in `surface` darunter; genau ein Dreieck, an der Zeit der Warnung | ✅ 2026-12-02: rot, kein Rand (Dreieck: Absicherung, grün) |
| T54.4 | Protokoll wirft einen Fehler (W4) | importieren | ein `Saved`, kein zusätzliches `Failed` | ✅ 2026-12-02: rot, `Saved` und `Failed` |
| T54.5 | 40:00 Warnung und Gaswechsel, 40:10 noch eine Warnung (W5) | auf 40:00 tippen | beide Texte, jeder einmal | ✅ 2026-12-02: rot, Gaswechsel fehlt |
| T54.6 | Vollbild gezoomt, Ereignis knapp links vom Ausschnitt (N1) | linken Rand antippen | keine Ereignis-Zeile | ✅ 2026-12-02: rot, Ereignis gewählt |

Tests: `test/features/logbook/dive_events_review_test.dart` (T54.1–T54.3, T54.5, T54.6), `test/domain/import/import_warnings_test.dart` (T54.4).

**Umgesetzt (2026-12-02), T54.1–T54.6:**
- [x] `EquipmentName` bricht um (`Wrap`) → T54.1 grün. Uhrzeit mit Mindestbreite, die mit der Schrift wächst → T54.2 grün.
- [x] Punkte und Dreiecke mit Rand in `surface` → T54.3 grün.
- [x] Protokollfehler getrennt abgefangen (`_logRemoved`) → T54.4 grün.
- [x] Werte-Feld zeigt alle Ereignisse am gewählten Messpunkt, jede Art einmal → T54.5 grün. Gezoomt zählen nur sichtbare Ereignisse → T54.6 grün.
- Gesamt: `flutter test` 749/749, `flutter analyze` ohne Befund, Format sauber. Nicht am Gerät geprüft.

## T55: Achsenbeschriftung und Minutentabelle (Review Antigravity W13.2; ui-spec §6)

Die Druckachse zeigt nur „0 bar“, die Achse für den Luftverbrauch nichts. Die Minutentabelle hat keine Spaltenköpfe und keinen Puls (die Zeilen je Minute sind seit T49.8 erledigt).

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T55.1 | Druck bis 203,4 bar; Luftverbrauch bis 24,26 l/min; Temperatur; Puls | `rightAxisLabels` | kleinster und größter Wert mit Einheit an der richtigen Höhe; nichts an → nichts | ✅ 2026-12-02: rot wegen `UnimplementedError` |
| T55.2 | je zwei Achsen gleichzeitig | dito | vier Beschriftungen im Diagramm, mindestens 12 dp auseinander; jede passt in Manrope neben das Diagramm | ✅ 2026-12-02: rot wegen `UnimplementedError` |
| T55.3 | gemessener Druck | Druck bzw. Luftverbrauch ein- und ausschalten | je zwei Beschriftungen mehr | ✅ 2026-12-02: rot, Druck eine |
| T55.4 | Tauchgang mit Temperatur und Druck | Minutentabelle | Köpfe „Zeit“, „Tiefe“, „Temperatur“, „Flaschendruck“, kein „Puls“ | ✅ 2026-12-02: rot, keine Köpfe |
| T55.5 | Tauchgang nur mit Puls | Minutentabelle | „Puls“ mit „95 /min“, keine leeren Spalten | ✅ 2026-12-02: rot, kein Puls |

Tests: `test/features/logbook/profile_axes_test.dart`.

**Umgesetzt (2026-12-02), T55.1–T55.5:**
- [x] `rightAxisLabels` (`profile_axes.dart`) berechnet Text und Höhe und rückt Beschriftungen auseinander; Rand rechts 60 statt 34 dp → T55.1–T55.3 grün. Die Druckachse reicht jetzt bis zum größten Druck, nicht nur bis zum Startdruck.
- [x] Minutentabelle mit Spaltenköpfen, Puls und nur gefüllten Spalten → T55.4, T55.5 grün.
- Gesamt: `flutter test` 761/761, `flutter analyze` ohne Befund, Format sauber. Als Bild geprüft (375 dp, hell und dunkel), nicht am Gerät. Offen: Review (Phase 60). Damit ist W13.2 erledigt.

## T56: Befunde aus dem Review T54/T55 (`review.md`, 2026-12-02)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T56.1 | Temperatur, Druck und Puls; 375 dp mit 100 % und 200 %, 320 dp mit 200 % | Minutentabelle | Köpfe und Werte auf einer Zeile, letzte Spalte erreichbar | ✅ 2026-12-02: rot, Umbruch |
| T56.2 | Temperatur und Druck | Minutentabelle vorlesen | „Zeit 1:00, Tiefe 10,0 m, Temperatur 21 °C, Flaschendruck 197 bar“ als ein Text | ✅ 2026-12-02: rot, fehlt |
| T56.3 | 3.600 und 14.400 Messpunkte | `AirProfile.at` für jeden | Zeit wächst weniger als 10-fach | ✅ 2026-12-02: rot, 15-fach |
| T56.4 | Druck steigt von 150 auf 200 bar | Profil zeichnen | Kurve bleibt im Diagramm | Absicherung, grün; Gegenprobe mit kaputtem Code rot (53 px zu hoch) |
| T56.5 | Vollbild gezoomt, Ereignisse innerhalb und außerhalb | zeichnen | nur die sichtbaren | ✅ 2026-12-02: rot, alle gezeichnet |
| T56.6 | Luftverbrauch 100,5, 123,4 und 200 l/min | Beschriftung | passt mit 2 dp Reserve | ✅ 2026-12-02: rot, 62,1 von 60 dp |
| T56.7 | gelöschtes Teil mit sehr langem Namen, 320 dp, 200 % | Detail | endet mit „…“, „(gelöscht)“ bleibt | ✅ 2026-12-02: rot, ohne „…“ |

Tests: `test/features/logbook/profile_review_test.dart`.

**Umgesetzt (2026-12-02), T56.1–T56.7:**
- [x] Minutentabelle mit Spalten so breit wie ihr Text, seitlich verschiebbar → T56.1 grün. Bei 100 % Schrift ist ohne Schieben alles sichtbar: fünf Spalten auf 375 dp, vier auf 320 dp (Test ergänzt, weil ein Bild einen abgeschnittenen Kopf zeigte). Zeilen als ein Satz vorgelesen → T56.2 grün.
- [x] `AirProfile` sucht per Halbierung; Druck je Messpunkt einmal für Achse und Kurve → T56.3 grün, T56.4 weiter grün.
- [x] Gezoomt nur sichtbare Ereignisse → T56.5 grün. Rand rechts 66 dp → T56.6 grün. `EquipmentName` mit „…“ → T56.7 grün.
- Gesamt: `flutter test` 771/771, `flutter analyze` ohne Befund, Format sauber. Als Bild geprüft (375 dp, hell), nicht am Gerät. Kein weiteres Review.

## T57: Fortschritt beim Wiederherstellen (Review Antigravity W13.7; ui-spec §5.12)

Nach „Wiederherstellen“ passiert bis zum Ergebnis nichts Sichtbares, und die App bleibt bedienbar, obwohl die Datenbank geschlossen ist. (Der abgebrochene Teilen-Dialog aus W13.7 ist seit T49.4 erledigt.)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T57.1 | Wiederherstellen läuft | warten | „Logbuch wird wiederhergestellt …“ mit Kreis, vorgelesen; danach „Wiederhergestellt“ | ✅ 2026-12-02: rot, nichts zu sehen |
| T57.2 | dito | Beginn der Arbeit | Dialog ist vorher sichtbar | ✅ 2026-12-02: rot |
| T57.3 | dito | Zurück; daneben tippen | Dialog bleibt, nur ein Versuch | ✅ 2026-12-02: rot |
| T57.4 | Ersetzen scheitert; Datei abgelehnt | Ergebnis | Dialog weg, Meldung da, App bedienbar | ✅ 2026-12-02: rot |
| T57.5 | unerwarteter Fehler | Ergebnis | Dialog weg, „Wiederherstellen fehlgeschlagen …“, App startet neu | ✅ 2026-12-02: rot |

Tests: `test/features/settings/backup_test.dart`.

**Umgesetzt (2026-12-02), T57.1–T57.5:**
- [x] `_restoreLocked` (`backup_flows.dart`): nicht schließbarer Dialog, 300 ms Zeit zum Einblenden, dann die Arbeit; der Dialog verschwindet immer, ein unerwarteter Fehler gilt als `RestoreFailed`. Neuer Text `restoreRunning` → T57.1–T57.5 grün.
- Gesamt: `flutter test` 777/777, `flutter analyze` ohne Befund, Format sauber. Nicht am Gerät geprüft. Offen: Review (Phase 60). Damit ist W13.7 erledigt.

## T58: Große Schrift (Review Antigravity W15.3; ui-spec §4, §7)

Gemessen mit Manrope, 320 dp, 200 % Schrift.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T58.1 | 120 Tauchgänge im Jahr 2026 | Statistik, „PRO JAHR“ | Jahr und Anzahl auf einer Zeile | ✅ 2026-12-02: rot, 80 px hoch |
| T58.2 | Sicherung fällig | Logbuch | Satz mit Platz, Knopf darunter, ✕ im Bild | ✅ 2026-12-02: rot, Satz 5 px breit |
| T58.3 | „Zuletzt bei …“ für Blei und Bedingungen; keine Ausrüstung | Formular | Satz mit Platz, Knopf darunter | ✅ 2026-12-02: rot, 76 bzw. 4 px breit |
| T58.4 | normale Schrift, keine Ausrüstung | Formular | Knopf bleibt neben dem Satz | Absicherung, grün |

Tests: `test/features/large_text_test.dart`.

**Umgesetzt (2026-12-02), T58.1–T58.4:**
- [x] `HintRow` (`features/common/hint_row.dart`): ab 120 % Schrift steht der Knopf unter dem Satz; genutzt in der Sicherungs-Erinnerung und im Formular → T58.2–T58.4 grün. Spalten in „PRO JAHR“ wachsen mit der Schrift → T58.1 grün.
- Gesamt: `flutter test` 782/782, `flutter analyze` (lib, test) ohne Befund, Format sauber. Nicht am Gerät geprüft. Offen: Review (Phase 60). Damit ist W15.3 erledigt.

## T59: Abstand zwischen Tippzielen (Review Antigravity W15.4; ui-spec §7: mindestens 8 dp)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T59.1 | Formular, 320 dp, fünf Ausrüstungsteile | Chips messen | mindestens 8 dp Abstand | ✅ 2026-12-02: rot, 6 dp |
| T59.2 | Formular | Sterne messen | mindestens 8 dp, alle fünf auf einer Zeile | ✅ 2026-12-02: rot, kein Abstand |
| T59.3 | Profil mit drei Ebenen | Chips messen | mindestens 8 dp, auch zwischen den Zeilen | ✅ 2026-12-02: rot, 0 dp |
| T59.4 | Sicherung fällig | „Jetzt sichern“ und ✕ | mindestens 8 dp | ✅ 2026-12-02: rot, 0 dp |
| T59.5 | Teilen-Seite, 200 % Schrift | Oben/Mitte/Unten | mindestens 8 dp, auch zwischen den Zeilen | ✅ 2026-12-02: rot, 4 dp |

Test: `test/features/touch_spacing_test.dart`.

**Umgesetzt (2026-12-02), T59.1–T59.5:**
- [x] Chips, Sterne, Ebenen-Chips und Teilen-Knöpfe mit 8 dp Abstand, `HintRow` mit 8 dp vor ✕ → T59.1–T59.5 grün. T59.4 misst mit Manrope (die Testschrift passt nicht auf 320 dp).
- Gesamt: alle Tests außer T60.1 grün (787 von 788), `flutter analyze` ohne Befund, Format sauber. Nicht am Gerät geprüft. Offen: Review (Phase 60). Damit ist W15.4 erledigt.

## T60: Datenbank vor dem Neustart schließen (Review T56/T57, `review.md`)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T60.1 | der Ordner des Logbuchs ist nicht lesbar | `AppBackupActions.restore` | `RestoreFailed`, Datenbank geschlossen | ✅ 2026-12-02: rot, Fehler fliegt durch |

Test: `test/app/backup_actions_test.dart`.

**Umgesetzt (2026-12-02), T60.1:**
- [x] `AppBackupActions.restore` fängt jeden Fehler ab, schließt die Datenbank und meldet `RestoreFailed` → T60.1 grün.
- Gesamt: `flutter test` 788/788, `flutter analyze` ohne Befund, Format sauber. Nicht am Gerät geprüft.

## T61: Vorlesen in Vorschau und Vergleich (Review Antigravity W15.5; ui-spec §5.9, §7)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T61.1 | Vorschau mit zwei Tauchgängen | Kästchen vorlesen | Datum, Uhrzeit, Tiefe, Dauer | ✅ 2026-12-02: rot, leer |
| T61.2 | dito | Kästchen vorlesen und antippen | an/aus wird gesagt, antippbar | Absicherung, grün |
| T61.3 | Vergleich mit ähnlichem Tauchgang | Diagramm vorlesen | Tiefe und Dauer beider | ✅ 2026-12-02: rot, fehlt |
| T61.4 | dito | Zeile vorlesen | als Ganzes, mit „abweichend“ bei Unterschied | ✅ 2026-12-02: rot, lose Werte |

Test: `test/features/import/import_semantics_test.dart`.

**Umgesetzt (2026-12-02), T61.1–T61.4:**
- [x] Kästchen mit `semanticLabel` (Nummer, Datum, Uhrzeit, Tiefe, Dauer) → T61.1 grün, T61.2 weiter grün. Vergleich: Diagramm beschrieben, Zeilen als Ganzes mit „abweichend“, fehlende Werte „ohne Angabe“ → T61.3, T61.4 grün.
- Gesamt: `flutter test` 792/792, `flutter analyze` (lib, test) ohne Befund, Format sauber. Nicht mit TalkBack oder VoiceOver geprüft. Offen: Review (Phase 60). Damit ist W15.5 erledigt.

## T62: Großes Logbuch (W16.2) – zurückgestellt

Entscheidung vom 2026-12-02: erst nach der App-Store-Version. Kein Tester hat mehr als ein paar Dutzend Tauchgänge, und die Logbuch-Liste müsste umgebaut werden. Die roten Tests und die Ergänzung der ui-spec liegen auf dem lokalen Zweig `t62-grosses-logbuch` (`7ef4fac`, nicht gepusht).

## T63: Kleine Displays (Review Antigravity W16.3; ui-spec §8)

Gemessen mit Manrope. Offen bleiben aus W16.3 das Querformat-Detail (60 % / 40 %) und die Ansicht für Tablets.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T63.1 | 320 und 359 dp breit | Detail, Kennzahlen | untereinander | ✅ 2026-12-02: rot, 2 bzw. 3 nebeneinander |
| T63.2 | 360 dp breit | dito | drei nebeneinander | Absicherung, grün |
| T63.3 | sieben Seiten, 320 × 568, 568 × 320 (je 100 % und 200 % Schrift) und 844 × 390 | öffnen, scrollen | kein Überlauf | Absicherung, grün |

Test: `test/features/small_display_test.dart`.

**Umgesetzt (2026-12-02), T63.1–T63.3:** Kennzahlen unter 360 dp einspaltig → T63.1 grün, T63.2 und T63.3 weiter grün. Querformat-Detail und Tablet-Ansicht nach Entscheidung vom 2026-12-02 bis nach der App-Store-Version zurückgestellt. Offen: Review (Phase 60).

## T64: Befunde aus dem Review T58–T60 (`review.md`, 2026-12-02)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T64.1 | Vollbild, 568 × 320 und 667 × 375, 100 % und 200 %, Druck und Puls | öffnen | Diagramm mindestens 150 dp, alle Chips erreichbar | ✅ 2026-12-02: rot, 100, 4 und 125 dp |
| T64.2 | Ausrüstung, 320 dp, 200 % | öffnen, Art aufklappen | kein Überlauf | ✅ 2026-12-02: rot, 12 px |
| T64.3 | Detail, 320 dp, 200 % | „Als Tabelle anzeigen“, „Vollbild“ | 8 dp Abstand | ✅ 2026-12-02: rot, 0 dp |
| T64.4 | Erinnerung, 320 dp, 200 % | vorlesen | „Jetzt sichern“ vor „ausblenden“, 8 dp Abstand | ✅ 2026-12-02: rot |
| T64.5 | `HintRow` bei 100, 115, 130 %; Ebenen-Chips nebeneinander | messen | Knopf erst ab 130 % darunter; 8 dp | Absicherung, grün |
| T64.6 | Schließen der Datenbank scheitert einmal | wiederherstellen | zweiter Versuch, `RestoreFailed` | ✅ 2026-12-02: rot, ein Versuch |
| T64.7 | Datei abgelehnt | wiederherstellen | Datenbank bleibt offen | Absicherung, grün |
| T64.8 | Schreiben und Zurückholen scheitern | wiederherstellen | `oldLogbookKept` falsch, eigene Meldung | ✅ 2026-12-02: rot, „unverändert“ |

Tests: `test/features/layout_review_test.dart`, `test/app/backup_actions_test.dart`, `test/data/backup/logbook_backup_test.dart`, `test/features/settings/backup_test.dart`.

**Umgesetzt (2026-12-02), T64.1–T64.8:**
- [x] Vollbild: Ebenen-Chips in einer verschiebbaren Zeile neben dem Titel → T64.1 grün. Der T38-Test schiebt den Chip jetzt erst ins Bild. Ausrüstung: Auswahl nutzt die Breite → T64.2 grün. Abstand → T64.3 grün. `HintRow` mit fester Lesereihenfolge → T64.4 grün.
- [x] `AppBackupActions.restore` schließt nach jedem `RestoreFailed` → T64.6 grün. `RestoreFailed.oldLogbookKept` und eigene Meldung → T64.8 grün.
- Gesamt: `flutter test` 844/844, `flutter analyze` ohne Befund, Format sauber. Vollbild als Bild geprüft, nicht am Gerät. Offen: Review (Phase 60) von T61, T63, T64. Bekannt: Nach einem Doppelfehler würde ein weiterer Versuch die Kopie `before-restore.sqlite` überschreiben.

## T65: Befunde vom Handytest (S25, Android 17, Build 228, 2026-12-02)

Am Handy in Ordnung: Update über die Play-Version (Logbuch erhalten), Profil mit Temperatur, Minutentabelle, Vollbild, Statistik, Formular, Import, Einstellungen bei 100 %; Kennzahlen, Chips und Abstände bei 200 %. Mangels Daten nicht geprüft: Druck, Luftverbrauch, Ereignisse, Import-Vorschau, Sicherungs-Erinnerung, „Zuletzt bei …“. Offen beim Nutzer: Zoom, TalkBack, Wiederherstellen.

Die Statistik war mit T58.1 nur für gleichmäßige Vergrößerung behoben. Android vergrößert seit Version 14 große Schrift weniger als kleine (Review T58–T60, N4).

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T65.1 | 360 dp, 200 % wie Android 14+ | Statistik | „2026“ auf einer Zeile | ✅ 2026-12-02: rot, 57 statt 65 dp |
| T65.2 | dito, Flossen als Standard | Einstellungen | „Flossen“ auf einer Zeile | ✅ 2026-12-02: rot, 89 statt 95 dp |
| T65.3 | 360 dp, 200 % | neuer Tauchgang | Titel ganz lesbar | ✅ 2026-12-02: rot, abgeschnitten |
| T65.4 | ein bzw. zwei Tauchgänge | Logbuch | „Tauchgang“ bzw. „Tauchgänge“ | ✅ 2026-12-02: rot, „1 Tauchgänge“ (zwei: Absicherung, grün) |
| T65.5 | 360 dp, 200 % | Logbuch | beide Kacheln gleich hoch | ✅ 2026-12-02: rot, bis 44 dp Unterschied |

Test: `test/features/phone_test_findings_test.dart`.

**Umgesetzt (2026-12-02), T65.1–T65.5:**
- [x] „PRO JAHR“ als Tabelle mit Spalten so breit wie ihr Text → T65.1 grün, T58.1 weiter grün. „Standard“ rückt bei Platzmangel nach unten → T65.2 grün. Formular-Titel wird kleiner statt abgeschnitten → T65.3 grün. „Tauchgang“/„Tauchgänge“ → T65.4 grün. Kacheln gleich hoch → T65.5 grün.
- Gesamt: `flutter test` 850/850, `flutter analyze` ohne Befund, Format sauber. Offen: am Handy nachprüfen, Review (Phase 60) von T61 und T63–T65.
- 2026-12-02 am S25 nachgeprüft (Build 230, `ca0b07f`): T65.1–T65.5 bei 200 % Schrift in Ordnung, Logbuch erhalten. Zoom im Vollbild und TalkBack in der Minutentabelle vom Nutzer geprüft („Beides klappt“). Offen: Druck, Luftverbrauch, Ereignisse, Import-Vorschau, Vergleich, Sicherungs-Erinnerung, „Zuletzt bei …“, Wiederherstellen.

## T66: Das alte Logbuch übersteht ein gescheitertes Wiederherstellen

Offenes Risiko aus T64: Ein zweiter Versuch nach einem Doppelfehler überschreibt die letzte gute Kopie (`before-restore.sqlite`). Beim Schreiben der Tests zeigte sich außerdem: Die neue Datenbank wird direkt über die alte geschrieben. Wird die App mittendrin beendet, ist das Logbuch beschädigt.

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T66.1 | Schreiben ist zu einem Drittel fertig | Logbuch lesen | noch das alte | ✅ 2026-12-02: rot, beschädigt |
| T66.2 | Schreiben scheitert, die Kopie ist weg | wiederherstellen | altes Logbuch unversehrt, `oldLogbookKept` wahr | ✅ 2026-12-02: rot |
| T66.3 | Logbuch beschädigt (keine Datenbank, leer, abgeschnitten), gute Kopie da | wiederherstellen | gute Kopie bleibt | ✅ 2026-12-02: rot, überschrieben |
| T66.4 | Logbuch in Ordnung, ältere Kopie da | wiederherstellen | Kopie wird erneuert | Absicherung, grün |
| T66.5 | Wiederherstellen gelingt bzw. scheitert | Ordner ansehen | nur Logbuch und Kopie, kein Rest | Absicherung, grün |

Geplant: zuerst in eine zweite Datei schreiben, dann umbenennen; nur ein lesbares Logbuch ersetzt die Kopie. Dann bleibt in T64.8 (Datenschicht, T46.12) das alte Logbuch erhalten; die Erwartung dort ändert sich zu `oldLogbookKept` wahr. Die Meldung für den Doppelfehler bleibt.

Test: `test/data/backup/logbook_backup_test.dart`.

**Umgesetzt (2026-12-02), T66.1–T66.5:**
- [x] Neue Datenbank wird nach `divedown….new` geschrieben und dann umbenannt → T66.1, T66.2 grün. Die Kopie wird nur aus einem lesbaren Logbuch erneuert (`quick_check` und Tabelle `divers`) → T66.3 grün, T66.4, T66.5 weiter grün. T46.12 erwartet jetzt ein erhaltenes Logbuch; der Fall „beschädigt“ aus T64.8 hat einen eigenen Test.
- Gegenprobe mit kaputtem Code (Kopie immer ersetzen; direkt schreiben): Tests schlagen an.
- `flutter test` 859/859, `flutter analyze` ohne Befund, Format sauber. Offen: am Handy prüfen, Review (Phase 60) von T61 und T63–T66.

## T67: Befunde aus dem Review T61, T63–T66 (`review.md`, 2026-12-02)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T67.1 | Logbuch leicht beschädigt, daneben eine gute bzw. unlesbare Kopie | wiederherstellen | Logbuch liegt als zweite Kopie da, die gute Kopie bleibt | ✅ 2026-12-02: rot, keine zweite Kopie |
| T67.2 | dito, zweite Kopie lässt sich nicht schreiben | wiederherstellen | `RestoreFailed`, nichts ersetzt | ✅ 2026-12-02: rot, `Restored` |
| T67.3 | Logbuch fehlt bzw. ist leer, gute Kopie da, Wiederherstellen scheitert, App startet neu, neuer Taucher ohne Tauchgang | noch einmal wiederherstellen | gute Kopie bleibt | ✅ 2026-12-02: rot, überschrieben |
| T67.4 | kein Logbuch, Schreiben scheitert | wiederherstellen | `oldLogbookKept` wahr | Absicherung, grün |
| T67.5 | `-wal`, `-shm`, `-journal` liegen da | wiederherstellen | entfernt | Absicherung, grün |
| T67.6 | Logbuch unlesbar, Schreiben scheitert; keine, unlesbare, gute Kopie | wiederherstellen | `copyKept` falsch, falsch, wahr | ✅ 2026-12-02: rot, immer wahr (gute Kopie: Absicherung, grün) |
| T67.7 | dito ohne lesbare Kopie | Meldung lesen | verspricht keine Kopie | ✅ 2026-12-02: rot, „Eine Kopie liegt noch …“ |
| T67.8 | Import-Vorschau | vorlesen | Datum, Tiefe, Dauer je Tauchgang einmal | ✅ 2026-12-02: rot, zweimal |
| T67.9 | Datei abgelehnt (T64.7) | wiederherstellen | Datenbank wird nie geschlossen | Absicherung, grün |
| T67.10 | Vergleich, ein Wert fehlt | vorlesen | „ohne Angabe“ | Absicherung, grün |

Geplant: Das alte Logbuch wird immer kopiert. Die Kopie `before-restore.sqlite` ersetzt nur ein lesbares Logbuch mit mindestens einem Tauchgang, oder wenn es sie noch nicht gibt. Sonst geht das Logbuch nach `before-restore-second.sqlite`. Maßstab sind Tauchgänge und nicht Taucher (Vorschlag im Review), weil man die Einstellungen erst mit einem Taucher erreicht. Neue Meldung: „Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch kann nicht gelesen werden. Lösche die App nicht und melde dich beim Entwickler.“ (ui-spec §5.12 wird mit der Umsetzung ergänzt.) Das Logbuch in den T66-Tests hat dafür jetzt einen Tauchgang.

Nicht in T67: N1–N4, N6, N7 und ein Weg, an die Kopie zu kommen (W3 c).

Tests: `test/data/backup/logbook_backup_test.dart`, `test/app/backup_actions_test.dart`, `test/features/settings/backup_test.dart`, `test/features/import/import_semantics_test.dart`. `RestoreFailed.copyKept` gibt es nur als Platzhalter. Gegenprobe für T67.4, T67.5, T67.9, T67.10: Tests schlagen an. `flutter test`: 863 grün, 9 rot (nur T67); `flutter analyze` ohne Befund, Format sauber.

**Umgesetzt (2026-12-02), T67.1–T67.10:**
- [x] Das alte Logbuch wird immer kopiert, beschädigt oder ohne Tauchgang nach `before-restore-second.sqlite`, wenn es schon eine Kopie gibt → T67.1–T67.3 grün. `copyKept` und eigene Meldung → T67.6, T67.7 grün (ui-spec §5.12 ergänzt).
- [x] Import-Vorschau: Kästchen und Text werden als eine Zeile vorgelesen, „Vergleichen“ bleibt ein eigener Knopf darunter → T67.8 grün, T61.1, T61.2 weiter grün.
- Gegenprobe mit kaputtem Code: sechs Änderungen, jede von einem Test gefunden. `flutter test` 872/872, `flutter analyze` ohne Befund, Format sauber. Offen: Review (Phase 60), am Handy prüfen.

## T68: Befunde aus dem Review T67 (`review.md`, 2026-12-02)

| Nr. | Ausgangslage | Aktion | Erwartet | Status |
|---|---|---|---|---|
| T68.1 | Logbuch leicht beschädigt, ältere Kopie da | erst eine Sicherung ohne Tauchgänge, dann die richtige wiederherstellen | beide alten Logbücher noch da | ✅ 2026-12-02: rot, das beschädigte ist weg |
| T68.2 | erste Kopie unlesbar, zweite lesbar, Logbuch 0 Byte | wiederherstellen (scheitert bzw. gelingt) | zweite Kopie bleibt | ✅ 2026-12-02: rot, überschrieben |
| T68.3 | dasselbe beschädigte Logbuch | dreimal wiederherstellen, scheitert | keine dritte Kopie | Absicherung, grün; Gegenprobe erst mit der Umsetzung |
| T68.4 | leicht beschädigt, aber lesbar; ohne bzw. mit älterer Kopie; Schreiben scheitert | wiederherstellen | `oldLogbookKept` wahr | ✅ 2026-12-02: rot, falsch |
| T68.5 | Logbuch unlesbar, schon das Kopieren scheitert, gute Kopie da | wiederherstellen | `oldLogbookKept` falsch, `copyKept` wahr | ✅ 2026-12-02: rot, „unverändert“ |
| T68.6 | nur die zweite Kopie lesbar, Schreiben scheitert | wiederherstellen | `copyKept` wahr, zweite Kopie bleibt | ✅ 2026-12-02: rot, falsch |
| T68.7 | Logbuch nur mit gelöschtem Tauchgang, ältere Kopie da | wiederherstellen | zählt nicht als leer | Absicherung, grün |
| T68.8 | Import-Vorschau mit „Vergleichen“ | messen | 8 dp zu beiden Zeilen | ✅ 2026-12-02: rot, 0 dp |
| T68.9 | dito | vorlesen | „Vergleichen“ nicht Teil der Zeile | Absicherung, grün |
| T68.10 | Import-Vorschau | Text der Zeile antippen | wählt an und ab | Absicherung, grün |
| T68.11 | Import läuft | Zeile antippen, „Vergleichen“ | beides gesperrt | Absicherung, grün |

Geplant: Ein beschädigtes oder leeres Logbuch überschreibt eine andere Kopie nur, wenn diese leer ist oder denselben Inhalt hat; sonst kommt eine weitere Kopie dazu. Für die Meldung zählt, ob sich Taucher und Tauchgänge lesen lassen, auch wenn schon das Kopieren scheitert; alle Kopien zählen. „Vergleichen“ bekommt 8 dp Abstand.

Zurückgestellt (Review T67): N2, N3, N5 und die Beschreibung der Kopien in security.md O1.

Tests: `test/data/backup/logbook_backup_test.dart`, `test/features/import/import_semantics_test.dart`, `test/features/save_failure_test.dart`. Gegenprobe für T68.7, T68.9 bis T68.11: Tests schlagen an. `flutter test`: 877 grün, 8 rot (nur T68); `flutter analyze` ohne Befund, Format sauber.

**Umgesetzt (2026-12-02), T68.1–T68.12:**
- [x] Ein beschädigtes oder leeres Logbuch ersetzt nur eine Kopie, die leer ist oder denselben Inhalt hat; sonst kommt eine weitere dazu (`before-restore-second.sqlite`, dann `before-restore-3.sqlite` usw.) → T68.1, T68.2 grün. Eine Datei mit 0 Byte wird nicht kopiert. Für die Meldung zählt, ob Taucher und Tauchgänge lesbar sind, in allen Kopien → T68.4–T68.6 grün.
- [x] Kopiert wird erst in eine Teil-Datei, dann umbenannt. T68.12 (in T68.5): nach einem Fehler bleibt keine Teil-Datei.
- [x] „Vergleichen“ mit 8 dp Abstand → T68.8 grün.
- Gegenprobe: sechs Änderungen am Code, jede von einem Test gefunden, auch T68.3. `flutter test` 885/885, `flutter analyze` ohne Befund, Format sauber. Offen: Review (Phase 60), am Handy prüfen.
- 2026-12-02, Review T68 (`review.md`): nichts Kritisches oder Wichtiges. N1 geschlossen: T68.13 (drei verschiedene beschädigte Logbücher bleiben alle erhalten), Absicherung, grün, Gegenprobe schlägt an. `flutter test` 886/886. Zurückgestellt: N2 bis N7 und die Beschreibung der Kopien in security.md O1. Offen: am Handy prüfen.
- 2026-12-02: CI für `c129739` grün. Build 238 am S25 als Update installiert, Logbuch erhalten (1 Tauchgang). Handytest durch den Nutzer: „hat geklappt“, ohne Einzelangaben; die Sicherungs-Erinnerung ließ sich nach frischer Sicherung nicht sehen. Build 238 zu TestFlight hochgeladen (Lauf 46968355485), am iPhone noch nicht geprüft.

## T69: Rundgang bei der ersten Nutzung (ui-spec §5.17)

Status: **Entwurf und Testfälle abgenommen am 2026-12-03.** Wunsch des Nutzers: ein Tutorial, das bei der ersten Nutzung einmal alle Funktionen vorstellt. Für ein Update nach Version 1.0.

Entscheidungen des Nutzers (2026-12-03): Seiten zum Durchwischen · nach dem Anlegen des Tauchers · überspringbar und später in den Einstellungen wieder zu sehen · nach einem Update erscheint nichts von selbst. Verworfen: Hinweise an den echten Knöpfen (beim ersten Start gibt es noch kein Profil, schwierig bei 200 % Schrift und TalkBack), beides zusammen (doppelte Arbeit).

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T69.1 | kein Taucher | Name, „Los geht’s“ | Rundgang Seite 1, ohne Tab-Leiste; Taucher gespeichert; Tastatur zu | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.2 | Rundgang nach „Los geht’s“ | sechsmal den Knopf unten tippen | alle 6 Titel und Punkte in der richtigen Reihenfolge, dann das leere Logbuch | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.3 | dito, Seiten 1 bis 5 | „Überspringen“ | Logbuch; auf Seite 6 gibt es den Knopf nicht | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.4 | dito | wischen, „Zurück“ | eine Seite vor bzw. zurück, „2 von 6“ stimmt; auf Seite 1 kein „Zurück“ | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.5 | dito | Zurück-Taste von Android | Seite 3 → Seite 2; Seite 1 → Logbuch, die App bleibt offen | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.6 | Rundgang auf Seite 2 beendet (Überspringen bzw. App neu gestartet) | App starten | Logbuch, kein Rundgang | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.7 | Taucher und Tauchgänge da (Update, Wiederherstellen) | App starten | Logbuch, kein Rundgang | Absicherung, grün |
| T69.8 | Einstellungen | „Rundgang ansehen“ unter HILFE | Seite 1 mit „Schließen“ | ✅ 2026-12-03: rot, „Rundgang ansehen“ fehlt |
| T69.9 | dito | „Schließen“, Zurück-Taste auf Seite 1, „Fertig“ | jedes Mal zurück in den Einstellungen; Name und Tauchgänge unverändert | ✅ 2026-12-03: rot, „Rundgang ansehen“ fehlt |
| T69.10 | Android; iPhone mit iOS 17; iPhone mit älterem iOS; Apple Health nicht verfügbar | Seite 1 | Punkt „Apple Health“: nein; ja; ja; nein | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.11 | 320 × 568 dp bei 200 % Schrift; 360 dp bei 200 % wie Android 14+; 640 × 320 dp | alle 6 Seiten, beide Einstiege | kein Überlauf, nichts abgeschnitten, jeder Punkt durch Scrollen erreichbar, Knopf unten sichtbar | ✅ 2026-12-03: rot, kein Rundgang bzw. „Rundgang ansehen“ fehlt |
| T69.12 | dito | messen | Knöpfe mindestens 48 dp, „Weiter“ 56 dp, Abstand mindestens 8 dp | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.13 | Vorlesen an | blättern | nur die sichtbare Seite; „Seite 2 von 6“ angesagt; Titel ist Überschrift; jeder Punkt ein Element; Schmuck-Icons stumm | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.14 | Texte in `app_de.arb` | vergleichen | jeder Knopfname in ‚…‘ ist der Text eines echten Knopfes | ✅ 2026-12-03: rot, keine Texte des Rundgangs |
| T69.15 | „Bewegung reduzieren“ | „Weiter“ | die nächste Seite steht sofort da | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.16 | Rundgang nach „Los geht’s“ | FIT-Datei wird geteilt | FIT-Vorschau; danach kein Rundgang mehr | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.17 | Seite 3 ganz nach unten gescrollt | „Weiter“ | Seite 4 beginnt oben | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.18 | Rundgang | zweimal schnell „Los geht’s“, „Weiter“, „Fertig“ | ein Taucher, ein Rundgang, kein Fehler | ✅ 2026-12-03: rot, Logbuch statt Rundgang (aus den Einstellungen: „Rundgang ansehen“ fehlt) |
| T69.19 | Speichern bei „Los geht’s“ scheitert | Dialog schließen | „Willkommen“, kein Rundgang; der nächste Versuch führt in den Rundgang | ✅ 2026-12-03: rot, Logbuch statt Rundgang |
| T69.21 | Datenbank antwortet langsam | „Los geht’s“ | Rundgang folgt trotzdem | aus der Gegenprobe, 2026-12-03; Gegenprobe schlägt an |
| T69.20 | hell und dunkel | Farben prüfen | Text mindestens 4,5 : 1, Icons mindestens 3 : 1 | ✅ 2026-12-03: rot, Logbuch statt Rundgang |

**Geplant:**
- Neu: `lib/features/onboarding/tour_screen.dart` (Seite), Texte in `lib/l10n/app_de.arb`. Geändert: `lib/app/router.dart` (Route `/tour`; „Willkommen“ führt in den Rundgang, sobald der Taucher da ist), `welcome_screen.dart`, `settings_screen.dart`. Nichts an der Datenbank, keine neuen Pakete.
- Tests: `test/features/onboarding/tour_test.dart` (neu), `test/features/save_failure_test.dart` (T69.19).
- Ein bestehender Test muss sich ändern: T15.21 erwartet nach „Los geht’s“ das Logbuch und erwartet künftig den Rundgang. Alle anderen Tests und die App-Store-Screenshots legen den Taucher direkt an und sehen den Rundgang nicht.
- Rot gesehen (2026-12-03): `flutter test` 885 grün, 38 rot (zuerst falsch als 879 gemeldet). Alle 38 gehören zu T69, darunter die geänderten T15.21 und T46.13/T69.19; die übrigen Tests sind grün. Gründe: 31 × Logbuch statt `/tour`, 6 × „Rundgang ansehen“ fehlt, 1 × keine Texte. Die meisten Tests scheitern schon am ersten Schritt; ihre übrigen Prüfungen werden nach der Umsetzung mit einer Gegenprobe geprüft (Code absichtlich falsch machen, Test muss anschlagen).
- Nachweis: `flutter test test/features/onboarding test/features/save_failure_test.dart`, danach alle Tests, `flutter analyze`, `dart format`.
- Danach: Review durch einen frischen Agenten. Am Handy prüfen: S25 mit TalkBack und 200 % Schrift, ein iPhone mit VoiceOver.

**Umgesetzt (2026-12-03), T69.1–T69.21:**
- [x] `lib/features/onboarding/tour_screen.dart`, Texte, Route `/tour`, „Rundgang ansehen“ unter HILFE → T69.1–T69.21 grün. Text für Apples Prüfer in `app-store-eintrag.md` §5 geändert.
- An den abgenommenen Tests geändert: Der Ort der Seite wird anders gelesen (bei „Rundgang ansehen“ bleibt die Adresse die der Einstellungen), „Fertig“ zweimal wird direkt ausgelöst, T69.21 ist neu. T23.12: Testseite 1700 statt 1600 px hoch, weil die Einstellungen eine Zeile länger sind.
- Gegenprobe: 23 Änderungen am Code, jede von einem Test gefunden (drei erst nach dem Nachschärfen von T69.18, T69.21 und einer genaueren Änderung für T69.17).
- Review 2026-12-03 (`review.md`): nichts Kritisches, zwei wichtige Befunde → T70. Offen: am Handy prüfen (S25 mit TalkBack und 200 % Schrift, iPhone mit VoiceOver).

**Text für Apples Prüfer** (`docs/entwickler/app-store-eintrag.md` §5, wird mit der Umsetzung geändert). Neu: „How to test without a dive computer: on first start enter any name and tap "Los geht’s". A short tour of six pages follows; tap "Überspringen" (skip) at the top right. In the logbook tap the button "Manuell eintragen" (manual entry) to log a dive (the app is in German only).“ Der Rest bleibt. Auch die Zeile „Vor dem Einreichen die Wege … prüfen“ nennt dann „Überspringen“.

## T70: Befunde aus dem Review T69 (`review.md`, 2026-12-03)

Status: Tests und Korrektur abgenommen am 2026-12-03. `flutter test`: 931 grün, 14 rot (nur T70.1 und T70.2).

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T70.1 | Rundgang Seite 1 bzw. 5, auch mit „Bewegung reduzieren“ | „Weiter“ zweimal im Abstand von 120, 200, 300 ms | genau eine Seite weiter, Seite 6 bleibt stehen; ein späterer Tipp zählt wieder | ✅ 2026-12-03: rot, von Seite 5 im Logbuch, von Seite 1 auf Seite 3 |
| T70.2 | Seite 2, auch aus den Einstellungen | Zurück-Taste zweimal im Abstand von 120, 200 (Einstellungen: 250) ms | Seite 1 | ✅ 2026-12-03: rot, im Logbuch |
| T70.3 | aus den Einstellungen, Seite 3 | Zurück-Taste | Seite 2 | Absicherung, grün |
| T70.4 | dito, iPhone | Wischen vom Rand auf Seite 2, dann auf Seite 1 | Seite 1, dann Einstellungen | Absicherung, grün |
| T70.5 | dito, Seiten 2 bis 5 | „Schließen“ | Einstellungen | Absicherung, grün |
| T70.6 | 1200 × 800 dp, Notch | messen | Text höchstens 560 dp breit, Knöpfe frei | Absicherung, grün |

Geplant: Während eine Seite wechselt (400 ms statt 250), werden „Weiter“, „Fertig“, „Zurück“ und die Zurück-Taste nicht angenommen; mit „Bewegung reduzieren“ ebenso 400 ms lang. Wischen, „Überspringen“ und „Schließen“ gehen immer.

Nicht in T70: N2 bis N6.

**Umgesetzt (2026-12-03), T70.1–T70.6:**
- [x] Sperre von 400 ms beim Blättern (`tour_screen.dart`) → T70.1, T70.2 grün. T70.2 aus den Einstellungen kam bei der Umsetzung dazu (vorher rot: Einstellungen statt Seite 1).
- Gegenprobe: acht Änderungen am Code, jede von einem Test gefunden. `flutter test` 946/946, `flutter analyze` ohne Befund, Format sauber. Offen: am Handy prüfen (wie T69).
- 2026-12-03, Handytest S25 mit 1.1.0 (Build 244, `abfaa69`, als Update): Tauchgänge erhalten, Rundgang „funktioniert richtig“ (laut Nutzer, ohne Einzelangaben). TalkBack und 200 % Schrift am Handy nicht geprüft: TalkBack hält der Nutzer für unnötig, bei 200 % geht er von richtiger Anzeige aus (Entscheidung 2026-12-03). VoiceOver am iPhone nicht geprüft.

## T71: „Über DiveDown“ kleiner (ui-spec §5.11, Wunsch 2026-12-03)

Status: Entwurf und Tests abgenommen am 2026-12-03. Rot gesehen: 946 grün, 2 rot (nur T71).

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T71.1 | Einstellungen | Über DiveDown | „Version 1.0.0“ ohne Build (in T23.12) | ✅ 2026-12-03: rot, mit Build |
| T71.2 | dito | messen | Schrift 14 statt 16; Angaben höchstens 40 dp, antippbare Zeilen 48 dp hoch; Überschrift und andere Bereiche wie bisher | ✅ 2026-12-03: rot, Schrift 16 |
| T71.3 | 320 dp, 200 % | ansehen | nichts abgeschnitten | Absicherung, grün |

Die Build-Nummer bleibt im Diagnose-Protokoll und in den Feedback-Mails (bestehende Tests).

**Umgesetzt (2026-12-03), T71.1–T71.3:**
- [x] `_AboutRow` in `settings_screen.dart`, Text „Version {version}“ → T71.1, T71.2 grün, T71.3 weiter grün. T71.2 und T71.3 laden seit der Umsetzung die echte Schrift; mit der viel breiteren Testschrift brach „Lizenz: …“ um.
- Gegenprobe: vier Änderungen am Code, jede gefunden. Review 2026-12-03 (`review.md`): nichts Wichtiges. `flutter test` 948/948. Am Handy nicht geprüft.

## T72: Tauchgänge automatisch nummerieren (ui-spec §5.2, Wunsch 2026-12-03)

Status: **Entwurf, Testfälle und rote Tests abgenommen am 2026-12-03.** Für Version 1.1.0.

Entscheidungen des Nutzers (2026-12-03): nach Datum · Startnummer bleibt einstellbar, Standard 1 · Nummer nicht mehr von Hand änderbar · nach dem Update sofort neu nummerieren, ohne Rückfrage (selbst gewählte Nummern gehen dabei verloren, das ist bekannt).

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T72.1 | 3 Tauchgänge | den mittleren löschen | #1, #2; keine Lücke | Lücke: #1, #3 |
| T72.2 | dito | „Rückgängig“ | wieder #1, #2, #3 in alter Reihenfolge | von Anfang an grün (Schutz) |
| T72.3 | 2 Tauchgänge | älteren, mittleren, neuesten eintragen | Nummern nach Datum | neue Nummer statt Einsortieren |
| T72.4 | 3 Tauchgänge | Datum eines Tauchgangs ändern | Nummern nach Datum | Nummer bleibt |
| T72.5 | gleiche Startzeit | neu zählen, mehrmals | immer dieselbe Reihenfolge, der neue zuletzt | alter Tauchgang bekommt #5 |
| T72.6 | Startnummer 101, 3 Tauchgänge | löschen; Startnummer auf 1 ändern | #101, #102; dann #1, #2 | Lücke: #101, #103 |
| T72.7 | Logbuch von 1.0 mit Lücken, doppelten und eigenen Nummern | App starten | nach Datum, ohne Lücke; alles andere unverändert | alte Nummern bleiben |
| T72.8 | Sicherung mit solchen Nummern | wiederherstellen | wie T72.7 | alte Nummern bleiben |
| T72.9 | Zählen scheitert beim Start | App starten | Logbuch öffnet mit alten Nummern | beim zweiten Start nicht nachgeholt |
| T72.10 | Zählen scheitert beim Speichern bzw. Löschen | speichern, löschen | nichts geändert, bekannte Fehlermeldung | kein Fehler, weil nicht gezählt wird |
| T72.11 | zwei Taucher in der Datenbank | löschen | nur die Nummern des einen ändern sich | Lücke bleibt |
| T72.12 | gelöschte Tauchgänge | neu zählen | zählen nicht mit | neuer bekommt #4 |
| T72.13 | Import alter und neuer Tauchgänge | Vorschau, an- und abwählen, importieren | gezeigte Nummern = Nummern danach | Vorschau zählt nur hinten weiter |
| T72.14 | Duplikat „Ersetzen“ im Import | importieren | richtige Nummern, kein Tauchgang doppelt | Vorschau zeigt neue statt echter Nummer |
| T72.15 | Formular neu und bearbeiten | ansehen | kein Feld „Nr.“, kein Hinweis auf doppelte Nummer | Feld vorhanden |
| T72.16 | Einstellungen | ansehen | „Nummern nach Datum neu vergeben“ fehlt, Startnummer bleibt | Zeile vorhanden |
| T72.17 | Logbuch, Detail und Statistik offen | Tauchgang löschen | überall die neuen Nummern | alte Nummern |
| T72.18 | 2000 Tauchgänge | ältesten löschen | Nummern richtig, in einer einzigen Änderung an der Datenbank | Nummern bleiben |

**Geplant:** Neu zählen in `lib/data/local/drift_dive_repository.dart`, in derselben Transaktion wie Speichern, Löschen und Wiederherstellen; beim Start in `startup.dart`. Keine Änderung am Datenbank-Schema, keine neuen Pakete. `DiveWarning.duplicateNumber`, `renumberByDate` und `numbersFollowDates` entfallen. Alte Tests zu Nummern (T23.x, Formular, Import-Vorschau) ändern sich; welche, zeige ich bei den roten Tests. ADR 0004 bekommt einen Nachtrag.

**Rote Tests (2026-12-03):** `test/data/local/auto_numbering_test.dart`, `test/features/auto_numbering_test.dart`; `flutter test`: 937 grün, 27 rot (nur T72). Neue Fehlermeldung beim Löschen (T72.10): „Löschen fehlgeschlagen. Der Tauchgang ist noch da. Versuch es erneut.“ Bisher gab es dort keine Meldung, und der Text vom Speichern („Deine Eingaben sind noch da“) passt nicht.

Entfallene Tests: T8.6 (Warnung bei doppelter Nummer), T15.17, T15.23, T23.2, T23.3, T23.9, T48.3 (ersetzt durch T72). Angepasst: T15.11, T15.15 (ohne „Nr.“), T23.8, `plurals_test.dart`; Startnummer 42 statt Nummer 42 in T8.1, T43.11 und weiteren Anzeige-Tests.

**Umgesetzt (2026-12-03), T72.1–T72.18:**
- [x] `renumberDives` in `drift_dive_repository.dart`, beim Start in `startup.dart`; `nextNumber`, `DiveNumbering`, `DiveWarning` entfallen. Formular, Einstellungen, Import-Vorschau, Löschen angepasst. `flutter test`: 963 grün. T72.13 wartet jetzt, bis die Vorschau das Logbuch gelesen hat. Dazu entfällt in `manual_dive_draft_test.dart` der Test zum Feld „Nr.“. Auch die Meldung „Dann bekäme Tauchgang #5 die Nummer …“ entfällt, weil die Nummern nicht mehr unter 1 fallen können.
- [x] Gegenprobe: 23 eingebaute Fehler. 21 gleich gefunden; einer (zweiter Taucher) war zuerst ungültig eingebaut, richtig eingebaut findet ihn T72.11. Einer wurde nicht gefunden (mitgegebene Nummer bei gleicher Startzeit); dafür ein zweiter Test zu T72.3.

## T73: Fehlermeldungen und ähnliche Tauchgänge im selben Import (Review T72, W1 und W2)

Status: **Entwurf und Testfälle abgenommen am 2026-12-03, rote Tests ebenso.** Für Version 1.1.0.

**W1 (ui-spec §4, §5.3, §5.11):** Scheitert „Rückgängig“, erscheint unten: „Der Tauchgang ist noch gelöscht. Versuch es erneut.“ mit „Rückgängig“ zum Wiederholen, 10 Sekunden lang. Scheitert das Ändern der Startnummer oder des Namens: Dialog „Änderung nicht gespeichert. Versuch es erneut.“ Voller Speicher: wie bisher der Hinweis „Nicht genug Speicherplatz. …“, beim Rückgängig ebenfalls unten mit „Rückgängig“.

**W2 (ui-spec §5.9):** Ähnelt ein neuer Tauchgang einem früheren in derselben Liste (Start höchstens 2 min, Tiefe höchstens 0,5 m Unterschied), zeigt die Vorschau „Ähnlicher Tauchgang in dieser Liste“ mit Warnzeichen, nicht ausgewählt, ohne „Vergleichen“. Was ausgewählt ist, wird gespeichert. Ähnelt er auch einem im Logbuch, gilt die bisherige Anzeige.

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T73.1 | Tauchgang gelöscht, Schreiben scheitert | „Rückgängig“ | Meldung, Tauchgang noch gelöscht | Fehler unbehandelt |
| T73.2 | wie T73.1, danach geht es wieder | „Rückgängig“ in der Meldung | Tauchgang da, alte Nummern | Fehler unbehandelt |
| T73.3 | Schreiben scheitert | Startnummer ändern | Dialog, Nummern unverändert | Fehler unbehandelt |
| T73.4 | Schreiben scheitert | Namen ändern | Dialog, Name unverändert | Fehler unbehandelt |
| T73.5 | Speicher voll | T73.1, T73.3, T73.4 | Hinweis auf vollen Speicher | Fehler unbehandelt |
| T73.6 | zwei ähnliche neue Tauchgänge | Vorschau | zweiter mit Hinweis, nicht ausgewählt, kein „Vergleichen“ | beide ausgewählt |
| T73.7 | dito | beide auswählen, importieren | beide gespeichert, Nummern wie gezeigt | nur einer gespeichert |
| T73.8 | dito | nur den zweiten auswählen | nur dieser gespeichert, Nummer wie gezeigt | beide ausgewählt, Nummer falsch |
| T73.9 | gleiche Startzeit, deutlich andere Tiefe | Vorschau | beide ausgewählt, kein Hinweis | von Anfang an grün (Schutz) |
| T73.10 | drei ähnliche, einer davon auch im Logbuch ähnlich | Vorschau | bisherige Anzeige geht vor | Hinweis fehlt (gleiche Kennung doppelt: grün, Schutz) |
| T73.11 | 320 dp, Schrift 200 % | Meldungen und Hinweis ansehen | nichts abgeschnitten | Meldung und Hinweis fehlen |

Keine neuen Pakete, keine Änderung am Datenbank-Schema.

**Rote Tests (2026-12-03):** `test/features/change_failure_test.dart`, `test/features/import/similar_in_list_test.dart`; `flutter test`: 967 grün, 18 rot (nur T73).

**Umgesetzt (2026-12-03), T73.1–T73.11:**
- [x] „Rückgängig“ in `dive_detail_screen.dart`, Startnummer und Name in `settings_screen.dart`, ähnliche Tauchgänge im selben Import in `import_service.dart` (`ConfirmReason.similarInList`). `flutter test`: 985 grün.
- [x] Gegenprobe: 16 eingebaute Fehler, 14 gleich gefunden. Die 10 Sekunden prüft T73.1 jetzt genauer. Eine Bedingung war überflüssig und ist entfernt.
- [x] Nach dem Review: alles Ausgewählte wird auch in umgekehrter Reihenfolge gespeichert (K1). Vier weitere Tests; `flutter test`: 989 grün.

## T74: Englisch und Spanisch (ADR 0009, ui-spec §3, §5.11, §9, Wunsch 2026-12-04)

Status: **Plan, Testfälle und rote Tests abgenommen am 2026-12-04.** Für Version 1.1.0.

Entscheidungen des Nutzers (2026-12-04): Sprache nach Gerät, sonst Englisch · Zeile „Sprache“ in den Einstellungen (wie Gerät, Deutsch, English, Español) · Deutsch bleibt Vorlage · App-Store-Eintrag und Screenshots getrennt (T75).

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T74.1 | `app_de.arb` | mit `app_en.arb` und `app_es.arb` vergleichen | gleiche Schlüssel, gleiche Platzhalter, kein Text leer, keiner bloß von Deutsch kopiert (bis auf Namen und Einheiten) | `app_en.arb`, `app_es.arb` fehlen |
| T74.2 | Gerätesprachen es-MX · en-GB · de-AT · fr-FR · [fr, es] · keine | Sprache bestimmen, Einstellung „wie Gerät“ | es · en · de · en · es · en | Funktion fehlt (`UnimplementedError`) |
| T74.3 | Gerät auf Deutsch | „Sprache“ → „English“; App neu starten | sofort Englisch; nach Neustart weiter Englisch; „Wie Gerät“ → wieder Deutsch | Zeile „Sprache“ fehlt |
| T74.4 | Gerät auf Englisch bzw. Spanisch bzw. Französisch | App starten | Navigation „Logbook“ · „Bitácora“ · „Logbook“; Rundgang in der Sprache | App bleibt Deutsch (fr, en, es); de grün (Schutz) |
| T74.5 | Tauchgang 18,4 m, 14.11.2026 | Logbuch und Detail auf EN, ES, DE | „18.4 m“ / „14 Nov 2026“ · „18,4 m“ / „14/11/2026“ · wie bisher | „14.11.2026“, „18,4 m“ auf EN; ES/DE-Komma grün (Schutz) |
| T74.6 | EAN32, Luft, Tx 21/35 | Gas anzeigen auf EN, ES | „EAN32“, „Air“, „Tx 21/35“ · „Aire“ | „Luft“ auf EN und ES |
| T74.7 | Katalog-Platz in EG, Region „South Sinai“ | Vorschlag auf EN, ES | „South Sinai, Egypt“ · „South Sinai, Egipto“; jede Landeskennung der deutschen Liste auch auf EN und ES | „Ägypten“; Listen EN/ES leer |
| T74.8 | Feedback | Mail vorbereiten auf EN, ES | Betreff „DiveDown: Bug report“ / „DiveDown: Suggestion“ · „DiveDown: Error“ / „DiveDown: Sugerencia“; technischer Teil unverändert | kein Englisch und Spanisch |
| T74.9 | Tauchgang #42 | Teilen-Bild auf EN, ES | Datum „14 Nov 2026“ · „14/11/2026“, Tiefe „18.4 m“ · „18,4 m“ | „14.11.2026“, „18,4 m“ |
| T74.10 | Sichern, Diagnose teilen | auf EN, ES | `DiveDown-Backup-…`, `DiveDown-Diagnostics-…` · `DiveDown-Copia-…`, `DiveDown-Diagnostico-…` | kein Englisch und Spanisch |
| T74.11 | iOS-Projekt | Dateien prüfen | `de/en/es.lproj/InfoPlist.strings` mit Bluetooth- und Health-Text, `CFBundleLocalizations` = de, en, es, Sprachen und Dateien im Xcode-Projekt | Dateien und `CFBundleLocalizations` fehlen |
| T74.12 | 320 dp, Schrift 200 % | Logbuch, Detail, Formular, Einstellungen, Import, Rundgang auf EN und ES | nichts abgeschnitten, kein Überlauf | App bleibt Deutsch |
| T74.13 | Gerät auf Spanisch, Datenbank öffnet nicht | App starten | Fehlerbildschirm auf Spanisch | kein Spanisch |
| T74.14 | Formular auf EN | Tiefe „18.4“ eingeben, speichern, wieder öffnen | 18,4 m gespeichert, Feld zeigt „18.4“ | kein Englisch |

Bestehende Tests laufen weiter auf Deutsch (`test/flutter_test_config.dart`). Der Test „runs in German only“ (T0) wird zu T74.4.

**Geplant:** `lib/app/app_locale.dart` (Sprache bestimmen), Einstellung `app_language` in `drift_app_settings.dart`, Zeile in `settings_screen.dart`; `app_en.arb`, `app_es.arb` mit Datumsmuster, Dezimaltrennzeichen, Gasname, Betreffzeilen und Dateinamen; `UnitFormatter` und `shareCardContent` bekommen Trennzeichen, Gasname und Datumsmuster; `country_names_en.dart`, `country_names_es.dart`; iOS `*.lproj/InfoPlist.strings`. Keine neuen Pakete, kein neues Schema.

**Rote Tests (2026-12-04):** `test/l10n/arb_test.dart`, `test/app/app_locale_test.dart`, `test/domain/units/unit_formatter_language_test.dart`, `test/domain/sites/country_names_test.dart`, `test/domain/share/share_card_language_test.dart`, `test/ios/ios_localization_test.dart`, `test/features/language_test.dart`, `test/features/language_layout_test.dart`; dazu `test/flutter_test_config.dart` (alle anderen Tests auf deutschem Gerät). Für die Tests nötige leere Gerüste: `AppLanguage`, `resolveAppLocale`, Parameter an `UnitFormatter`, `shareCardContent`, `BackupActions.create`, leere Ländertabellen. `flutter test`: 991 grün, 49 rot (nur T74).

**Umgesetzt (2026-12-04), T74.1–T74.14:**
- [x] `app_en.arb`, `app_es.arb` (alle Texte, dazu neu in allen drei: `settingsLanguage`, `settingsLanguageSystem`, Datumsmuster `formatDate`/`formatShortDate`/`formatSpokenDate`, `decimalSeparator`, `gasAir`, Mail-Betreffe, Dateinamen). Formate über `features/common/app_formats.dart` (`l10n.units`, `l10n.dateFormat` …) statt fester `'de'`-Formate; `dive_texts.dart` hat keine Datumsformate mehr.
- [x] `resolveAppLocale` in `app/app_locale.dart`, Einstellung `app_language` (`DriftAppSettings`, `appLanguageProvider`), Zeile „Sprache“ mit Dialog in `settings_screen.dart`; Startfehler folgt der Gerätesprache.
- [x] Formular: Zahlen mit Trennzeichen der Sprache; unveränderte Felder behalten den genauen Wert, egal ob Komma oder Punkt (`ManualDiveDraft.toDive`).
- [x] `country_names_en.dart`, `country_names_es.dart` (170 Länder); Vorschläge zeigen `placeIn(Sprache)`.
- [x] iOS: `de/en/es.lproj/InfoPlist.strings`, `CFBundleLocalizations`, Variant-Gruppe im Xcode-Projekt (von Hand, ohne Mac; zeigt sich erst im CI-Build).
- Tests: `test/flutter_test_config.dart` lädt die Datumsnamen aller Sprachen (wie die App über die Localization-Delegates).
- [x] Nach dem Review (`review.md`, W1): App wartet beim Start auf die gemerkte Sprache; zwei Tests dazu. `flutter test`: 1048 grün, `flutter analyze` ohne Befund, Debug-APK gebaut. Am Handy nicht geprüft.

## T75: App-Store-Eintrag und Screenshots auf Englisch und Spanisch (ADR 0009, Wunsch 2026-12-04)

Der App-Store-Eintrag bekommt Texte auf Englisch und Spanisch (`docs/entwickler/app-store-eintrag.md`, Abschnitt Version 1.1). Der Screenshot-Lauf macht die fünf Bilder in allen drei Sprachen, in einem Build. Google Play bleibt außen vor: Es gibt nur den internen Test, keinen öffentlichen Eintrag (entschieden 2026-12-04).

| Test | Gegeben | Wenn | Dann | Rot, weil |
|---|---|---|---|---|
| T75.1 | leere Datenbank | Demo-Logbuch für de, en, es anlegen | Einstellung „Sprache“ steht auf der Sprache; Ausrüstung heißt „Halbtrocken 7 mm“ · „Semidry 7 mm“ · „Semiseco 7 mm“, keine Namen der anderen Sprachen | `seedDemoLogbook` kennt keine Sprache |
| T75.2 | `app_store.dart` | lesen | Durchlauf für `AppLanguage.de`, `.en`, `.es`, je eine eigene Datenbank, Bilder als `<sprache>/<name>` | nur Deutsch |
| T75.3 | `screenshots.yml` | lesen | `check_screenshots.sh` für `build/screenshots/de`, `en`, `es` (je 5 Bilder, 1320 × 2868) | prüft nur einen Ordner |

**Geplant:** `seedDemoLogbook(db, language:)` mit Ausrüstungsnamen je Sprache und gemerkter Sprache; `app_store.dart` pumpt pro Sprache eine neue App mit neuer Datenbank; der Treiber schreibt Unterordner; Workflow prüft drei Ordner. Store-Texte: Untertitel, Werbetext, Beschreibung, Stichwörter, Neuerungen in DE, EN, ES; Längen per Skript geprüft. Keine neuen Pakete.

**Rote Tests (2026-12-04):** T75.1–T75.3 in `test/tool/screenshots_test.dart` (Laden schlug fehl: `seedDemoLogbook` ohne Parameter `language`).

**Umgesetzt (2026-12-04), T75.1–T75.3:**
- [x] `seedDemoLogbook(db, language:)`: Ausrüstung je Sprache, Einstellung „Sprache“ gemerkt; `app_store.dart` pumpt je Sprache eine neue App mit eigener Datenbank, Bilder als `de/…`, `en/…`, `es/…`; Treiber schreibt Unterordner; `screenshots.yml` prüft drei Ordner. Nachweis: `flutter test test/tool/screenshots_test.dart`. Auf dem Simulator nicht gelaufen (nur im CI möglich).
- [x] `docs/entwickler/app-store-eintrag.md`, Abschnitt 8: Anleitung mit englischen Beschriftungen, Neuerungen DE, Eintrag EN (U.S./U.K./Australia/Canada) und ES (Spanien/Mexiko), Notizen für Apples Prüfung ab 1.1. Längen per Skript: Untertitel 29/30, Werbetext 143/160, Beschreibung 1633/1764, Stichwörter 99/97 Bytes. Spanisch nicht von einer Muttersprachlerin gegengelesen.

## T76: Imperiale Einheiten (ui-spec §3, §5.1, §5.4, §5.11, §6, Wunsch 2026-12-17)

Status: **umgesetzt am 2026-12-17**, Review erledigt (`review.md`), Handytest offen. Plan, Testfälle und rote Tests abgenommen am 2026-12-17. Für Version 1.2.

**Ziel:** Wer in Fuß und psi taucht, liest und trägt alles in seinen Einheiten ein. Gespeichert wird weiter in SI (ADR 0004), das Umschalten ändert keinen einzigen gespeicherten Wert.

### Entscheidungen des Nutzers (2026-12-17, ADR 0010)
- **E1 Ein Schalter:** „Metrisch“ oder „Imperial“. Das einzelne Umstellen aus ui-spec §3 (z. B. ft und psi, aber °C wie in Kanada) entfällt vorerst.
- **E2 Vorgabe:** Beim ersten Start steht unter dem Namen die Auswahl „Einheiten“ (so schon in ui-spec §5.1 vorgesehen). Vorausgewählt nach Region des Geräts: US, LR, MM → Imperial, sonst Metrisch. Die App schreibt die Wahl erst mit „Los geht’s“. **Wer schon ein Logbuch hat, bleibt metrisch**, bis er selbst umstellt. Grund: Ein Schweizer Handy auf „English (United States)“ meldet sich auch als US; die Vorauswahl ist deshalb nur ein Vorschlag, den man sieht.
- **E3 Flaschengröße bleibt in T76 in Litern**, auch bei Imperial. In cu ft ist sie ohne Arbeitsdruck nicht umrechenbar, siehe T77.
- **E4 Umgebungsdruck** heißt bei Imperial „ata“ (1 ata = 1,01325 bar), wie in US-Kursen üblich.

### Darstellung
| Wert | Metrisch (wie bisher) | Imperial | Gespeichert |
|---|---|---|---|
| Tiefe | 18,4 m | 60 ft (ganze Zahl) | m |
| Wassertemperatur | 21 °C | 70 °F | °C |
| Flaschendruck | 200 → 60 bar | 2901 → 870 psi | bar |
| Luftverbrauch | 17,6 l/min | 0.62 cuft/min (2 Stellen) | berechnet |
| Bisher verbraucht | 696 l | 24.6 cuft | berechnet |
| Umgebungsdruck | 2,8 bar | 2.8 ata | berechnet |
| Blei | 6 kg | 13.2 lb | kg |
| Sichtweite (Stufen unverändert) | < 5 · 5–10 · 10–20 · > 20 m | < 15 · 15–30 · 30–65 · > 65 ft | Stufe |

Dauer, Puls und Gas ändern sich nicht. Das Dezimaltrennzeichen folgt weiter der Sprache. Im Formular stehen Tiefen mit höchstens einer Nachkommastelle.

Tiefenachse (Diagramm und Teilen-Bild): Gitter alle 10 ft bis 50 ft Maximaltiefe, alle 20 ft bis 160 ft, darüber alle 50 ft; mindestens 20 ft hoch. Die Linien liegen auf runden Fuß-Werten, nicht auf umgerechneten Metern.

### Testfälle
| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T76.1 | Werte der Tabelle oben | imperial formatieren, Trennzeichen „.“ und „,“ | Texte wie in der Tabelle; metrisch Zeichen für Zeichen wie bisher | metrische Texte („18.4 m“ statt „60 ft“), neue Funktionen fehlen (`UnimplementedError`); bisherige metrische Texte und Liter grün (Schutz) |
| T76.2 | keine Einstellung gespeichert, Logbuch vorhanden, Gerät en-US | App starten | metrisch | Einstellung fehlt (`UnimplementedError`); Anzeige metrisch grün (Schutz) |
| T76.3 | erster Start, Gerät en-US · en-GB · de-CH · ohne Region | Willkommen öffnen | Imperial · Metrisch · Metrisch · Metrisch vorausgewählt; andere Wahl möglich; gespeichert erst mit „Los geht’s“ | Auswahl „Einheiten“ und Vorschlag nach Region fehlen |
| T76.4 | Einstellungen, metrisch | „Einheiten“ → „Imperial“; App neu starten | Logbuch, Detail, Statistik sofort in ft; nach dem Neustart auch, ohne kurz Meter zu zeigen | Zeile „Einheiten“ fehlt; nach dem Neustart stehen Meter da |
| T76.5 | Tauchgang 18,4 m, 21 °C, 200 → 60 bar, 12 l, 6 kg | auf Imperial und zurück | alle Werte in der Datenbank bitgleich | Zeile „Einheiten“ fehlt |
| T76.6 | dieser Tauchgang, Imperial | im Formular nur die Notiz ändern, speichern | 18,4 m, 200 bar, 6 kg bleiben exakt, kein Rundungsfehler | Formular zeigt „18.4“ und „201“ statt „60.5“ und „2920“ |
| T76.7 | neuer Tauchgang, Imperial | 60 ft, 75 °F, 3000 psi, 500 psi, 13 lb speichern, wieder öffnen | gespeichert 18,288 m · 23,89 °C · 206,84 bar · 34,47 bar · 5,90 kg; Felder zeigen 60 · 75 · 3000 · 500 · 13 | 60 wird als 60 m gespeichert |
| T76.8 | Formular, Imperial | 1149 ft · 5802 psi · 114 °F · 89 lb | Fehler mit Grenzen 0–1148 ft · 0–5801 psi · 23–113 °F · 0–88 lb; je ein Wert an der Grenze geht | 1148 ft und 22 °F falsch beurteilt, Beschriftungen metrisch; 1149 ft, 5802 psi, 114 °F, 89 lb grün (Schutz, auch metrisch zu groß) |
| T76.9 | **Formular offen mit „18,4“ (m)** | zum Tab Einstellungen, auf Imperial stellen, zurück, speichern | 18,4 m gespeichert, **nicht 18,4 ft**: Beschriftung und Einheit des offenen Formulars bleiben, bis es geschlossen wird | Zeile „Einheiten“ fehlt |
| T76.10 | „Zuletzt bei …“ mit 6 kg, Imperial | „Übernehmen“ | Hinweis „13.2 lb“, Feld „13.2“, danach verschwindet der Hinweis | Hinweis in kg |
| T76.11 | Profil 12 m · 18,4 m · 40 m · 60 m, Imperial | Diagramm | Gitter 0–40 alle 10 ft · 0–80 alle 20 ft · 0–140 alle 20 ft · 0–200 alle 50 ft; Kurve an derselben Stelle wie der Wert im Werte-Feld | `depthAxis` fehlt (`UnimplementedError`) |
| T76.12 | Diagramm sichtbar | Einheit wechseln | Diagramm wird neu gezeichnet | Zeile „Einheiten“ fehlt |
| T76.13 | Temperatur, Druck, Luftverbrauch an, Imperial, 320 dp | Diagramm | rechte Achse „2901 psi“, „0.86 cuft/min“, linke „200 ft“ passen neben das Diagramm, keine Überlappung | Achse „30°“ statt „86°“; kein „psi“. Messung geprüft: metrisch passt alles (rechter Rand 294 von 304 dp) |
| T76.14 | Imperial | Teilen-Bild | „60 ft“, „70 °F“, Achse in ft; sonst dieselben Felder (security.md G7) | „18,4 m“ statt „60 ft“ |
| T76.15 | Imperial | Import-Vorschau, ähnlicher Tauchgang, Vergleich, Minutentabelle | überall ft, °F, psi | kein „61 ft“, kein „0 ft“ in der Tabelle |
| T76.16 | Imperial, Vorlesen auf DE, EN, ES | Logbuch-Zeile | „60 Fuß“ · „60 feet“ · „60 pies“ | liest Meter vor |
| T76.17 | Imperial | Sicherung erstellen, wiederherstellen; alte Sicherung ohne Einstellung | Einheit bleibt erhalten · metrisch | Einstellung fehlt (`UnimplementedError`) |
| T76.18 | Imperial, 320 dp, Schrift 200 %, DE/EN/ES | Logbuch, Detail, Formular, Einstellungen, Willkommen | nichts abgeschnitten | alle 15 Fälle metrisch |
| T76.19 | Imperial | Diagnose-Protokoll, Mail-Geräteteil | unverändert | kein eigener Test: Protokoll und Geräteteil enthalten keine Tauchwerte; T10, T35.3 und T74.8 prüfen die Texte |

**Rote Tests (abgenommen 2026-12-17):** `test/domain/units/imperial_units_test.dart` (T76.1, T76.3), `test/domain/units/depth_axis_test.dart` (T76.11), `test/domain/dive/imperial_draft_test.dart` (T76.6–T76.8), `test/domain/share/share_card_imperial_test.dart` (T76.14), `test/data/local/unit_setting_test.dart` (T76.2, T76.4, T76.17), `test/features/units_test.dart` (T76.2–T76.5, T76.8–T76.10, T76.12, T76.13, T76.15, T76.16), `test/features/units_layout_test.dart` (T76.18). Für die Tests nötige leere Gerüste: `UnitSystem`, `UnitFormatter.imperial` und neue Funktionen daran, `unitSystemForRegion`, `depthAxis`, `AppSettings.unitSystem`, `ManualDiveDraft.units`; die App benutzt sie noch nicht. `flutter test`: 1060 grün, 73 rot (nur T76).

### Umsetzung in Schritten
1. `UnitSystem` (metric, imperial) und `UnitFormatter.imperial` mit Umrechnung in beide Richtungen; dazu Zahl und Einheit getrennt, weil `logbook_screen.dart` heute „ m“ aus dem Text herausschneidet (T76.1).
2. Einstellung `unit_system` in `app_meta` (kein neues Schema), Provider wie bei der Sprache; `DiveDownApp` wartet beim Start darauf (T76.2, T76.4, T76.17).
3. `l10n.units` durch `context.units` ersetzen (Einstellung und Sprache zusammen). Die alte Stelle entfällt ganz, dann meldet der Compiler jede vergessene.
4. Fest eingebaute Einheiten ersetzen: `profile_chart.dart` (Achse „m“, „°C“, „bar“, „l“), `profile_axes.dart` („°“, „0 l/min“), `share_card.dart` (Achse), `equipment_texts.dart` (`formatKg`), `dive_detail_screen.dart` und `profile_chart.dart` („200 → 60 bar“ von Hand gebaut). `shouldRepaint` vergleicht bisher nur das Trennzeichen (T76.11–T76.15).
5. `ManualDiveDraft` trägt sein Einheitensystem selbst; Grenzen werden nach dem Umrechnen in SI geprüft (T76.6–T76.10).
6. Texte mit Einheit in allen drei ARB-Dateien: Feldnamen, Fehlertexte, Sichtweite, Blei, Vorlesen, Hinweis „etwa 40 m“ bei Apple Health (T76.8, T76.16).
7. Zeile „Einheiten“ in den Einstellungen unter „Sprache“, Auswahl im Willkommen (T76.3, T76.4).
8. ui-spec und ADR 0010 sind ergänzt (2026-12-17). Zum Schluss Review (Phase 60) durch einen frischen Agenten; Handytest.

Keine neuen Pakete, keine neue Berechtigung, kein neues Schema.

### Ergebnis (2026-12-17)
Schritte 1–7 umgesetzt. Nachweis: `flutter test` (alle grün, auch die 73 vorher roten), `flutter analyze` ohne Befund, `dart format --set-exit-if-changed` sauber, `flutter build apk --debug` baut.
- `context.units` (`lib/features/common/app_formats.dart`) liefert Einstellung und Sprache zusammen; `l10n.units` gibt es als Formatierer nicht mehr.
- Die rechte Achse des Diagramms ist bei Imperial 76 statt 66 dp breit, weil „0.86 cuft/min“ sonst nicht passt.
- **Zusätzlich zum Plan:** `ManualDiveDraft.validate` prüft ein unverändertes Feld mit seinem genauen gespeicherten Wert. Grund: 400 bar erscheinen als 5802 psi und 40 kg als 88.2 lb, beides liegt gerundet über der Grenze; ein solcher Tauchgang wäre sonst bei Imperial nicht speicherbar. Das gilt auch metrisch (z. B. Start 201,3 und Ende 200,9 bar, beide als 201 angezeigt).
- **Angepasste alte Tests:** T23.6 (verlangte, dass „Einheiten“ nicht in den Einstellungen steht), T23.12 (Seite eine Zeile länger) und T74.1 („Imperial“ heißt in allen drei Sprachen gleich).

## T77: Flaschengröße in cu ft (nach T76)

Status: **Plan und Testfälle abgenommen am 2026-12-17.** Kommt nach T76 und T78.

**Warum getrennt:** Liter meint das Innenvolumen der Flasche, cu ft die Luftmenge beim Arbeitsdruck. Eine „AL80“ fasst 80 cu ft bei 3000 psi, das sind rund 11 l. Ohne Arbeitsdruck lässt sich nicht umrechnen. Das braucht eine neue Spalte `working_pressure_bar` (leer erlaubt) an `dive_tanks`, also **Schema v5 mit Migration** (v4 bekommt T78). Ältere App-Versionen lehnen Sicherungen mit v5 ab (Meldung gibt es schon).

- Formular bei Imperial: „Flasche (cuft)“ und „Arbeitsdruck (psi)“, vorbelegt mit 3000. Gespeichert werden Liter und Arbeitsdruck.
- Anzeige bei Imperial: in cuft, wenn der Arbeitsdruck bekannt ist, sonst weiter in Litern. Die App rät keinen Arbeitsdruck. Importe liefern ihn bis zur App bisher nicht.

| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T77.1 | 80 cuft, 3000 psi | umrechnen | 10,95 l; zurück 80 cuft | ja: `UnimplementedError`; „11 l“ statt „80 cuft“ |
| T77.2 | Datenbank v4 mit Flaschen | App-Update | alle Flaschen erhalten, Arbeitsdruck leer | ja: Schema ist 4 statt 5 (Datei und Sicherung) |
| T77.3 | Imperial, 80 cuft, 3000 psi, 3000 → 500 psi | speichern | Luftverbrauch gleich wie bei 10,95 l metrisch | ja: 80 gilt als Liter, Fehler am Feld; „Flasche (l)“ statt „(cuft)“ |
| T77.4 | Import mit 12 l ohne Arbeitsdruck, Imperial | Detail, Formular | „12 l“; nur Notiz geändert → 12 l bleiben exakt | ja: Feld „Arbeitsdruck (psi)“ fehlt; „80 cuft“ fehlt bei zwei Flaschen. Wächter „12 l bleiben exakt“ von Anfang an grün |
| T77.5 | cuft ohne Arbeitsdruck · Arbeitsdruck 0 | speichern | Fehler am Feld Arbeitsdruck | ja: Fehler an der Größe statt am Arbeitsdruck; Feld fehlt. Wächter „zu klein für die Größe“ von Anfang an grün |
| T77.6 | Flasche mit Arbeitsdruck | metrisch die Notiz ändern; sichern und wiederherstellen | Arbeitsdruck bleibt | ja: Arbeitsdruck ist nach dem Speichern leer |
| T77.7 | Flasche mit Arbeitsdruck | metrisch die Größe ändern | Arbeitsdruck wird leer, weil er zur alten Flasche gehörte | Wächter, von Anfang an grün |
| T77.8 *(neu)* | Nur Liter bekannt, Imperial | Arbeitsdruck eintragen, speichern | 12 l bleiben, Anzeige danach in cuft | ja: Arbeitsdruck wird nicht gespeichert |
| T77.9 *(neu)* | Imperial, keine Größe, Vorschlag 3000 | verlassen; speichern | keine Nachfrage „Verwerfen?“, keine Flasche, kein Fehler | ja: Vorschlag fehlt. Wächter „zählt nicht“ von Anfang an grün |
| T77.10 *(neu)* | 80 cuft bei 3000 psi | nur den Arbeitsdruck auf 2640 ändern | Liter werden neu berechnet (12,45 l) | ja: bleibt 10,95 l |
| T77.11 *(neu)* | 320 dp, Schrift 200 %, DE/EN/ES | Formular | beide Beschriftungen ganz lesbar | ja: Beschriftungen fehlen |

T77.8 bis T77.11 kamen beim Schreiben der Tests dazu (2026-12-17), weil der Plan offen ließ, was das Formular bei nur bekannten Litern und bei leerer Größe zeigt (ui-spec §5.4). **Vom Nutzer mit den roten Tests abgenommen am 2026-12-17.**

**Stand 2026-12-17:** 25 Tests rot, 4 Wächter grün, alle bisherigen Tests grün. Dateien: `test/domain/dive/tank_size_test.dart`, `test/data/local/tank_data_test.dart`, `test/features/tank_size_test.dart`, `test/fixtures/db/schema_v4.sql`. Bei der Umsetzung anzupassen: T78.1 erwartet fest Schema 4.

**Umgesetzt 2026-12-17.** Nachweis: `flutter test`, `flutter analyze`. Review: `review.md`, Abschnitt T77. Idee für später: Auswahl gängiger Flaschen (AL80, HP100, LP85 …) mit Größe und Arbeitsdruck.

Hinweis aus der Planung: Ersetzt ein geänderter Import einen Tauchgang, übernimmt `ImportService._replace` die Flaschen ganz aus dem Import (`tanks: fresh.tanks`). Von Hand eingetragene Flaschengröße und Drücke gehen dabei verloren, schon heute. Geplant als T79.

## T78: Tauchpartner (ui-spec §5.3, §5.4, §5.11, §5.15, Wunsch 2026-12-17)

Status: **Plan und Testfälle abgenommen am 2026-12-17.** Für Version 1.2.

**Ziel:** Zu jedem Tauchgang lässt sich eintragen, mit wem man getaucht ist. Wer schon einmal dabei war, ist beim nächsten Mal mit einem Tipp ausgewählt.

### Entscheidungen des Nutzers (2026-12-17, ADR 0011)
- **E1 Liste statt Freitext:** Jeder Tauchpartner ist ein eigener Eintrag, den man wiederverwendet, mehrere pro Tauchgang. So schreibt man „Anna“ nur einmal, Umbenennen wirkt überall, und die Statistik kann zählen.
- **E2 Name und Rolle:** Name mit 1–60 Zeichen, Rolle **„Buddy“ oder „Guide“** (Wunsch des Nutzers 2026-12-17). Keine Telefonnummer, kein Brevet, kein Zugriff auf die Kontakte des Handys.
- **E2a Die Rolle gehört zur Person**, nicht zum einzelnen Tauchgang: Man legt jemanden einmal als Guide an. Wird die Rolle geändert, gilt das auch für bisherige Tauchgänge. Einen Namen gibt es nur einmal, egal in welcher Rolle.
- **E3 Anlegen direkt im Formular**, ohne Umweg über die Einstellungen. Umbenennen und Löschen in den Einstellungen, Abschnitt „TAUCHPARTNER“ nach „AUSRÜSTUNG“.
- **E4 Anzeige:** im Tauchgang-Detail und in der Statistik („TAUCHPARTNER“, die 5 häufigsten). Nicht in der Logbuch-Liste.
- **E5 Nie auf dem Teilen-Bild und nie im Diagnose-Protokoll**, weil es Namen anderer Personen sind (security.md G7, §3). In der Sicherungsdatei stehen sie, wie das ganze Logbuch.
- **E6 Reihenfolge:** T78 vor T77. T78 bekommt Schema v4, T77 dann **v5** (ADR 0010 entsprechend nachführen).

### Bedienung
- **Formular**, unter „Ausrüstung“: Überschrift „Tauchpartner“, die Gewählten als Chips mit „✕“, darunter das Feld „Name hinzufügen“. Beim Antippen erscheinen die bis zu 5 zuletzt Dabeigewesenen, beim Tippen die passenden Namen und, wenn es den Namen noch nicht gibt, zwei Zeilen: „‚Anna‘ als Buddy anlegen“ und „‚Anna‘ als Guide anlegen“. Guides tragen überall ein eigenes Icon und den Zusatz „Guide“ (nie nur das Icon, §7). Die Eingabetaste wählt den gleichnamigen Eintrag oder legt einen Buddy an. Steht beim Speichern noch ein Name im Feld, wird er übernommen (neu: als Buddy) und geht nicht still verloren.
- **Detail:** Abschnitt „TAUCHPARTNER“ nach „AUSRÜSTUNG“ mit den Namen, zuerst Guides („Omar · Guide“), dann Buddys; ohne Eintrag entfällt er.
- **Einstellungen:** Liste nach Namen, darunter klein die Rolle. Antippen öffnet Name und Rolle (Segmentknopf „Buddy“ / „Guide“) zum Ändern, dort auch „Löschen“. Ohne Einträge: „Noch keine Tauchpartner. Du legst sie beim Tauchgang an.“
- **Löschen** wie bei der Ausrüstung: verschwindet aus Vorschlägen und Liste, bleibt bei bisherigen Tauchgängen mit „(gelöscht)“ stehen.

### Datenmodell (ADR 0011)
- Tabelle `partners` (`SyncColumns`, `diver_id`, `name`, `role` als Text `buddy` oder `guide`) und `dive_partners` (`dive_id`, `partner_id`), gebaut wie `equipment` und `dive_equipment`.
- **Migration v3 → v4:** nur diese zwei Tabellen anlegen, mit Test aus einer echten v3-Datei. App-Versionen bis 1.1 lehnen neue Sicherungen ab (Meldung gibt es schon).
- Gleicher Name heißt: ohne Groß-/Kleinschreibung und Leerzeichen am Rand.
- Neue Personen werden erst mit „Speichern“ angelegt, zusammen mit dem Tauchgang in einer Transaktion. Verworfene Formulare hinterlassen niemanden.

### Testfälle
| Test | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T78.1 | Datenbankdatei in Schema v3 mit Tauchgang, Ausrüstung und Blei | öffnen | Schema v4, alles unverändert, keine Tauchpartner; einer lässt sich speichern | ja: Schema ist 3 statt 4 |
| T78.2 | Anna, tom, Ben | speichern, auflisten, umbenennen, löschen | Liste Anna, Ben, tom; neuer Name auch bei alten Tauchgängen; Gelöschte fehlen in der Liste | ja: `list` fehlt (UnimplementedError) |
| T78.3 | Anna vorhanden | „ anna “ hinzufügen | derselbe Eintrag, kein zweiter | ja: Partner kommen nicht zurück (`partners` null) |
| T78.4 | Anna gelöscht | „Anna“ neu hinzufügen | der alte Eintrag lebt wieder auf, mit der neu gewählten Rolle; alte Tauchgänge zeigen kein „(gelöscht)“ mehr | ja: Partner kommen nicht zurück (`partners` null) |
| T78.5 | Anna und Ben vorhanden | Ben in „Anna“ umbenennen; leerer Name | Fehler „Diesen Tauchpartner gibt es schon.“ bzw. „Bitte einen Namen eingeben.“, nichts gespeichert | ja: Repository: UnimplementedError; Einstellungen: Zeile „Ben“ fehlt |
| T78.6 | neuer Tauchgang | Anna neu anlegen, Ben aus den Vorschlägen, speichern, wieder öffnen | beide am Tauchgang; im Detail „Anna“ und „Ben“ | ja: Feld „Name hinzufügen“ fehlt. Wächter „ohne Eintrag kein Abschnitt“ von Anfang an grün |
| T78.7 | Formular | Anna neu anlegen, dann „Verwerfen“; bzw. Speichern schlägt fehl | niemand angelegt; bei Fehler bleibt die Eingabe stehen, zweiter Versuch legt Anna nur einmal an | ja: Datenbank: Speichern mit kaputter Partner-Tabelle gelingt, weil nichts geschrieben wird; Formular: Feld fehlt |
| T78.8 | Name getippt, nicht bestätigt | „Speichern“ | der Name ist am Tauchgang | ja: Feld fehlt |
| T78.9 | 7 Partner an verschiedenen Tagen | Feld antippen; „an“ tippen | die 5 zuletzt Dabeigewesenen, ohne schon gewählte; danach nur passende Namen | ja: `recent` fehlt; Feld fehlt |
| T78.10 | Tauchgang mit Anna | Anna abwählen, speichern; nur die Notiz ändern | Anna weg; sonst bleiben die Partner unverändert | ja: `partners` ist null; Chip fehlt |
| T78.11 | Tauchgang mit Anna | Import ersetzt ihn; löschen und „Rückgängig“ | Anna bleibt | ja: Partner kommen nicht zurück (`partners` null) |
| T78.12 | Tauchgang mit gelöschtem Ben | Detail, Formular | „Ben (gelöscht)“, im Formular abwählbar | ja: „Ben“ fehlt im Detail |
| T78.13 | 3× Anna, 2× Ben, 1 Tauchgang ohne | Statistik | „Anna 3×“, „Ben 2×“, Guides mit Zusatz „Guide“; ohne Partner kein Abschnitt; höchstens 5 | ja: Repository: UnimplementedError; Abschnitt fehlt. Wächter „ohne Partner kein Abschnitt“ von Anfang an grün |
| T78.14 | Tauchgang mit Anna | Teilen-Bild; Speicherfehler auslösen, Protokoll lesen | „Anna“ kommt nirgends vor | ja: Protokoll: Feld fehlt. Wächter Teilen-Bild von Anfang an grün |
| T78.15 | Tauchgang mit Anna | sichern, wiederherstellen; Sicherung aus v3 wiederherstellen | Anna bleibt; v3 öffnet ohne Tauchpartner | ja: `partners` ist null, auch nach Sicherung aus v3 |
| T78.16 | Einstellungen mit und ohne Einträge | öffnen, umbenennen, löschen | Liste bzw. Hinweistext; Löschen fragt nach | ja: Abschnitt und Zeilen fehlen |
| T78.17 | 320 dp, Schrift 200 %, Name mit 60 Zeichen, DE/EN/ES | Formular, Detail, Einstellungen, Statistik | nichts abgeschnitten | ja: 12 Fälle (3 Sprachen × 4 Seiten): Name steht nirgends |
| T78.18 | Vorlesen | Chip im Formular | „Anna, Buddy, entfernen“; Vorschläge einzeln vorgelesen | ja: Chip fehlt |
| T78.19 | „Omar“ getippt, noch unbekannt | „als Guide anlegen“, speichern | Omar ist Guide; Detail zeigt „Omar · Guide“ vor den Buddys | ja: Feld fehlt (gemeinsam mit T78.6) |
| T78.20 | Omar als Guide an zwei Tauchgängen | in den Einstellungen auf „Buddy“ stellen | beide Tauchgänge zeigen ihn als Buddy; Verknüpfungen unverändert | ja: UnimplementedError |
| T78.21 | Omar ist Guide | im Formular „omar“ tippen | Vorschlag „Omar · Guide“, keine Zeile zum Neuanlegen | ja: Feld fehlt |
| T78.22 | unbekannte Rolle in der Datenbank | öffnen | gilt als Buddy, kein Absturz | ja: UnimplementedError |

**Stand 2026-12-17:** 39 Tests rot, 3 Wächter grün, alle bisherigen Tests grün. Dateien: `test/data/local/partner_data_test.dart`, `test/features/logbook/partner_test.dart`, `test/fixtures/db/schema_v3.sql`. Bei der Umsetzung anzupassen: T40.1 erwartet fest Schema 3.

### Umsetzung in Schritten
1. ADR 0011, ui-spec, security.md (Namen Dritter, Teilen-Bild) und ADR 0010 (T77 → v5) nachführen.
2. Rote Tests, Abnahme.
3. Tabellen, Migration, Repository; `Dive.partners` mit „null lässt die Verknüpfungen stehen“ wie bei `equipmentIds`.
4. Feld im Formular, Detail, Einstellungen, Statistik; Texte in drei Sprachen (Rollen EN „Buddy“ / „Guide“, ES „Compañero“ / „Guía“).
5. **Datenschutzerklärung** ergänzen (Namen von Tauchpartnern, nur lokal, in der Sicherung enthalten). Veröffentlicht wird sie erst mit Version 1.2 und nach Abnahme.
6. Review durch einen frischen Agenten, Handytest.

**Umgesetzt 2026-12-17** (rote Tests am selben Tag vom Nutzer abgenommen). Nachweis: `flutter test`, `flutter analyze`.
- Zusätzlich zu den abgenommenen Tests: ganzer Import ersetzt den Tauchgang (T78.11), Vorschläge als eigene Schaltflächen (T78.18), Vorschläge über der Tastatur und auch nach dem Ziehen noch antippbar (T78.9), Seite „Tauchpartner bearbeiten“ bei 200 % (T78.17), 8 dp Abstand der Chips.
- **Rundgang (Nachtrag, Wunsch des Nutzers 2026-12-17):** fehlte im Plan. Seite 5 heißt „Ausrüstung und Tauchpartner“ und hat einen vierten Punkt (ui-spec §5.17). T69.2, T69.3 und T69.11 vorher rot gesehen; neuer Layout-Test für alle sechs Seiten auf Englisch und Spanisch. Der Rundgang startet nach dem Update nicht von selbst: **„Was ist neu“ von 1.2 muss Tauchpartner und Einheiten nennen.**
- Berichtigt in den abgenommenen Tests: T78.7 sucht den Zurück-Knopf nach Typ statt nach englischem Namen; T78.21 sucht „‚omar‘“ statt „anlegen“ (das Wort steht auch bei der Ausrüstung).
- Angepasst: T40.1 (neuestes Schema), T23.12 (wartet nach dem Rollen, die Seite ist länger geworden), T74.1 (Buddy, Guide, Name sind im Englischen gleich).
- Datenschutzerklärung (Schritt 5): vom Nutzer abgenommen am 2026-12-17 und in `docs/datenschutz.md` eingetragen (Abschnitte 3, 4, 6 und 8). Der Text sagt, dass Löschen den Namen nur ausblendet. Abschnitt 8 verspricht einen Hinweis in der App nur noch, wenn Daten das Gerät auf neuen Wegen verlassen.

Keine neuen Pakete, keine neue Berechtigung. Nicht enthalten: Suche oder Filter nach Tauchpartner, weitere Rollen, Unterschrift des Partners, Teilen mit dem Partner.

## T79: Flaschendaten beim Ersetzen behalten (ui-spec §5.9, Wunsch 2026-12-17)

Status: **Plan und Testfälle abgenommen am 2026-12-17.** Für Version 1.2.

**Problem:** Findet ein Import einen Tauchgang mit gleicher Kennung, aber abweichenden Daten, und der Nutzer bestätigt ihn, übernimmt `ImportService._replace` die Flaschen ganz aus dem Import (`tanks: fresh.tanks`). Von Hand eingetragene Flaschengröße, Arbeitsdruck, Drücke und Gas gehen verloren. Dasselbe gilt für eine eingetragene Mindesttemperatur und Ø-Tiefe, wenn der Import keine liefert. Das trifft vor allem bearbeitete Tauchgänge: Wer Tiefe, Dauer oder Startzeit von Hand ändert, bekommt beim nächsten Import genau diese Nachfrage.

**Ziel:** Was der Nutzer eingetragen hat, verschwindet durch einen Import nicht. Gemessenes kommt weiter aus dem Import.

### Regeln
Die App speichert nicht, ob ein Wert von Hand oder aus einem Import stammt. Deshalb entscheidet die Art des Werts:
- **E1 Angaben zur Flasche** (Größe mit Arbeitsdruck, Gas): Der vorhandene Wert bleibt, der Import füllt nur Leeres. Wie beim Tauchplatz (T25.3). Größe und Arbeitsdruck gehören zusammen: Kommt die Größe aus dem Import, kommt auch der Arbeitsdruck von dort.
- **E2 Messwerte** (Start- und Enddruck, Mindest- und Höchsttemperatur, Ø-Tiefe): Der Import gewinnt; liefert er keinen Wert, bleibt der vorhandene. Passt der behaltene Wert nicht zu den neuen (Enddruck nicht unter dem Startdruck, Mindest- über Höchsttemperatur, Ø- über Maximaltiefe), entfällt er.
- **E3 Nur die erste Flasche** (Index 0) wird so zusammengeführt, nur sie lässt sich im Formular bearbeiten. Weitere Flaschen kommen aus dem Import. Liefert der Import gar keine Flasche, bleiben alle vorhandenen.
- **E4** Keine neue Frage und kein neuer Text in der Vorschau. Profil, Ereignisse, Tiefe, Dauer und Startzeit kommen wie bisher aus dem Import.

**Folge von E1:** Hat man am Tauchcomputer selbst die Flaschengröße oder das Gas berichtigt, übernimmt ein erneuter Import das nicht; man ändert es im Formular.

**Folge von E2:** Liefert der Import den Druck nur im Profil und nicht an der Flasche, bleiben die eingetragenen Drücke, auch wenn die Kurve abweicht. So ist es nach dem Bearbeiten im Formular schon heute.

### Testfälle
| Nr. | Gegeben | Wenn | Dann | Rot gesehen |
|---|---|---|---|---|
| T79.1 | 80 cuft bei 3000 psi eingetragen | Import ohne Flaschengröße ersetzt | Größe und Arbeitsdruck exakt gleich | ja: Größe und Arbeitsdruck leer |
| T79.2 | 15 l eingetragen | Import liefert 12 l | 15 l bleiben | ja: 12 statt 15 l |
| T79.3 | keine Größe | Import liefert 12 l | 12 l, Arbeitsdruck leer | Wächter, von Anfang an grün |
| T79.4 | EAN32 eingetragen; kein Gas eingetragen | Import liefert Luft | EAN32 bleibt; Luft | ja: Luft statt EAN32 |
| T79.5 | 200 → 60 bar eingetragen | Import ohne Drücke; Import mit 210 → 50; Import nur mit Start 50 | 200 → 60; 210 → 50; Start 50 ohne Enddruck | ja: Drücke leer, bei nur einem Wert im Import fehlt der andere. Wächter „aus dem Import“ und „passt nicht“ von Anfang an grün |
| T79.6 | Flasche eingetragen | Import ohne Flasche | alle vorhandenen Flaschen bleiben | ja: keine Flasche mehr da |
| T79.7 | zwei Flaschen, erste mit 15 l | Import mit zwei Flaschen | erste behält 15 l, zweite ganz aus dem Import | ja: erste Flasche 12 statt 15 l |
| T79.8 | 24 °C und Ø 12 m eingetragen | Import ohne diese Werte; Import mit 26 °C und Ø 14 m; Import ohne Ø mit 10 m Maximaltiefe | bleiben; aus dem Import; Ø leer | ja: Temperaturen leer. Wächter „aus dem Import“ und „passt nicht“ von Anfang an grün |
| T79.9 | Tauchgang mit Profil und Flasche | ersetzen | Profil, Ereignisse, Tiefe, Dauer, Startzeit aus dem Import; Platz, Notizen, Blei, Bedingungen, Partner bleiben (Wächter) | ja: Flaschengröße leer (gemeinsam mit T79.10); der Rest ist Wächter |
| T79.10 | derselbe Import zweimal bestätigt | Datenbank lesen | gleiche Daten, keine doppelte Flasche | ja: mit T79.9. „Zweimal bestätigt“ heißt: dazwischen von Hand geändert, sonst fragt die App nicht |

**Stand 2026-12-17:** 9 Tests rot, 6 Wächter grün, alle bisherigen Tests grün. Datei: `test/data/local/replace_tank_test.dart`.

**Umgesetzt 2026-12-17** (rote Tests am selben Tag vom Nutzer abgenommen): `lib/domain/import/replaced_values.dart`. Nachweis: `flutter test`, `flutter analyze`. Review: `review.md`, Abschnitt T79.

### Umsetzung in Schritten
1. ui-spec §5.9, rote Tests, Abnahme.
2. Zusammenführen als reine Funktion in `lib/domain/import/`, Aufruf in `ImportService._replace`.
3. Review durch einen frischen Agenten, dann Push nach Freigabe.

Keine Schemaänderung, keine neuen Pakete, keine neuen Texte. Nicht enthalten: eine Markierung, welche Werte von Hand stammen.

## T80: Leiste unten aufräumen, Statistik neu (ui-spec §2, §5.2, §5.5, §5.11, §5.15, §5.17, Wunsch 2026-12-22)

Status: **Variante B vom Nutzer gewählt am 2026-12-22, umgesetzt und vom Nutzer abgenommen am 2026-12-23.** Mit Version 1.3.1 (Build 276) bei Apple eingereicht.

**Problem:** „Importieren“ ist eine Aktion, stand aber als Ort in der Leiste. „Manuell eintragen“ war der auffälligste Knopf, obwohl die Tauchgänge meist übertragen werden. Die Statistik war nur über zwei Kacheln erreichbar.

**Lösung:** Leiste mit Logbuch, Statistik und Profil. „+“ im Logbuch öffnet ein Blatt mit allen Wegen, „Manuell eintragen“ steht zuletzt. Einstellungen hinter dem Zahnrad im Profil. Der Stil „Riff“ bleibt.

### Testfälle (`test/features/navigation_test.dart`, vorher rot gesehen)
| Nr. | Prüft |
|---|---|
| T80.1 | Leiste hat Logbuch, Statistik, Profil; jeder Tab öffnet seine Seite |
| T80.2 | „+“ öffnet das Blatt, kein schwebender Knopf über der Liste |
| T80.3 | „Manuell eintragen“ öffnet das Formular, zurück ins Logbuch |
| T80.4 | zurück aus einer Quelle zeigt das Blatt; daneben tippen oder ziehen schließt es |
| T80.5 | Zahnrad im Profil öffnet die Einstellungen |
| T80.6 | ohne Gerät: „Tauchcomputer verbinden“, zurück in die Einstellungen |
| T80.7 | Blatt auf kleinen Displays und mit großer Schrift: alles erreichbar |
| T80.8 | Blatt: Tippflächen und Kontrast |
| T80.9 | Statistik: Zahlen, dann Rekorde auf einer Karte |
| T80.10 | Statistik auf 320 und 393 dp, bis 200 % Schrift, in drei Sprachen: kein Wort wird zerteilt |

Bestehende Tests, die die alte Navigation beschrieben, sind auf die neuen Wege angepasst.

Keine Schemaänderung, keine neuen Pakete, keine neue Berechtigung. Nicht enthalten: Neugestaltung der Tauchgang-Ansicht (nächstes Update).

## T81: Suunto Ocean und Nautic per Bluetooth, experimentell (ui-spec §5.6, §5.7, Wunsch 2026-12-23)

Status: **umgesetzt am 2026-12-23, Texte vom Nutzer am selben Tag abgenommen, noch nicht mit einer echten Uhr geprüft.** Den Plan (offenen Treiber als Testversion übernehmen, Schwester testet mit Ocean und iPhone) hat der Nutzer am 2026-12-23 freigegeben. Zeitplan: ursprünglich Store erst nach erfolgreichem Test. **Geändert am 2026-12-23 vom Nutzer:** Die Ocean kommt mit Version 1.4 direkt in den Store, als „Experimentell“ gekennzeichnet; ein echter Ocean-Tauchgang ist noch nicht übertragen.

**Problem:** Die Ocean ließ sich nur über FIT-Dateien importieren. libdivecomputer hat den Treiber noch nicht aufgenommen (PR #73 ist offen).

**Lösung:** Der Treiber aus PR #73 kommt in den eigenen Fork, mit vier kleinen Ergänzungen (ADR 0002, Nachtrag 2026-12-23). Der FIT-Import bleibt als Rückfallebene.

### Regeln
- **R1** Die Uhr heißt in der Suche „Suunto Ocean <Seriennummer>“ bzw. „Suunto Nautic …“ und trägt den Hinweis „Experimentell“.
- **R2** Der Name „S19 hhhh LE“ bleibt ausgegraut mit Verweis auf FIT. Ob die Uhr darunter Tauchgänge überträgt, ist nicht bekannt. Nach dem Test neu entscheiden.
- **R3** Ist die Uhr mit demselben iPhone verbunden (Suunto-App), sendet sie keine Suchsignale. Die Suche fragt deshalb zusätzlich iOS nach verbundenen Suunto-Uhren. Auf Android gibt es das noch nicht.
- **R4** Beim ersten Verbinden fragt iOS nach dem Code auf der Uhr. Dafür wartet die App bis zu 60 s länger, nur bei diesen Uhren.
- **R5** Andere Sportarten (z. B. Laufen) werden übersprungen, bevor ihre Daten übertragen werden. Leere Einträge ebenso.
- **R6** Meldet die Uhr für einen Eintrag mehr als 16 MB, bricht die Übertragung ab. Beschädigte Daten führen zu einem Fehler, nie zu einem halben Tauchgang.
- **R7** Ein Tauchgang ohne Datum gilt als nicht lesbar und wird ausgelassen (Diagnose-Protokoll).
- **R8** Ist die Kopplung gescheitert oder veraltet, sagt die App, wie man neu koppelt.

### Testfälle
| Nr. | Prüft | Rot gesehen |
|---|---|---|
| T81.1 | Nachgebildete Uhr: alle Tauchgänge vollständig, neueste zuerst; ab dem Fingerprint nur neue | nein, Wächter: der übernommene Treiber konnte es |
| T81.2 | Verlorenes Datenpaket wird nachgeladen; Pakete einer anderen App stören nicht | nein, Wächter |
| T81.3 | Beschädigte Daten ergeben einen Fehler; Abbrechen meldet die Uhr ab; 4.000 zufällig beschädigte Tauchgänge ohne Absturz | nein, Wächter |
| T81.4 | Andere Sportarten werden vor den Daten übersprungen | ja: 5 statt 2 Übertragungen |
| T81.5 | Leerer Eintrag wird übersprungen | ja: ganze Übertragung mit Fehler beendet |
| T81.6 | Absurde Größe wird abgelehnt | ja: Daten wurden schon angefordert |
| T81.7 | Bewegungsdaten der Uhr werden keine Messpunkte | ja: zu viele Messpunkte |
| T81.8 | „Suunto Ocean …“ wird Ocean, „Suunto Nautic …“ wird Nautic, andere Namen nicht | ja: die Ocean wurde als Nautic erkannt |
| T81.9 | Datendienst der Uhr wird gewählt; Zusatzzeit nur für diese Uhren (Swift, Kotlin) | nein: Swift und Kotlin laufen nur in der CI |
| T81.10 | iOS-Suche fragt nach verbundenen Suunto-Uhren (Quelltext-Prüfung) | ja: Aufruf fehlt |
| T81.11 | Tauchgang ohne Datum wird abgelehnt | ja: wurde als Tauchgang angenommen |
| T81.12 | Ocean in der Liste: „Experimentell“, antippbar | ja: Hinweis fehlt |
| T81.13 | Suche und Checkliste nennen die Ocean | ja: Texte fehlen |
| T81.14 | Während der Übertragung: Code, Dauer, Suunto-App | ja: Texte fehlen |
| T81.15 | `stale_pairing`, `discovery_stalled`, `bond_failed`: neu koppeln, FIT-Anleitung | ja: Text fehlt, zwei Codes galten nicht als Verbindungsfehler |
| T81.16 | Uhr nicht erreicht: Hinweise und FIT-Anleitung; bei der EON Core nicht | ja: Hinweis fehlt. EON Core: Wächter |
| T81.17 | Seriennummer im Uhrnamen wird im Diagnose-Protokoll gekürzt | ja: stand vollständig da |
| T81.19 | iOS: zweiter Verbindungsversuch findet eine Uhr, die iOS selbst wieder verbunden hat (Quelltext-Prüfung) | ja: Aufruf fehlt |
| T81.18 | Lizenzhinweis zu heatshrink in der App | ja: Eintrag fehlt |

T81.1 bis T81.7: `packages/libdivecomputer_plugin/test/native/test_suunto_nautic_ble_download.c`. T12.7 prüft jetzt den Namen „S19 1DFC LE“.

### Test mit einer echten Ocean am PC (2026-12-23)
Mit einem kleinen Testprogramm (Windows-Bluetooth, derselbe C-Code wie in der App, nicht im Repo), Firmware 2.51.28:
- **Bestätigt:** Name „Suunto Ocean <Seriennummer>“, Datendienst und Merkmale, Kopplung mit Code, Anmeldung, Liste der Einträge, Überspringen anderer Sportarten (5 von 5 Einträgen, Sportarten 12 und 21).
- **Nicht geprüft:** ein Tauchgang der Ocean. Auf der Uhr lag keiner, ein Versuch im Wasserbecken wurde von der Uhr nicht gespeichert.
- **Beobachtet:** schwaches Signal, mehrere Abbrüche beim ersten Verbinden, danach stabil. Daraus folgt T81.19.

### Offen
1. ~~CI: iOS-Build und Swift-Tests~~ ✅ 2026-12-23: Lauf 51322821896 komplett grün, auch mit T81.19.
2. **Test mit der echten Ocean und iPhone** (TestFlight): finden, koppeln, übertragen, mit der Suunto-App vergleichen, zweite Übertragung ohne neue Tauchgänge.
3. **EON Core noch einmal übertragen:** Der gemeinsame Baustein `hdlc.c` verwirft jetzt leere Pakete.
4. Nach dem Test: R2, der Hinweis „Experimentell“, Android wie R3.

Bekannte Grenzen: langsam (Erfahrungswert anderer Nutzer: 21 Tauchgänge in rund 30 Minuten). Nach einem Abbruch beginnt die nächste Übertragung wieder beim neuesten Tauchgang. Ältere, schon mit der Suunto-App abgeglichene Tauchgänge löscht die Uhr nach etwa einem Monat; dafür bleibt FIT.

## T82: Version 1.4 und Reihenfolge im Rundgang (ui-spec §5.17, Wunsch 2026-12-23)

Seite 1 des Rundgangs nennt die Wege jetzt in derselben Reihenfolge wie das Blatt hinter dem Plus: Tauchcomputer, Apple Health (nur iPhone), FIT-Datei, Von Hand. Die Texte bleiben gleich.

| Nr. | Prüft | Rot gesehen |
|---|---|---|
| T82.1 | „Von Hand“ steht unter allen anderen Wegen, mit und ohne Apple Health (in T69.10) | ja: stand ganz oben |

Version 1.4.0 (Build 282) ist am 2026-12-23 bei Apple eingereicht; Store-Texte in `docs/entwickler/app-store-eintrag.md`, Abschnitt 12.
