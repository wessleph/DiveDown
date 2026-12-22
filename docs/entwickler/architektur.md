# DiveDown — Architekturüberblick

Stand: Version **1.3** (Datenbankschema **v7**).

## 1. Schichtenmodell

DiveDown trennt Fachlogik strikt von Infrastruktur und Benutzeroberfläche (geprüft durch `test/tool/provenance_test.dart`):

```text
lib/
├── app/          Bootstrap (AppStartupGate, startup.dart), Riverpod-Provider, GoRouter, Theme, Lizenzen
├── domain/       Reines Dart ohne Flutter/DB: Modelle (Dive, Equipment, Partner, Certification), Import-Pipeline,
│                 Plausibilität, Filter, Export (CSV, UDDF), Metriken (SAC, AirProfile, SurfaceInterval, Stats),
│                 Einheiten, Tauchplatz-Vorschläge
├── data/
│   ├── local/    Drift/SQLite-Datenbank (database.dart, tables.dart, drift_*_repository.dart), Katalog-Loader
│   ├── backup/   .divedown-ZIP-Backup (SHA-256-Manifest, VACUUM INTO, atomarer Restore)
│   ├── import/   Adapter für BLE (libdivecomputer_plugin), FIT (Isolate + fit_tool), Apple Health
│   ├── diagnostics/ Ringpuffer-Protokoll (file_diagnostic_log.dart) & Redaktionsfilter (log_sanitizer.dart)
│   └── platform/ MethodChannels (Device, Health, Share, Backup-Ausschluss, FilePicker, Mail)
├── features/     Screens nach Bereich: logbook/, import/, profile/, settings/, onboarding/, common/
└── l10n/         ARB-Übersetzungen (app_de.arb, app_en.arb, app_es.arb; Ausgangssprache Deutsch)
```

**Abhängigkeitsregel:** `features/` spricht ausschließlich mit `app/providers.dart` und `domain/`, nie direkt mit `data/` (Ausnahmen: Typen von Backup- und Share-Foto-Ergebnissen).

## 2. Lokale Datenhaltung (Drift / SQLite v7)

- **Speicherort:** `<Application Support>/db/divedown.sqlite`, auf iOS (`isExcludedFromBackup`) und Android (`data_extraction_rules.xml`, `backup_rules.xml`) von Cloud-Backups ausgeschlossen.
- **Konventionen (ADR 0004):**
  - UUIDv4-Textschlüssel, `created_at` / `updated_at`, Soft Delete über `deleted_at` auf allen Haupttabellen (`divers`, `dives`, `dive_computers`, `equipment`, `partners`, `certifications`).
  - Alle Messwerte in **SI-Einheiten** (Meter, Sekunden, °C, Bar, Liter, Kilogramm). Metrisch/Imperial ist reine Anzeige- und Eingabe-Umrechnung (`UnitFormatter`, ADR 0010).
  - Startzeiten als **Wall-Clock-as-UTC** (Ortszeit am Tauchplatz mit optionalem `utc_offset_s`).
  - Vor jedem Schema-Upgrade wird atomar eine Kopie `before-migration.sqlite` angelegt (`startup.dart`).
- **Tauchplatz-Katalog (ADR 0006):** Komprimierter OSM/Wikidata/Submersion-Auszug (`assets/data/dive_sites.json.gz`), beim Start einmalig nach Version in `catalogue_sites` geladen.

## 3. Import-Architektur (ADR 0002, ADR 0003)

Alle Quellen liefern ein gemeinsames `ImportedDive`-Modell und durchlaufen dieselbe Prüf- und Speicherpipeline (`checkPlausibility` → `ImportService.preview` → Duplikaterkennung → `ImportService.save`):

1. **Tauchcomputer (BLE):** Über `packages/libdivecomputer_plugin` (Pigeon + Kotlin/JNI + Swift + C-Wrapper auf dem Submodul `third_party/libdivecomputer`). DiveDown nutzt ausschließlich **Bluetooth Low Energy** (kein USB/Serial).
2. **FIT-Dateien:** Vorprüfung (max. 10 MB, `.FIT`-Header, CRC-16), anschließend isoliertes Parsen (`Isolate.run` mit 30-s-Timeout und Record-Limit) in `FitDiveParser`, um das nicht mehr gewartete `fit_tool` zu kapseln.
3. **Apple Health (iOS ≥ 17):** Read-only-Zugriff (`HealthDiveChannel.swift`, `toShare: nil`), zweistufig/batched geladen (`diveWorkoutHeaders` → `diveWorkoutBatch`) und in Dart über `mapHealthDive` zusammengeführt.
4. **Manuelle Eingabe:** Validierung über `ManualDiveDraft`, automatische chronologische Nummerierung im Repository.

## 4. Diagramme, Sicherheit & Datenschutz

- **Diagramme & Karte:** Alle Profile, Sparklines, Statistiken, Share-Cards und die Offline-Weltkarte (`world_map_card.dart`) sind eigene `CustomPainter` (kein externes Chart- oder Karten-Paket). Deko-/NDL-Werte sind reine Computer-Anzeigen mit Disclaimer (Constitution Regel 5).
- **Datenschutz & Diagnose:** Keine Netzwerk-Berechtigung (`INTERNET` in Android per CI-Policy verboten), kein Tracking, keine Analytics. Diagnose-Logs werden im App-Cache gespeichert, über `log_sanitizer.dart` von MACs/UUIDs/Seriennummern/Koordinaten/Pfaden/E-Mails bereinigt, auf 5 MB / 7 Tage begrenzt und nur auf ausdrückliche Nutzeraktion geteilt.
- **Native Sicherheit:** BLE-Access-Codes liegen auf Android im Keystore (AES-256-GCM) und auf iOS in der Keychain; Apple `PrivacyInfo.xcprivacy` deklariert `UserDefaults` (`CA92.1`).

## 5. Architekturentscheidungen (ADRs)

| ADR | Thema |
|---|---|
| [ADR 0001](../adr/0001-submersion-als-codequelle.md) | Submersion (GPL-3) als Codequelle & Herkunftskennzeichnung |
| [ADR 0002](../adr/0002-tauchcomputer-plugin.md) | `libdivecomputer` über natives Plugin (`libdivecomputer_plugin`) |
| [ADR 0003](../adr/0003-gemeinsames-importmodell.md) | Gemeinsames Importmodell (`ImportedDive`) für alle Quellen |
| [ADR 0004](../adr/0004-lokales-datenmodell.md) | Lokales Datenmodell (Drift/SQLite, UUIDs, Soft Delete, SI) |
| [ADR 0005](../adr/0005-app-grundgeruest-und-build.md) | App-Grundgerüst, Builds (Windows + GitHub Actions macOS) & Signing |
| [ADR 0006](../adr/0006-tauchplatz-katalog.md) | Gebündelter Offline-Tauchplatz-Katalog (ODbL) |
| [ADR 0007](../adr/0007-ausruestung-und-blei.md) | Ausrüstung und Blei-Vorschläge |
| [ADR 0008](../adr/0008-gpl-und-app-store.md) | GPL-3 und Apple App Store (Risikoabwägung) |
| [ADR 0009](../adr/0009-englisch-und-spanisch.md) | Mehrsprachigkeit (DE, EN, ES) |
| [ADR 0010](../adr/0010-einheiten-und-arbeitsdruck.md) | Metrische/imperiale Einheiten und Flaschen-Arbeitsdruck |
| [ADR 0011](../adr/0011-tauchpartner.md) | Tauchpartner-Verwaltung |

## 6. Weiterführende Entwickler-Dokumentation

- [`pc-einrichtung.md`](pc-einrichtung.md) — Lokale Windows-Entwicklungsumgebung
- [`android-release-einrichtung.md`](android-release-einrichtung.md) & [`play-interner-test.md`](play-interner-test.md) — Android-Signierung & Verteilung
- [`ios-release-einrichtung.md`](ios-release-einrichtung.md) & [`app-store-eintrag.md`](app-store-eintrag.md) — iOS-CI, TestFlight & App Store
- [`runbooks/libdivecomputer-update.md`](runbooks/libdivecomputer-update.md) — Update-Ablauf für neue Tauchcomputer
- [`runbooks/release.md`](runbooks/release.md) — Release- & Rollback-Ablauf für iOS & Android
