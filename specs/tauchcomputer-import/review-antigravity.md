# Unabhängiges Code-Review (Phase 60) — DiveDown

- **Datum:** 2026-11-29
- **Prüfer:** Antigravity (unabhängiges Gesamt-Review gegen Spezifikation)
- **Prüfgrundlage:** `.agents/skills/60-review/SKILL.md`, `docs/constitution.md`, `docs/roadmap.md`, `docs/datenschutz.md`, `docs/adr/0004-lokales-datenmodell.md`, `docs/adr/0008-gpl-und-app-store.md`, `specs/tauchcomputer-import/` (`design.md`, `security.md`, `ui-spec.md`, `tasks.md`, `review.md`), `THIRD_PARTY.md`, `LICENSE`.
- **Umfang:** Gesamter Produktivcode (`lib/`, `android/`, `ios/`, `packages/libdivecomputer_plugin/`), Werkzeuge & CI (`tool/`, `.github/workflows/`), Lokalisierung (`lib/l10n/app_de.arb`) sowie die komplette Test-Suite (`test/`, `integration_test/`).

---

## 1. Selbst ausgeführte Prüfungen

| Prüfung | Befehl | Ergebnis |
|---|---|---|
| Statische Analyse | `flutter analyze` | **Grün** (Exit 0, `No issues found!`, 12,9 s) |
| Unit- & Widget-Tests | `flutter test` | **Grün** (Exit 0, **625/625** Tests bestanden, ~28 s) |
| Formatierung | `dart format --output=none --set-exit-if-changed lib test tool integration_test` | **Grün** (Exit 0, 192 Dateien, 0 Änderungen) |
| Stub-Detektor | Suche nach `TODO`, `FIXME`, `HACK`, `XXX`, `UnimplementedError` in `lib/` | **Sauber** (einziger Treffer: gewollter Override-Platzhalter `lib/app/providers.dart:60`) |
| Offline-First / Netzwerk | Suche nach HTTP-/Socket-Clients und `INTERNET`-Berechtigung in `lib/`, `android/`, `ios/` | **Sauber** (kein HTTP-/Socket-Client; Release-Android-Manifest ohne `INTERNET`; nur statische URLs via `url_launcher`) |
| Domänen-Schichtengrenze | Imports in `lib/domain/` | **Sauber** (reines Dart + `package:clock`; keine Flutter-/Drift-/Plugin-Imports) |
| Feature-Schichtengrenze | Imports in `lib/features/` | **3 Verstöße** (direkte `data/`-Imports, siehe W18) |

### Was insgesamt positiv auffällt
- **Offline-First & minimale Berechtigungen:** Kein Netzcode, kein Tracking, keine Analytics. Android-Release-Manifest hat kein `INTERNET`, `BLUETOOTH_SCAN` nutzt `neverForLocation`, alte BT-/Standortrechte sind auf `maxSdkVersion="30"` mit `tools:node="replace"` begrenzt und werden in der CI gegen das gemergte Manifest geprüft. iOS nutzt HealthKit strikt read-only (`toShare: nil`) und verifiziert in der CI `PERMISSION_BLUETOOTH=1` als einziges `permission_handler`-Makro.
- **Backup-Ausschluss & Secret-Ablage:** Android `data_extraction_rules.xml` und `backup_rules.xml` schließen `db/` und `ble_access_codes*.xml` aus; iOS setzt `NSURLIsExcludedFromBackupKey` auf `<Application Support>/db/`. BLE-Access-Codes werden im Android Keystore (AES-256-GCM) bzw. in der iOS Keychain (`ThisDeviceOnly`) gespeichert.
- **Saubere Domäne & Lizenzbasis:** `lib/domain/` ist vollständig von Flutter und Infrastruktur entkoppelt. Alle `pubspec.yaml`-Abhängigkeiten sind GPL-3-kompatibel; `LICENSE`, `LICENSE-GPL-3.0.txt`, `THIRD_PARTY.md` und die `LicenseRegistry`-Einträge (inkl. ODbL/OFL) sind vorhanden. Das Share-Bild wird EXIF-frei nach Positivliste neu gerendert.
- **Supply-Chain-Disziplin in Workflows:** `.gitmodules` zeigt auf einen eigenen Fork mit festem Commit (ohne `branch =`), GitHub Actions sind SHA-gepinnt, `persist-credentials: false` und minimale Permissions sind gesetzt, `gitleaks` wird per SHA-256 geprüft.

---

## 2. Kritisch (vor Release / Abnahme beheben)

### K1. Datenschutzleck im Release-Diagnose-Log: fremde BLE-Gerätenamen, ungekürzte iOS-UUIDs & rohe BLE-Hexdumps
- **Orte:**
  - `packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/BleScanner.swift:156-157, 161-164`
  - `packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/BleIoStream.swift:150, 505-510, 645-648, 1000-1003, 1220, 1230, 1248, 1253`
  - `packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/NativeLogger.swift:53`
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/BleScanner.kt:90-91, 116-118`
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/BleScanDiagnostics.kt:35-38, 48-51`
  - `lib/data/diagnostics/log_sanitizer.dart:33, 53-59`
- **Spec-Referenz:** `security.md` §3, §9.1 (A4), §10 („nicht zugeordnete Geräte nicht loggen“); `docs/datenschutz.md:33`
- **Befund:**
  1. **Fremde BLE-Geräte auf iOS:** `BleScanner.swift:156-157` loggt jedes fremde BLE-Gerät in der Umgebung als `"Unmatched peripheral <UUID> (<name>)"`. `log_sanitizer.dart:54` verwirft im Release aber nur `RegExp(r'Unmatched device', caseSensitive: false)` (Android-Wortlaut). Auf iOS landen daher Klartext-Gerätenamen Dritter (z. B. „Annas AirPods“) samt voller 36-Zeichen-UUID im exportierten `diagnostic.log`.
  2. **Fremde BLE-Geräte auf Android:** `BleScanner.kt:90-91` + `BleScanDiagnostics.kt:48-50` loggen nameless Fremdgeräte als `"Unnamed device <MAC> rssi=..."`. Auch diese werden von `_unmatched` nicht verworfen.
  3. **Ungekürzte iOS-BLE-Kennungen:** `_mac` (`log_sanitizer.dart:57-59`) kürzt nur 6-Byte-MACs (`AA:BB:CC:DD:EE:FF`), aber keine CoreBluetooth-UUIDs (`XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX`), die unter iOS als BLE-Adresse dienen.
  4. **Rohe BLE-Paket-Hexdumps im Release-Log:** `BleIoStream.swift:505-510, 645-648, 1000-1003` loggt bei jedem Write/Read/Notify bis zu 24 Bytes Rohdaten als `data=<hex>`. `log_sanitizer.dart:53` filtert nur auf das Wort `HEXDUMP` — die Swift-Hexdumps passieren ungefiltert, leaken Protokoll-/Tauchdaten und fluten den 5-MB-Ringpuffer.
  5. **iOS-Systemkonsole im Release:** `NativeLogger.swift:53` ruft unkonditioniert `print(...)` ohne `#if DEBUG` auf (anders als Android `NativeLogger.kt:34`).
- **Fix:** Fremde Geräte (`Unmatched`/`Unnamed`) und `BleIoStream`-Rohdaten im Plugin hinter `#if DEBUG` / `debuggable` legen, `NativeLogger.swift:53` mit `#if DEBUG` kapseln und in `log_sanitizer.dart` zusätzlich `Unmatched peripheral`, `Unnamed device`, `data=<hex>` sowie UUIDs (auf letzte 4 Zeichen) abfangen.

### K2. Android `libdc_jni.cpp` loggt im Release nach `logcat` & hat ungeschützte JNI-Aufrufe (SIGABRT-Risiko bei Keystore-Fehler)
- **Orte:**
  - `packages/libdivecomputer_plugin/android/src/main/cpp/libdc_jni.cpp:21, 31, 510-512, 571, 611-617, 625-626, 642-646, 708, 916-938`
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/AccessCodeStore.kt:102-124`
- **Spec-Referenz:** `security.md` §9.1 (A4: „`logcat` nur in Debug-Builds“, A5), §10
- **Befund:**
  1. Kein `__android_log_print` in `libdc_jni.cpp` ist durch `#ifndef NDEBUG` geschützt; im Release landen u. a. Gerätename (`name='%s'`), PIN-Länge, Access-Code-Status und der komplette `libdc`-Log-Callback (Z. 916) in `logcat`. Zudem leitet Z. 918–938 `libdc`-WARN/ERROR nur an `NativeTrace` (`filesDir/logs/submersion.log`, die DiveDown nicht exportiert) statt an `NativeLogger`/Flutter weiter.
  2. `AccessCodeStore.kt:102-124` fängt Keystore-Ausnahmen (`KeyStoreException`, `InvalidKeyException`, `ProviderException`) nicht ab. Nach `CallObjectMethod(..., getAccessCode)` (Z. 611–612) und `CallVoidMethod(..., setAccessCode)` (Z. 642) fehlt in `libdc_jni.cpp` jeweils `env->ExceptionCheck()`/`ExceptionClear()` — bei einem Keystore-Fehler stürzt die App nativ per `SIGABRT` ab.
- **Fix:** `__android_log_print` in `libdc_jni.cpp` per `#ifndef NDEBUG` absichern (und `CMakeLists.txt` explizit mit `NDEBUG` für Release versehen), Keystore-Fehler in `AccessCodeStore` abfangen sowie nach JNI-Aufrufen `ExceptionCheck()`/`ExceptionClear()` prüfen.

### K3. Umgehung der Seriennummer-Bindung (Attacke A1) bei `serial == null` & Kollision bei leerer/`"0"`-Seriennummer
- **Orte:**
  - `lib/domain/import/dive_computer_import.dart:102-113`
  - `lib/domain/import/dive_computer_registry.dart:119-124, 151-170, 224-236`
- **Spec-Referenz:** `security.md` §2 (G1), §9.1 (A1: „Bei abweichender Seriennummer wird kein Fingerprint geschrieben, und die App warnt.“)
- **Befund:**
  1. Sowohl `dive_computer_import.dart:110` als auch `dive_computer_registry.dart:154` prüfen `if (serial != null && stored != null && serial != stored)`. Sendet ein gefälschtes BLE-Gerät mit bekannter Adresse **kein** `DC_EVENT_DEVINFO` (`serial == null`), obwohl für das Gerät bereits eine Seriennummer gespeichert ist (`stored != null`), greift die Prüfung **nicht**: es erscheint keine Warnung, und `_store(...)` überschreibt `known.lastFingerprint` (Z. 232) mit dem gefälschten Fingerprint.
  2. Meldet ein Gerät `serial == ""` oder `"0"`, führt `findBySerial(vendor, serial)` (Z. 121–123, 163–165) dazu, dass verschiedene Geräte derselben Marke als ein Gerät kollidieren und sich gegenseitig den Fingerprint überschreiben.
- **Fix:** Wenn `stored != null && (serial == null || serial != stored)`, als Mismatch behandeln und Fingerprint **nicht** fortschreiben; leere bzw. `"0"`-Seriennummern vor Speicherung/Suche auf `null` normalisieren.

### K4. Nach fehlgeschlagenem Backup-Restore (`RestoreFailed`) bleibt die App-Datenbank dauerhaft geschlossen
- **Orte:**
  - `lib/data/backup/logbook_backup.dart:243-263`
  - `lib/features/settings/backup_flows.dart:167-186`
  - `lib/app/providers.dart:279-280`
- **Spec-Referenz:** `ui-spec.md` §5.12 („Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch ist unverändert.“); `security.md` §9.3 (O1)
- **Befund:**
  1. `LogbookBackup.restore` ruft in Z. 243 **zuerst** `await closeDatabase()` (`_db.close`) auf. Schlägt `writeDatabase` fehl (Z. 256–263), wird zwar die alte Datei zurückkopiert und `RestoreFailed` gemeldet, aber `backup_flows.dart:180-186` ruft `restartAppProvider` (anders als bei `Restored` in Z. 174–177) **nicht** auf. Die im Provider gehaltene `AppDatabase` bleibt endgültig geschlossen — jeder folgende DB-Zugriff wirft `StateError` („Can't re-open a database after closing it“), bis der Nutzer die App abschießt.
  2. `live.copy(previous.path)` und `side.deleteSync()` (Z. 247–252) stehen außerhalb des `try/catch`-Blocks: bei vollem Speicher fliegt eine unbehandelte `FileSystemException` bei bereits geschlossener DB.
- **Fix:** `live.copy` in den `try/catch`-Block ziehen und nach `RestoreFailed` ebenfalls `restartAppProvider` auslösen (oder DB sauber neu öffnen), plus Integrations-/Widget-Test gegen eine echte `AppDatabase` (nicht nur `_FakeBackup`).

### K5. Automatisches Backup vor Datenbank-Migrationen fehlt vollständig
- **Orte:**
  - `lib/data/local/database.dart:33-51`
  - `lib/app/startup.dart:21-38`
  - `test/data/local/dive_repository_test.dart:259-260` (veralteter Kommentar *„there is no v2 yet“*)
- **Spec-Referenz:** `security.md` §2 (G4: „Vor einer Migration legt die App automatisch eine Kopie der Datenbank an.“); `tasks.md` T8.4 („Vor der Migration existiert eine Kopie.“)
- **Befund:** Das Schema steht bereits auf Version 3 (`v1 → v2 → v3`), aber weder `openAppDatabase` noch `AppDatabase.migration` sichern die SQLite-Datei vor einem `onUpgrade`. Schlägt eine Migration fehl, existiert keine automatische Vorab-Kopie.
- **Fix:** Vor dem Öffnen mit Drift (oder in einem Pre-Open-Schritt nach Lesen von `PRAGMA user_version` bzw. den SQLite-Header-Bytes 60–63) bei `currentVersion > 0 && currentVersion < latestSchemaVersion` automatisch eine Kopie (inkl. ggf. WAL-Checkpoint) im `db/`-Ordner ablegen und per echtem Migrationstest (v1 → v3) absichern.

### K6. Backup-Restore ohne Dekompressionslimit (ZIP-Bombe → OOM) und ohne Prüfung von SQLite-Integrität / `user_version`
- **Orte:**
  - `lib/data/backup/logbook_backup.dart:177-222`
- **Spec-Referenz:** `security.md` §9.3 (O1: „entspricht der Logik von FIT-Dateien (Größenlimit, Inhalt nur aus dem Speicher, keine Pfade aus dem Archiv)“), §2 (G2)
- **Befund:**
  1. `_read(Uint8List bytes)` prüft in Z. 178 nur `bytes.length > maxBytes` (200 MB **komprimiert**). `ZipDecoder().decodeBytes(bytes)` (Z. 184) und `archive.findFile(_databaseName)!.content` (Z. 213) entpacken danach ohne Obergrenze für die **unkomprimierte** Größe synchron auf dem UI-Isolate. Eine präparierte `.divedown`-Datei < 1 MB kann mehrere GB RAM belegen und die App per OOM abstürzen lassen.
  2. `_read` prüft nach SHA-256 nur die 16 SQLite-Magic-Bytes, **nicht** die echte `user_version` im SQLite-Header (Bytes 60–63) gegen `manifest.schemaVersion`, nicht `schemaVersion <= 0` / `diveCount < 0`, und kein `PRAGMA quick_check`. Ein manipuliertes Manifest mit `"schemaVersion": 1` und korrupter/neuerer SQLite-Datei überschreibt die Live-DB und führt beim Neustart in einen dauerhaften Startfehler.
- **Fix:** Unkomprimierte Gesamt- und Einzeldateigröße vor dem Dekomprimieren begrenzen (im Isolate mit Timeout), `user_version` im SQLite-Header gegen `manifest.schemaVersion` sowie `PRAGMA quick_check` in einer temporären DB prüfen, bevor die Live-DB angerührt wird.

### K7. Obergrenze „max. 2.000 Tauchgänge pro Download“ fehlt vollständig; nativer Sample-Puffer wächst unbegrenzt
- **Orte:**
  - `lib/domain/import/dive_computer_import.dart:72-100`
  - `lib/data/import/divecomputer/plugin_dive_computer_source.dart:95-124`
  - `packages/libdivecomputer_plugin/macos/Classes/libdc_download.c:154-174, 721-749`
  - `ios/Runner/HealthDiveChannel.swift:98, 116-183`
- **Spec-Referenz:** `security.md` §2 (G1: „maximal 2.000 Tauchgänge pro Download und 100.000 Samples pro Tauchgang“), §9.2
- **Befund:**
  1. Das Limit von **2.000 Tauchgängen pro Download** existiert an keiner Stelle (`dive_callback` in `libdc_download.c:741` zählt nur hoch, `DiveComputerImport.download` sammelt unbegrenzt in `dives.add(dive)`).
  2. Das Limit von **100.000 Samples** greift erst nachträglich in Dart (`plausibility.dart:13, 74-76`); im C-Code (`libdc_download.c:160-170`, `push_sample`) wächst `realloc` unbegrenzt (natives OOM-Risiko durch fehlerhafte/manipulierte BLE-Daten).
  3. Analog fragt `HealthDiveChannel.swift:98` mit `HKObjectQueryNoLimit` alle Workouts samt sämtlicher Serien unbegrenzt in eine einzige MethodChannel-Antwort ab.
- **Fix:** Hartes 2.000-Tauchgänge-Limit in `libdc_download.c` (Rückgabe `0` in `dive_callback`) und in `DiveComputerImport.download` / `ImportService`, 100.000-Sample-Kappung bereits in `push_sample` sowie angemessenes Limit in `HealthDiveChannel.swift`.

### K8. Apple-Health-Diagnose-Logs (`'health'`) werden in Produktion zu 100 % still verworfen (Produktionsbug + gegensätzliche Tests)
- **Orte:**
  - `lib/data/diagnostics/log_sanitizer.dart:5-13, 31`
  - `lib/data/import/health/store_health_dive_source.dart:10, 41, 52-57`
  - `lib/features/import/health_import_screen.dart:11, 85-91`
  - `test/data/diagnostics/log_sanitizer_test.dart:103-105` vs. `test/data/import/health/store_health_dive_source_test.dart:120-169`
- **Spec-Referenz:** `tasks.md` T6.12, T6.14 vs. T10.7; `design.md` §9
- **Befund:** `StoreHealthDiveSource` und `HealthImportScreen` loggen Diagnose-Zählungen und Fehlercodes unter `healthLogCategory = 'health'`. `allowedLogCategories` in `log_sanitizer.dart:5-13` enthält aber nur `{'BLE', 'SER', 'LDC', 'app', 'import', 'backup', 'error'}` — `sanitizeLogEntry` verwirft `'health'` gezielt (`log_sanitizer_test.dart:103-105` prüft genau das!). Im Produktivbetrieb erreicht **keine einzige** Health-Logzeile die Datei `diagnostic.log`. Die Tests zu T6.12 blieben grün, weil `MemoryDiagnosticLog` (`test/support/test_app.dart:138-155`) keinen Sanitizer aufruft.
- **Fix:** Entweder Health-Import-Metriken unter `importLogCategory` loggen (z. B. `health: 2 workouts, ...`, ohne Messwerte) und `healthLogCategory` entfernen, oder `'health'` nach Prüfung in `allowedLogCategories` aufnehmen und T10.7 anpassen; zudem `MemoryDiagnosticLog` in Tests optional durch `sanitizeLogEntry` schicken.

### K9. Null-Assertion-Absturz (`siteName!`) in `lastWeightAt` und `lastConditionsAt`
- **Orte:**
  - `lib/data/local/drift_dive_repository.dart:129-141, 161-168, 192-195`
- **Spec-Referenz:** `tasks.md` T40.4; ADR 0007
- **Befund:** Bei Suche über `siteCatalogueId` prüft die `WHERE`-Bedingung nicht `d.siteName.isNotNull()`. Besitzt der gefundene Tauchgang eine `siteCatalogueId`, aber `siteName == null` (im Schema erlaubt), stürzen `lastWeightAt` (Z. 141: `rows.siteName!.trim()`) und `lastConditionsAt` (Z. 167: `row.siteName!.trim()`) mit `Null check operator used on a null value` ab.
- **Fix:** `d.siteName.isNotNull()` in die Query aufnehmen oder `siteName` nullable zurückgeben / sicher per `?? ''` behandeln.

### K10. Navigations-Sackgasse und eingefrorene Formulare bei Schreib-/Speicherfehlern
- **Orte:**
  - `lib/features/import/import_preview.dart:96-116, 130-131`
  - `lib/features/logbook/manual_dive_screen.dart:302-324`
  - `lib/features/settings/equipment_edit_screen.dart:97-110, 136-140`
  - `lib/features/onboarding/welcome_screen.dart:31-39`
  - `lib/features/import/fit_import_screen.dart:77-101`
- **Spec-Referenz:** `ui-spec.md` §4 (inkl. Speicher-voll-Dialog: *„Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.“*)
- **Befund:**
  1. `ImportPreview._save()` setzt `_saving = true` und sperrt über `PopScope(canPop: !_saving)` das Verlassen der Seite, ruft `await widget.onSave(...)` aber **ohne `try/catch/finally`** auf. Bei einer Ausnahme bleibt der Nutzer endlos auf dem Screen gefangen. Zudem meldet `saved.length == 0` bei lauter `Failed`-Ergebnissen kommentarlos *„0 Tauchgänge importiert“*.
  2. `ManualDiveScreen._save()`, `EquipmentEditScreen._save()`/`_delete()` und `WelcomeScreen._start()` setzen ebenfalls `_saving = true` ohne `try/catch/finally` → bei DB-/Dateisystemfehler bleibt der Button dauerhaft gesperrt ohne Fehlermeldung. `FitImportScreen._start()` fängt unerwartete Fehler von `parse()`/`preview()` ebenfalls nicht ab (Endlos-Ladezustand).
  3. Die in `ui-spec.md` §4 geforderte Behandlung von „Speicher voll“ (`SQLITE_FULL` / `ENOSPC`) fehlt komplett in Code und `app_de.arb`.
- **Fix:** Alle Schreibaktionen in `try/catch/finally` kapseln (`_saving = false` im Fehlerfall), `Failed`-Ergebnisse aus `importDives` dem Nutzer melden, und Speicher-voll-Fehler gezielt mit dem §4-Dialog abfangen.

### K11. `checkPlausibility`: `NaN`-Bypass bei Temperatur, ungeprüfte Kopf-/Tankwerte & FIT-Absturz bei doppeltem `(timeS, tankIndex)`
- **Orte:**
  - `lib/domain/import/plausibility.dart:66-129`
  - `lib/data/import/fit/fit_dive_parser.dart:160-163, 206-214`
  - `lib/data/import/divecomputer/parsed_dive_adapter.dart:48-56`
  - `lib/data/import/health/health_dive_mapper.dart:57-73`
  - `lib/data/local/drift_dive_repository.dart:494-503` & `lib/data/local/tables.dart:129`
- **Spec-Referenz:** `security.md` §2 (G1: Tiefe 0–350 m, Dauer < 24 h, Temperatur −5 bis 45 °C, Druck 0–400 bar; „Ungültige Samples werden verworfen und geloggt“), §9.1 (A2: Obergrenze für FIT-Datensätze)
- **Befund:**
  1. **`double.nan`-Bypass (`plausibility.dart:92-94`):** `temp < minTemperatureLimitC || temp > maxTemperatureLimitC` ist für `double.nan` `false` → `NaN`-Temperaturen passieren ungeprüft (anders als Tiefe/Druck).
  2. **FIT-DB-Absturz (`fit_dive_parser.dart:206-214` + `drift_dive_repository.dart:494-503`):** Fallen zwei `tank_update`-Messungen derselben Flasche auf dieselbe Sekunde `t`, hängt `pressuresAt[t]` beide Einträge an; `plausibility.dart:99-103` dedupliziert nicht pro `tankIndex`. Beim Speichern in `dive_tank_pressures` (PK `{diveId, timeS, tankIndex}`) wirft SQLite `UNIQUE constraint failed` — der gesamte Tauchgang scheitert als `Failed`.
  3. **Ungeprüfte Kopf-/Flaschenfelder & fehlendes Logging:** Alle Adapter berechnen `minTemperatureC`, `maxTemperatureC`, `avgDepthM` **vor** `checkPlausibility`; verworfene Ausreißer-Samples (z. B. 80 °C) bleiben in den Kopfwerten erhalten. `dive.tanks` (`startPressureBar`, `endPressureBar`, `volumeL`), negative `s.timeS` und unplausible Kopfwerte (`avgDepthM < 0`) werden nie geprüft. Verworfene Samples werden zudem entgegen G1 nirgends geloggt. Außerdem fehlt im FIT-Parser (`fit_dive_parser.dart:160`) eine explizite Datensatz-Obergrenze gemäß A2.
- **Fix:** `!(temp >= minTemperatureLimitC && temp <= maxTemperatureLimitC)` verwenden, `(timeS, tankIndex)` deduplizieren, `tanks`, `timeS >= 0` und Kopfwerte in `checkPlausibility` validieren bzw. aus bereinigten Samples neu berechnen, verworfene Samples loggen und im FIT-Parser eine Record-Obergrenze setzen.

---

## 3. Wichtig (zeitnah beheben)

### W1. Android `ACTION_SEND` akzeptiert `file://`-URIs, unbegrenzte Threads & Einzelslot-Race
- **Orte:** `android/app/src/main/AndroidManifest.xml:32, 53-59`, `android/app/src/main/kotlin/io/github/wessleph/divedown/MainActivity.kt:19, 75-128`
- **Spec-Referenz:** `security.md` §2 (G2: „keine Pfade aus fremden Quellen“), §9.2
- **Befund:** Im Gegensatz zu `ACTION_VIEW` (`AndroidManifest.xml:63`, `android:scheme="content"`) beschränkt `ACTION_SEND` das Schema nicht, und `MainActivity.kt:76-91` prüft `uri.scheme == ContentResolver.SCHEME_CONTENT` nicht. `contentResolver.openInputStream(uri)` öffnet auch `file://`-URIs (z. B. App-interne Dateien oder `/dev/zero`). Zudem startet jeder Intent ungebremst einen neuen `Thread`, `runOnUiThread` prüft nicht `isFinishing || isDestroyed`, `pendingShare` ist nur ein Einzelslot, und ein Fehler in `describe(uri)` bricht den gesamten Import ab statt auf `lastPathSegment` zurückzufallen.
- **Fix:** Strikt `uri.scheme == ContentResolver.SCHEME_CONTENT` prüfen, Single-Thread-Executor nutzen, `pendingShare` als Liste führen, `describe(uri)` separat mit `try/catch` absichern.

### W2. Weitere Umgehungen im `LogSanitizer` (Seriennummer-Varianten, Koordinaten, Benutzerpfade mit Leerzeichen)
- **Orte:** `lib/data/diagnostics/log_sanitizer.dart:62-83`
- **Spec-Referenz:** `security.md` §3, §9.1 (A4)
- **Befund:**
  1. `_serial` (`\b((?:serial|sn)\s*[=:]\s*)(?:0x)?([0-9A-Za-z]+)`) verpasst `serialNumber=` / `serial_number=` sowie Seriennummern mit Bindestrichen (`serial=1234-5678-9012` → `-5678-9012` bleibt im Klartext).
  2. `_coordinate` (`-?\b\d{1,3}\.\d{4,}\b`) wird durch Richtungsbuchstaben ohne Leerzeichen (`27.8123N`), 3 Nachkommastellen (`27.812, 33.920` ≈ 110 m), deutsches Komma (`27,8123`) und DMS (`27°48'44"N`) umgangen.
  3. `_userPath` stoppt am ersten Leerzeichen (`C:\Users\Anna Mueller\app` → `[entfernt] Mueller\app` leakt den Nachnamen).
- **Fix:** Regexes entsprechend erweitern (inkl. UUIDs aus K1) und Negativtests ergänzen.

### W3. iOS `NSFileProtectionComplete` (A5) nicht umgesetzt
- **Orte:** `ios/Runner/Runner.entitlements:1-8`, `ios/Runner/AppDelegate.swift:55-93`, `packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/BleIoStream.swift:739`
- **Spec-Referenz:** `security.md` §9.1 (A5: „Unter iOS `NSFileProtectionComplete`, wo machbar.“)
- **Befund:** Weder `com.apple.developer.default-data-protection` in `Runner.entitlements` noch `FileProtectionType.complete` auf dem Datenbankordner in `AppDelegate.swift` sind gesetzt. `BleIoStream.swift:739` nutzt `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` statt `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, obwohl BLE-Transfers nur im entsperrten Vordergrund laufen.
- **Fix:** `FileProtectionType.complete` auf `<Application Support>/db/` (oder als Entitlement) setzen und Keychain-Attribut auf `WhenUnlockedThisDeviceOnly` schärfen.

### W4. Temporäre Dateien und Alt-Backups bleiben liegen (`before-restore.sqlite`, iOS `Documents/Inbox/`, `share/`- & `file_picker`-Cache)
- **Orte:** `lib/data/backup/logbook_backup.dart:133, 244-255`, `ios/Runner/SharedFileInbox.swift:10-29, 71-88`, `lib/main.dart:57-62`, `lib/features/logbook/share_dive_screen.dart:40-51`, `lib/data/platform/system_file_picker.dart:24-44`
- **Spec-Referenz:** `security.md` §2 (G7), §9.2, §9.3 (O1)
- **Befund:**
  1. `before-restore.sqlite` wird nach erfolgreichem Restore oder App-Start nie gelöscht — eine unverschlüsselte Kopie des alten Logbuchs (inkl. Apple-Health-Pulsdaten) bleibt dauerhaft liegen.
  2. iOS `Documents/Inbox/` wird bei Absturz vor `readSharedFile` nie beim App-Start bereinigt und liegt unter `Documents/` standardmäßig im iCloud-Backup.
  3. `ShareDiveScreen.initState()` löscht `<cache>/share/` nicht beim Öffnen der Seite (G7), `main.dart` leert beim Start keinen `file_picker`-Cache (§9.2), und in `SystemFilePicker.pick()` liegen `FilePicker.pickFiles` (Z. 25) sowie `clearTemporaryFiles()` im `finally` (Z. 42) ohne `try/catch` (ein Fehler beim Aufräumen überschreibt das Ergebnis).
- **Fix:** `before-restore.sqlite` nach bestätigtem Neustart und `Documents/Inbox/` + `file_picker`-Cache beim App-Start aufräumen; `ShareDiveScreen.initState()` leert `share/`; `SystemFilePicker` sauber absichern.

### W5. Backup enthält `catalogue_sites` und `app_meta` entgegen ADR 0004 (plus WAL-Risiko beim Sichern vor Restore)
- **Orte:** `lib/data/backup/logbook_backup.dart:141-144, 243-252`, `docs/adr/0004-lokales-datenmodell.md:45, 51`
- **Spec-Referenz:** `docs/adr/0004-lokales-datenmodell.md:45, 51` („`catalogue_sites` gehört **nicht** zur Sicherung … Wie `catalogue_sites` gehört `app_meta` nicht zur Sicherung.“)
- **Befund:** `VACUUM INTO` sichert die gesamte DB inklusive ~5.401 Katalogzeilen und `app_meta` (`catalogue_version`, `last_backup_at`, `backup_snoozed_until`, `active_diver_id`). Beim Restore werden lokale Metadaten überschrieben. Zudem kopiert `restore` in Z. 247 nur `divedown.sqlite` nach `before-restore.sqlite` und löscht `-wal`/`-shm` (Z. 249–252), ohne vorherigen `PRAGMA wal_checkpoint(TRUNCATE)`.
- **Fix:** Vor dem Sichern/Kopieren WAL-Checkpoint erzwingen und Widerspruch zwischen ADR 0004 und Backup-Inhalt (entweder Tabellen aus Snapshot leeren und `active_diver_id` im Manifest führen, oder ADR 0004 bewusst aktualisieren) auflösen.

### W6. Systematischer Rechenfehler in `SacCalculator.segments` (`depthIn`) sowie negative SAC-/Verbrauchswerte & Div-by-0-Risiko
- **Orte:** `lib/domain/metrics/sac_calculator.dart:53-55, 94-107`, `lib/domain/metrics/air_profile.dart:108, 164`
- **Spec-Referenz:** `design.md` §6; `ui-spec.md` §6; `tasks.md` T7.3
- **Befund:**
  1. `depthIn(from, to)` (`sac_calculator.dart:94-100`) filtert strikt `s.timeS >= from && s.timeS < to`. Bei 30-s-Samples `(0, 30, 60)` integriert `meanDepthFromSamples(inside)` für `[0, 60)` nur `[0, 30]` und ignoriert die zweite Hälfte der Minute komplett (bei Abstieg `0 → 10 → 20 m` ergibt sich `5 m` statt `10 m` → **+33 % Fehler im SAC**). Selbst bei 10-s-Samples fehlt in jeder Minute das letzte Sechstel `[50, 60)`.
  2. `AirProfile._measuredAt` (`air_profile.dart:164`) begrenzt `usedLitres` nicht auf `>= 0` (bei leichtem Sensor-Druckanstieg zu Beginn erscheinen negative Liter).
  3. `SacCalculator.average` (`sac_calculator.dart:53-55`) liefert bei `start < end` negative SAC-Werte und bei ungeprüftem negativem `avgDepthM ≈ -9,95 m` Division durch 0 (`Infinity`/`NaN`).
- **Fix:** Tiefe in `depthIn(from, to)` linear an `from` und `to` interpolieren und über das volle Intervall `[from, to]` integrieren; `usedLitres >= 0` und `start >= end` / `ambient > 0` absichern.

### W7. SQLite `LOWER()` bricht deutsche Umlaute bei „Zuletzt bei …“-Vorschlägen
- **Orte:** `lib/data/local/drift_dive_repository.dart:127, 190`
- **Spec-Referenz:** `tasks.md` T40.4; `constitution.md` §2 (Deutsch)
- **Befund:** `d.siteName.trim().lower().equals(name)` vergleicht SQLite-`LOWER()` (ASCII-only: `Ü` bleibt `Ü`) gegen Dart-`toLowerCase()` (`Ü` wird `ü`). Für Tauchplätze wie `"Überlingen"`, `"Ägypten"` oder `"Österreich"` findet die Suche keinen Treffer, wenn Groß-/Kleinschreibung variiert.
- **Fix:** Normalisierte Suche in Dart (oder ASCII-/Unicode-Faltung in einer Spalte bzw. In-Memory-Filter auf den Tauchgängen des Tauchers) statt SQLite-`LOWER()`.

### W8. Negative Tauchgangsnummern beim Verschieben der Startnummer (+ fehlende Transaktion)
- **Orte:** `lib/features/settings/settings_screen.dart:220-254`, `lib/data/local/drift_dive_repository.dart:328-340`
- **Spec-Referenz:** `ui-spec.md` §5.11; `tasks.md` T26
- **Befund:** Wird `firstDiveNumber` nach unten geändert (`delta < 0`) und existiert ein Tauchgang mit Nummer `< 1 - delta`, erzeugt `shiftNumbers` negative Nummern (z. B. `#-94`), die der Editor (`≥ 1`) danach nicht mehr speichern kann. Zudem laufen `shiftNumbers` und `diverRepository.update` nicht in einer Transaktion.
- **Fix:** Vorab prüfen, dass `minNumber + delta >= 1` (sonst kappen oder ablehnen), und beide Updates transaktional koppeln.

### W9. `ImportService`: Batch-Ähnlichkeits-Inkonsistenz & Koordinaten-Mischung; `ManualDiveDraft` sperrt Tauchgänge < 30 s
- **Orte:** `lib/domain/import/import_service.dart:63-87, 92-126, 197-202`, `lib/domain/dive/manual_dive_draft.dart:78, 177-183, 274, 298-303`
- **Spec-Referenz:** `design.md` §4.1; `ui-spec.md` §5.4, §5.9
- **Befund:**
  1. `ImportService.preview()` prüft Batch-intern nur exakte `source:sourceId`-Treffer, nicht ähnliche Tauchgänge (±2 min, ±0,5 m). Bei zwei ähnlichen Tauchgängen im selben Batch markiert `preview` beide als neu, `importDives` stuft den zweiten nach dem Speichern des ersten als `NeedsConfirmation` ein und überspringt ihn still.
  2. In `_replace` (`import_service.dart:197-202`) werden `fresh.siteLat`/`siteLon` übernommen, wenn `old` einen manuellen `siteName` ohne Koordinaten hat — Ort und Koordinaten zweier verschiedener Plätze vermischen sich.
  3. `ManualDiveDraft.fromDive` (`manual_dive_draft.dart:78`) rundet `durationS < 30` auf `'0'`, was `validate()` (`>= 1`, Z. 180) ablehnt — solche importierten Tauchgänge lassen sich nicht einmal für eine Notiz bearbeiten. Außerdem kann `toDive` `minTemperatureC > maxTemperatureC` (Z. 298–303) sowie bei Trimix `o2 + he > 1.0` (Z. 274) erzeugen.
- **Fix:** Batch-Ähnlichkeit bereits in `preview()` berücksichtigen; Koordinaten in `_replace` an `old.siteName == null` binden; in `ManualDiveDraft` für unveränderte Kurzdauer `< 60 s` die Originaldauer zulassen und `maxTemperatureC`/`he` konsistent halten.

### W10. Echte Suunto Ocean (`"S19 hhhh LE"`) unsichtbar im Scanner; `PluginDiveComputerSource.download` ungeschützt gegen `FormatException` & Listener-Leak
- **Orte:**
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/UnsupportedComputers.kt:15-26`
  - `packages/libdivecomputer_plugin/darwin/Sources/LibDCDarwin/BleScanner.swift:179-188`
  - `packages/libdivecomputer_plugin/macos/Classes/libdc_wrapper.c:247-304`
  - `lib/data/import/divecomputer/plugin_dive_computer_source.dart:24-25, 91-124`
  - `lib/data/import/divecomputer/parsed_dive_adapter.dart:163-169`
- **Spec-Referenz:** `design.md` §4.1, §7; `ui-spec.md` §5.6
- **Befund:**
  1. Laut `libdc_wrapper.c:247-291` funkt eine reale Suunto Ocean als `"S19 <4 hex> LE"`. `UnsupportedComputers.kt` und `BleScanner.swift` prüfen nur `"Ocean"`/`"Suunto Ocean"` — echte Suunto-Ocean-Uhren erscheinen daher gar nicht statt ausgegraut mit FIT-Hinweis.
  2. In `plugin_dive_computer_source.dart:100-105` läuft `importedFromParsedDive` ohne `try/catch` im Stream-Listener; ein ungültiger Hex-Fingerprint in `_hexToBytes` (`parsed_dive_adapter.dart:167`) wirft eine ungefangene `FormatException`, der Download-Stream hängt danach endlos. Zudem startet `subscription` schon vor `onListen` (Leak, wenn der Stream nie abonniert wird).
- **Fix:** `"S19 <4 hex> LE"` in `UnsupportedComputers` (Android & iOS) aufnehmen; `_hexToBytes` mit `int.tryParse` absichern und Adapteraufruf im Stream-Listener in `try/catch` einschließen.

### W11. Plattform-Kanäle & Mailer mit lückenhafter Fehlerbehandlung
- **Orte:** `lib/data/platform/health_channel.dart:35-41, 57-70`, `lib/data/platform/device_channel.dart:15`, `lib/data/platform/share_channel.dart:52-67`, `lib/data/platform/email_feedback_mailer.dart:29`
- **Spec-Referenz:** `tasks.md` T6.2; `security.md` §9.1 (A2)
- **Befund:**
  - `ChannelHealthStore.diveWorkouts` (Z. 57–61) fängt nur `TypeError`, nicht `RangeError` (kurze `[ms, val]`-Liste in Z. 69), `ArgumentError` (Z. 65) oder `UnsupportedError` (`NaN.toInt()`); `requestReadAccess` (Z. 35–41) fängt keine `MissingPluginException`.
  - `DeviceChannel.sdkInt()` (Z. 15) verwendet ungeschütztes `!`.
  - `ChannelSharedFiles._read` (Z. 53, 58) castet ohne `try/catch` im `MethodCallHandler`.
  - `EmailFeedbackMailer` (Z. 29) fängt nur `FlutterEmailSenderException`, nicht `PlatformException`/`MissingPluginException`.
- **Fix:** Alle Kanal-Grenzen defensiv typprüfen und in definierte Domänen-Fehler wandeln.

### W12. UI-Spec-Lücken bei Fehlerzuständen („Logs an Entwickler senden“), Skeletons (> 300 ms) & Blank-Screens
- **Orte:**
  - `lib/app/startup_gate.dart:69-117` (`_StartupError` hat `diagnosticLog`, aber keinen „Logs senden“-Button)
  - `lib/features/logbook/logbook_screen.dart:50, 112-142` (kein „Logs senden“, keine 6 Skeleton-Zeilen bei > 300 ms)
  - `lib/features/logbook/statistics_screen.dart:39, 94-122` (kein „Logs senden“, kein Skeleton)
  - `lib/features/logbook/dive_detail_screen.dart:120-121` & `lib/features/logbook/share_dive_screen.dart:132` (`AsyncError` zeigt irreführend *„Diesen Tauchgang gibt es nicht mehr.“*)
  - `lib/features/logbook/profile_fullscreen_screen.dart:49-55` (bei `dive == null` leerer Querformat-Screen ohne Schließen-Button!)
  - `lib/features/logbook/manual_dive_screen.dart:111, 669` (`findById == null` bleibt leer)
  - `lib/features/settings/diagnostics_screen.dart:54-58` (`FutureBuilder` ignoriert `snapshot.hasError`)
  - `lib/features/import/dive_computer_screen.dart:542-558` (`DownloadEnd.connectionLost` ohne „Logs senden“ entgegen §5.7)
  - `lib/features/import/fit_import_screen.dart:160-182` (`_failed` ohne „Logs senden“ entgegen §5.8)
  - `lib/features/import/health_import_screen.dart:155-156, 223-230` (ohne „Logs senden“; leerer Screen bei `logbookProvider`-Fehler)
- **Spec-Referenz:** `ui-spec.md` §4, §5.2, §5.7, §5.8; `design.md` §9
- **Fix:** Einheitliche Fehlerkarte mit „Erneut versuchen“ + „Logs an Entwickler senden“ an allen Fehlerzuständen verdrahten, `AsyncError` getrennt von „nicht gefunden“ behandeln, Schließen-Button im Vollbild-Fallback und 6 Skeleton-Zeilen (> 300 ms) im Logbuch ergänzen.

### W13. Interaktions- & Darstellungsfehler in Detail, Profil-Diagramm, Editor, Vorschau & Backup
- **Orte:**
  - `lib/features/logbook/profile_chart.dart:412-415, 562-579, 844-876, 915-926, 962-981`
  - `lib/features/logbook/dive_detail_screen.dart:510-554`
  - `lib/features/logbook/manual_dive_screen.dart:608-609, 726-730`
  - `lib/features/import/import_preview.dart:198, 207-217`
  - `lib/features/settings/backup_flows.dart:65-68, 167` & `lib/app/providers.dart:190-195`
- **Spec-Referenz:** `ui-spec.md` §5.3, §5.4, §5.9, §5.12, §6
- **Befund:**
  1. **Profil-Ereignisse (`profile_chart.dart:915-926`):** Alle Ereignispunkte auf der Kurve werden in `colors.depth` gezeichnet statt Warnungen in `error`; Antippen zeigt keinen Text (§6).
  2. **Rechte Achsen & Minutentabelle (`profile_chart.dart:412-415, 844-876`):** Druck-Achse beschriftet nur `'0 bar'` (kein Maximum), SAC-Achse gar nichts; die Minutentabelle filtert hart `s.timeS % 60 == 0` (bleibt bei ungeraden Sample-Abständen/Apple Watch leer oder lückenhaft; ohne Spaltenköpfe und ohne Puls).
  3. **`TextPainter`-Ressourcenleck (`profile_chart.dart:962-981`):** `_ProfilePainter._text` ruft nie `.dispose()` auf (anders als `ShareCardPainter`).
  4. **Defekter Info-Button & fehlende SAC-Zustände (`dive_detail_screen.dart:510-554`, `profile_chart.dart:562-579`):** Das Info-Icon bei fehlendem Druck hat `onPressed: () {}` (Antippen tut auf Touch-Geräten nichts). Bei manuellen Tauchgängen mit Druck aber ohne Flaschengröße fehlt der Link *„Flaschengröße eintragen“* (existiert nur im `ProfileChart`). Bei Apple-Watch-Tauchgängen erscheinen entgegen §5.3 weiterhin `Ø-SAC: —` und *„Start- und Enddruck eintragen“*.
  5. **Minus-Temperatur auf iOS unmöglich (`manual_dive_screen.dart:608-609, 726-730`):** `TextInputType.numberWithOptions(decimal: true)` fehlt `signed: true` — gültige Temperaturen bis −5 °C lassen sich auf iOS nicht eintippen.
  6. **Import-Vorschau (`import_preview.dart:198, 207-217`):** Während `_load()` läuft, zeigt `ConfirmReason.similar` kurz fälschlich `previewSameIdOtherData`; während `_saving` bleiben Checkbox/Zeilen anklickbar; der §5.9-Hinweis *„Bei N Tauchgängen wurden unplausible Messwerte entfernt.“* fehlt.
  7. **Backup-Flow (`backup_flows.dart:65-68, 167`):** Beim Restore fehlt Fortschrittsanzeige/Sperre (§5.12); beim Erstellen ignoriert `shareFileProvider` (`providers.dart:190-195`) `ShareResult.dismissed`, sodass auch ein abgebrochener Teilen-Dialog `lastBackupAt` setzt und *„Sicherung erstellt“* meldet.

### W14. Fehlende `mounted`-Prüfungen nach `await` (Riverpod-3-`StateError` / `setState after dispose`)
- **Orte:** `lib/features/import/dive_computer_screen.dart:170-182`, `lib/features/logbook/manual_dive_screen.dart:310, 355-367`, `lib/features/settings/equipment_edit_screen.dart:108, 135-138`, `lib/features/import/import_preview.dart:108-111`, `lib/features/onboarding/welcome_screen.dart:36-38`, `lib/features/logbook/dive_detail_screen.dart:61-63`, `lib/features/settings/settings_screen.dart:196-200, 252-260, 283-287, 487-491`, `lib/features/settings/backup_flows.dart:64-67, 168-183`, `lib/features/settings/diagnostics_screen.dart:35-41`, `lib/features/settings/feedback_screen.dart:60-77`, `lib/features/logbook/share_dive_screen.dart:103-110`, `lib/features/logbook/logbook_screen.dart:612-617`
- **Befund:** Nach asynchronen Aufrufen (`await showDialog`, `showDatePicker`, `save`, `share`, `restore`) wird `setState` oder `ref.read`/`ref.invalidate` vor bzw. ohne `if (!mounted)` / `if (!context.mounted)` aufgerufen. Schließt der Nutzer währenddessen den Screen, wirft Flutter bzw. Riverpod 3 einen `StateError`.
- **Fix:** `if (!mounted) return;` konsequent direkt nach jedem `await` vor jedem `setState`/`ref`/`context`-Zugriff setzen.

### W15. Barrierefreiheit: WCAG-AA-Kontrast auf `surfaceTint`, Farbe als einziger Träger, 200 %-Textumbruch, Abstände < 8 dp & Semantics
- **Orte & Befund:**
  1. **WCAG-AA-Kontrast < 4,5:1 auf `surfaceTint` (`#DDEFF0`):** `ui-spec.md` §1 fordert explizit *„darauf nur Text in `onSurface`“*. Tatsächlich nutzen `primary` (`#0B7A80`, Kontrast **4,19:1–4,30:1 < 4,5:1**) bzw. `onSurfaceMuted` (`#55727A`, **4,27:1 < 4,5:1**) auf `surfaceTint`:
     - `lib/features/settings/settings_screen.dart:412-422` („Standard“-Badge, `labelSmall` in `primary`)
     - `lib/features/logbook/logbook_screen.dart:364-445` (hervorgehobene Import-Karten)
     - `lib/features/logbook/dive_detail_screen.dart:157-209` (Kopf-Verlauf mit `onSurfaceMuted` und `TextButton` in `primary`)
  2. **Bedeutung nur über Farbe (`ui-spec.md` §1, §7):**
     - `lib/features/logbook/profile_chart.dart:209-215`: Ebenen-`FilterChip`s haben `showCheckmark: false`, kein Icon und kein Farbmuster — Zustand und Kurvenzuordnung sind ohne Farbe nicht erkennbar.
     - `lib/features/logbook/dive_detail_screen.dart:320-328`: Warn-Ereignisse unterscheiden sich nur über die Punktfarbe (`error` vs. `depth`), ohne Warn-Icon.
     - `lib/features/logbook/dive_detail_screen.dart:425-438` & `manual_dive_screen.dart:566-577`: Gelöschte Ausrüstungsteile nur über `onSurfaceMuted`-Farbe gekennzeichnet.
  3. **200 %-Schriftgröße bricht Layouts (`ui-spec.md` §4, §7):**
     - `lib/features/logbook/statistics_screen.dart:230, 247`: Feste Breiten `SizedBox(width: 52)` / `SizedBox(width: 40)` brechen Jahreszahlen (`"202\n6"`) um.
     - `lib/features/logbook/logbook_screen.dart:599-620` (`_BackupReminder`) & `lib/features/logbook/manual_dive_screen.dart:407-426, 512-531, 552-559`: Einzeilige `Row` mit `Expanded(Text)` + `TextButton` quetscht den Text auf schmalen Displays bei 200 % Schrift.
  4. **Touch-Abstände < 8 dp (`ui-spec.md` §7):** `manual_dive_screen.dart:783-797` (Sterne `spacing: 0`), `:444-477, 563-564` (Chips `6 dp`), `profile_chart.dart:206-207` (`6/0 dp`), `logbook_screen.dart:604-619` (`0 dp`), `share_dive_screen.dart:285, 330` (`runSpacing: 4`).
  5. **Fehlende Semantics (`ui-spec.md` §7):** `lib/features/import/compare_sheet.dart:118-130` (Vergleichs-Diagramm ohne `Semantics`) und `lib/features/import/import_preview.dart:207-299` (Checkbox ohne Tauchgangs-Kontext).

### W16. Performance bei großem Logbuch (> 500 Tauchgänge) & fehlende Responsive-Layouts (§5.2, §8)
- **Orte:** `lib/data/local/drift_dive_repository.dart:264, 302-322`, `lib/features/logbook/logbook_screen.dart:242-261`, `lib/features/logbook/dive_detail_screen.dart:151, 530`, `lib/app/home_shell.dart:32-55`
- **Spec-Referenz:** `ui-spec.md` §5.2, §8
- **Befund:**
  1. `listForDiver` / `_loadProfiles` lädt **alle rohen Samples aller Tauchgänge** (bei 500 × 3.600 = 1,8 Mio. Zeilen, unchunked `isIn`) in den RAM, obwohl die Liste nur 34-dp-Sparklines zeichnet.
  2. Bei > 500 Einträgen fehlen die geforderten Sticky-Monatsüberschriften und die Schnellscroll-Leiste (`logbook_screen.dart:242-261`).
  3. **Kleine Displays (< 360 dp):** `dive_detail_screen.dart:530` schaltet erst bei `scale > 1.5` auf 1 Spalte statt bei `< 360 dp` (auf 320–359 dp bleibt es 2- bzw. 3-spaltig). Querformat-Detail (60 %/40 %) und Tablet-Split-View (≥ 840 dp) aus §8 sind nicht implementiert.

### W17. Deutsche Texte & ARB-Regel: fehlende Plurale, fehlende Pflichttexte & hartkodierte UI-Strings
- **Orte:**
  - `lib/l10n/app_de.arb:38, 53, 92, 157`
  - `lib/domain/feedback/feedback_mail.dart:36-37`, `lib/domain/units/unit_formatter.dart:42`, `lib/features/import/compare_sheet.dart:69`
  - `lib/features/logbook/logbook_screen.dart:340, 452, 455`, `lib/features/logbook/profile_chart.dart:497-503, 592, 722, 740, 846`
- **Spec-Referenz:** `ui-spec.md` §3, §9; `constitution.md` §2
- **Befund:**
  1. Fehlende ICU-Plurale in `app_de.arb`: `diagnosticsMore` (Z. 38: *„… 1 weitere Zeilen“*), `restoreSummary` (Z. 53: *„1 Tauchgänge“*), `settingsRenumbered` (Z. 92: *„1 Tauchgänge neu nummeriert“*), `durationSpoken` (Z. 157: Screenreader liest *„1 Minuten“*).
  2. Hartkodierte deutsche/Format-Strings außerhalb `app_de.arb`: `'DiveDown: Fehler'` / `'DiveDown: Verbesserungsvorschlag'` (`feedback_mail.dart:36-37`), `'Luft'` (`unit_formatter.dart:42`), `'–'` statt `l10n.valueMissing` (`compare_sheet.dart:69`), direkte Einheiten-Suffixe in `profile_chart.dart` und `logbook_screen.dart:340, 452, 455` (`depth.replaceFirst(' m', '')` bricht sofort bei imperialen Einheiten `ft`).
  3. Fehlende Pflichttexte in `app_de.arb` für Speicher-voll-Dialog (§4) und entfernte unplausible Messwerte (§5.9).

### W18. Schichtengrenze (`features/` → `data/`) & Submersion-Compliance
- **Orte:**
  - `lib/features/import/health_import_screen.dart:11`, `lib/features/settings/backup_flows.dart:8-9`, `lib/features/logbook/share_dive_screen.dart:9-10`
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/DiveComputerHostApiImpl.kt:839, 918`
  - `packages/libdivecomputer_plugin/android/src/main/kotlin/com/submersion/libdivecomputer/SerialDownloadRunner.kt:45`
  - `lib/data/import/fit/fit_dive_parser.dart:1, 153`
- **Spec-Referenz:** `design.md` §2 („`features/` sprechen nur mit Providern und Domänen-Schnittstellen, nie direkt mit Drift oder dem Plugin“); `constitution.md` §3 („Name und Logo ‚Submersion‘ werden nicht verwendet“, „Herkunftsangabe im Dateikopf“)
- **Befund:**
  1. Drei Feature-Dateien importieren Typen/Konstanten direkt aus `lib/data/`.
  2. Drei Android-Fehlermeldungen im Plugin enthalten noch `"Please update Submersion (to the latest version)."` und können an Nutzer/Logs gelangen.
  3. `lib/data/import/fit/fit_dive_parser.dart` fehlt der Herkunftskopf am Dateianfang (anders als `health_dive_mapper.dart:1-8` und die sechs Extraktoren), obwohl `THIRD_PARTY.md:11` die Datei als Submersion-Derivat listet.

### W19. CI-, Policy- & Supply-Chain-Lücken
- **Orte:** `.github/workflows/ci.yml:51-74`, `.github/workflows/ios-release.yml:24-124`, `tool/ci/install_flutter.sh:13`, `tool/android_manifest_policy.dart:46-71`, `tool/workflow_policy.dart:39-40, 63-108`
- **Spec-Referenz:** `security.md` §2 (G6), §9.1 (A3)
- **Befund:**
  1. **Android-Kotlin-Unit-Tests laufen in der CI nie:** `ci.yml:51-74` führt weder `:app:testDebugUnitTest` noch `:libdivecomputer_plugin:testDebugUnitTest` aus — `SharedFileIntakeTest.kt` (A2), `AccessCodeStoreTest.kt` (A5), `NativeLoggerTest.kt` (A4) und `UnsupportedComputersTest.kt` sind im CI ungetestet.
  2. **Flutter-Clone per veränderlichem Tag:** `install_flutter.sh:13` nutzt `git clone --branch "$version"` ohne Commit-SHA-/Hash-Prüfung — auch im signierten `ios-release.yml:44` mit Apple-Signatur-Secrets.
  3. **Fehlender Makro-Check im Release & Dependabot:** `ios-release.yml` prüft das `permission_handler_apple`-Makro nicht (anders als `ci.yml:156-165`); `.github/dependabot.yml` fehlt (`security.md` G6); `--dart-define=GIT_SHA` (`ios-release.yml:107`) wird in `lib/` nirgends ausgelesen.
  4. **Blinde Flecken in Policy-Tools:** `android_manifest_policy.dart:46-71` prüft kein `<uses-permission-sdk-23>` und akzeptiert leere Attributwerte in M5. `workflow_policy.dart:39-40, 63-108` hat Lücken in W3 (`contents: write`/`id-token: write`), W4 (`secrets['...']`/`toJSON(secrets)`), W5 (`.contains()` ignoriert `|| true`) und W7 (`github.ref_name`, `inputs.*`).

### W20. Tests ohne Aussage & wesentliche Testlücken
Die Test-Suite (625 Tests) ist in den Domänen- und Widget-Kernpfaden überwiegend substanziell, weist aber mehrere Tests mit falscher Sicherheit und kritische Lücken auf:

| Testdatei : Zeile | Problem / Lücke |
|---|---|
| `test/data/import/health/store_health_dive_source_test.dart:120-169` vs. `test/data/diagnostics/log_sanitizer_test.dart:103-105` | **Verdeckter Produktionsbug (K8):** Test nutzt ungefiltertes `MemoryDiagnosticLog` (`test/support/test_app.dart:138-155`), während `log_sanitizer_test.dart` exakt das Verwerfen von `'health'` testet. |
| `test/features/settings/backup_test.dart:17-49, 243-266` | **Verdeckter Produktionsbug (K4):** `_FakeBackup` schließt keine echte DB — dass `RestoreFailed` eine geschlossene Live-DB hinterlässt, fällt nicht auf. Außerdem keine Tests für `AppBackupActions` / `AppStartupGate`. |
| `test/data/backup/logbook_backup_test.dart:317-321` | **Unzureichender Sicherheitstest (K6):** Prüft nur komprimierte Länge (`200 MB + 1`), nicht unkomprimierte ZIP-Bombe, korrupte SQLite-Inhalte oder abweichende `user_version`. |
| `test/data/local/dive_repository_test.dart:259-260` & `test/data/local/migration_test.dart` | **Migrations-Lücke (K5):** Veralteter Kommentar *„there is no v2 yet“*; kein Test prüft eine Vorab-Backup-Kopie vor Migration, keinen v1→v3-Backup-Restore und keine v3-Spalten nach einer v1→v3-Migration. |
| `test/domain/import/plausibility_test.dart` | **Lücke (K11):** Keine Tests für `double.nan`, `double.infinity`, negative Flaschendrücke, doppelte `(timeS, tankIndex)` oder verwaiste Ausreißer in `minTemperatureC`/`maxTemperatureC`/`avgDepthM`. |
| `test/app/theme_test.dart:70-102` & gesamte `test/features/` | **A11y-Lücke (W15):** `theme_test.dart` prüft nur 5/15 Textstile und nur Light-Theme; `lerp`-Test prüft nur `t=0`/`t=1` auf `.depth`. Kein einziger Test prüft `textContrastGuideline` im **Dark-Theme**; Settings, Statistics, Feedback, Equipment, Health, Welcome, Share und ProfileFullscreen haben gar keine Tap-Target-/Kontrast-Tests. |
| `test/features/logbook/dive_detail_test.dart:84` | **Schein-Test (W13):** Prüft nur `find.byTooltip(l10n.sacNeedsPressure)` und merkt daher nicht, dass `onPressed: () {}` beim Antippen wirkungslos ist. |
| `test/tool/android_signing_test.dart:10-48` & `test/tool/play_signing_test.dart:12-47` | **Fragile Config-Tests:** Naive `indexOf('}')`-Blocksuche (bricht bei verschachtelten Blöcken) und dateiweite Substring-Checks statt echtem Block-Parsing. |
| `test/app/startup_test.dart:174-220` | **Fragiler Manifest-Test:** Parsen von XML per Regex statt `package:xml` (obwohl `xml` bereits in `pubspec.yaml` hängt). |
| `test/ios/ios_config_test.dart:109-113` & `test/ios/ios_health_config_test.dart:60-70` | **Veralteter / schwacher iOS-Test:** `ios_config_test.dart` prüft das alte `Podfile` statt SPM (`Package.swift`); `ios_health_config_test.dart` prüft nur Substrings statt Plist-Struktur. |
| `test/features/import/fit_import_test.dart` & `import_preview_test.dart` | **Lücke:** Kein Test für `quietLoad` (< 300 ms ohne Spinner) in `fit_import_test.dart`; kein UI-Test für `sameIdDifferentContent` (Überschreiben bestehender Tauchgänge). |

---

## 4. Nice-to-have

- **N1. `FileDiagnosticLog` Robustheit (`lib/data/diagnostics/file_diagnostic_log.dart:56, 70-81, 98, 116`):** Eine einzelne Logzeile größer als `maxBytes * 3 ~/ 4` führt in `_trim()` dazu, dass `keep` leer bleibt und gerade der neueste Fehler gelöscht wird; `\r` wird in Z. 56 nicht ersetzt (bricht Zeilenformat bei `LineSplitter`/`prune`); `prune()` läuft nur beim App-Start, nicht vor `export()`.
- **N2. `SiteSuggester` & eigene Plätze (`lib/domain/sites/site_suggestions.dart:180-182, 201-206`, `lib/data/local/drift_site_repository.dart:36-46`):** `_distanceKm` kann bei antipodalen Punkten `h > 1.0` → `NaN` erzeugen (`clamp(0.0, 1.0)` fehlt); `_cut` schneidet per UTF-16 `substring` und kann Emojis trennen; `ownSites` dedupliziert case-sensitiv, während andere Stellen case-insensitiv vergleichen.
- **N3. `ShareCardLayout.decode` (`lib/domain/share/share_card.dart:172-180, 223-234`):** Lässt `'NaN'` und `'Infinity'` durch (`!v.isFinite` fehlt).
- **N4. Datenbank- & Repository-Details:**
  - `lib/data/local/tables.dart:3, 38`: Kommentar nennt noch „Schema v2“; Index auf `dives(diver_id, source, source_id)` fehlt.
  - `lib/data/local/drift_dive_repository.dart:272-275`: `listWithTanksForDiver` fehlt `orderBy` entgegen Interface-Vertrag (`dive_repository.dart:59`).
  - `lib/data/local/drift_dive_repository.dart:669, 680`: `_fromRow` wirft bei unbekanntem `source`/`waterType` statt defensivem Fallback.
  - `lib/data/local/drift_dive_computer_repository.dart:34-35`: `findById` filtert `deletedAt.isNull()`, wodurch vergessene Tauchcomputer auf alten Tauchgängen ihr Modell-Label verlieren.
  - `lib/data/local/drift_equipment_repository.dart:42`: `save()` liefert das ungetrimmte `item.notes` zurück.
  - `lib/main.dart:63-68`: `loadBundledCatalogue` fängt nur `on Exception`, nicht `on Object`.
  - `lib/app/providers.dart:379, 555-560`: `c.address ?? c.serial` greift bei leerem String `''` nicht; `refreshDivesIn` invalidiert `diveEquipmentProvider` nicht.
  - `lib/app/router.dart:29`: `_rootNavigatorKey` ist top-level global statt pro `routerProvider`-Instanz (heikel bei `restartAppProvider` / Tests).
- **N5. UI-/L10n-/Plattform-Kleinigkeiten:**
  - Hauptaktions-Buttons ohne `56 dp` Mindesthöhe (`ui-spec.md` §1/§7): `lib/features/import/dive_computer_screen.dart:363, 426, 504, 512, 536, 564`, `lib/features/import/fit_import_screen.dart:176`, `lib/features/settings/diagnostics_screen.dart:121`.
  - `lib/features/logbook/dive_detail_screen.dart:405`: Bei Ausrüstung ohne Blei wird „Blei —“ weggelassen statt angezeigt (`ui-spec.md` §5.3).
  - Ungenutzte/veraltete ARB-Schlüssel in `lib/l10n/app_de.arb:182` (`metricPressure`), `:185` (`metricWaterType`), `:327` (`importComingSoon`), `:497` (`feedbackIdeaHint` nennt Sichtweite als Wunsch, seit T40 umgesetzt).
  - `lib/features/logbook/logbook_screen.dart:588, 615` & `lib/features/import/import_screen.dart:58`: `DateTime.now()` statt `clock.now()`.
  - `lib/features/logbook/statistics_screen.dart:192, 203`: `# · <Ort>` bei `number == null`; `context.go` statt `context.push` verliert Zurück-Navigation aus Statistik-Rekorden.
  - `lib/features/import/dive_computer_screen.dart:183-184, 383-388`: `_awake.keepOn(false)` nicht im `try/finally`; Radar-Icon nur bei `disableAnimations == true` statt animiertem Radar-Icon (§5.6).
  - `lib/features/onboarding/welcome_screen.dart:49` & `lib/features/import/import_preview.dart:403`: kein `keyboardDismissBehavior: onDrag`; `WelcomeScreen` pinnt „Los geht’s“ nicht über der Tastatur.
  - `lib/features/import/compare_sheet.dart:259-260`: `_ComparePainter.shouldRepaint` ignoriert Farbänderungen; `lib/features/logbook/share_dive_screen.dart:310, 322, 338`: Slider/Buttons während `_busy` weiter bedienbar.
  - `android/app/src/main/kotlin/io/github/wessleph/divedown/MainActivity.kt:44-55`: `requestBluetoothEnable` ruft `result.success(null)` sofort vor dem Systemdialog-Ergebnis auf; `SharedFileIntake.kt:23-25` lässt `"."` und Steuerzeichen durch.
  - `ios/Runner/HealthDiveChannel.swift:142-143`: Fehler bei Temperatur- und Puls-Queries werden still zu `[]` verschluckt.
  - `tool/build_site_catalogue.py:75`: `_valid_coordinate` akzeptiert Python `bool` (`isinstance(True, int)`).
  - `packages/libdivecomputer_plugin/android/src/main/cpp/CMakeLists.txt:151`: kein explizites `NDEBUG` für Release-Builds.
  - `.gitignore:13-20`: `upload-key.properties` (nur in `android/.gitignore`) sowie `*.key`, `*.csr`, `*.cer`, `*.b64` fehlen im Root-`.gitignore`.

---

## 5. Was in die Doku / Spec nachgezogen werden muss (Phase 60, Punkt 6)

Folgende Widersprüche zwischen aktueller Implementierung, ADRs und Spezifikation sind offen und sollten dokumentiert bzw. aufgelöst werden:

1. **Öffentlicher App Store vs. `security.md` R5 & `docs/datenschutz.md`:**
   - `docs/adr/0008-gpl-und-app-store.md:50-55` (Nachtrag 2026-11-29) beschließt die **öffentliche** App-Store-Veröffentlichung ohne GPL-3-§7-Erlaubnis von Submersion.
   - `specs/tauchcomputer-import/security.md:151` (R5) beschreibt das Restrisiko noch als *„Privat … Apple entfernt die App aus TestFlight“*.
   - `docs/datenschutz.md:52-53` nennt für iOS nur **TestFlight**, nicht den öffentlichen **Apple App Store** (muss vor Einreichung angepasst werden).
2. **Backup-Umfang vs. ADR 0004:**
   - `docs/adr/0004-lokales-datenmodell.md:45, 51` schließt `catalogue_sites` und `app_meta` ausdrücklich aus Sicherungen aus; `lib/data/backup/logbook_backup.dart:141-144` sichert per `VACUUM INTO` beide Tabellen mit (und benötigt `active_diver_id` aus `app_meta`).
3. **Health-Log-Kategorie vs. `tasks.md`:**
   - `tasks.md` T6.12 verlangt Logging unter Kategorie `'health'`, während `tasks.md` T10.7 verlangt, `'health'` im Sanitizer zu verwerfen (Ursache von K8).
4. **Veraltete Abhängigkeitsliste in `specs/tauchcomputer-import/security.md:100-118`:**
   - Fünf direkte Produktiv-Abhängigkeiten aus `pubspec.yaml` (`clock`, `url_launcher`, `archive`, `crypto`, `flutter_email_sender`) fehlen in §5; dafür stehen noch ungenutzte Pakete (`riverpod_annotation`, `fl_chart`, `equatable`) darin.
5. **Abgehakte Tasks mit fehlender Umsetzung in `specs/tauchcomputer-import/tasks.md`:**
   - T8.4 (DB-Kopie vor Migration, siehe K5), T11.7 (ZIP-Größenlimit unkomprimiert, siehe K6) sowie „Logs an Entwickler senden“ / Skeletons / Speicher-voll-Dialog aus `ui-spec.md` §4 (siehe K10, W12) sind offen bzw. unvollständig umgesetzt.
