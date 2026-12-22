# DiveDown

Tauch-Logbuch für iOS und Android, für mich, Familie und Freunde.
Tauchgänge vom Tauchcomputer (Bluetooth), aus FIT-Dateien und aus Apple Health übernehmen, Profile mit Tiefe, Temperatur, Flaschendruck und Luftverbrauch ansehen, alles offline — auf Deutsch, Englisch und Spanisch.

> Status: **Version 1.3 (Schema v7)** — veröffentlicht im Apple App Store sowie als Android-APK / Google Play interner Test.

## Entwickler-Quickstart (5 Minuten)

Voraussetzungen: Flutter **`3.47.0`** (siehe [`.github/flutter-version.txt`](.github/flutter-version.txt) und [`.github/flutter-commit.txt`](.github/flutter-commit.txt)), Git, Android SDK + NDK (für Android-Builds). Ausführliche PC-Einrichtung: [`docs/entwickler/pc-einrichtung.md`](docs/entwickler/pc-einrichtung.md).

```bash
# 1. Repo inkl. libdivecomputer-Submodul klonen
git clone --recurse-submodules https://github.com/wessleph/DiveDown.git
cd DiveDown

# 2. Abhängigkeiten laden
flutter pub get

# 3. Format, statische Analyse und alle Tests ausführen
dart format --output=none --set-exit-if-changed lib test tool integration_test
flutter analyze
flutter test

# 4. Android Debug-APK bauen oder auf verbundenem Gerät starten
flutter build apk --debug
# flutter run
```

iOS-Builds laufen über GitHub Actions auf macOS-Runnern (es gibt keinen lokalen Mac, ADR 0005). Details: [`docs/entwickler/runbooks/release.md`](docs/entwickler/runbooks/release.md).

## Projektstruktur
| Pfad | Inhalt |
|---|---|
| `docs/constitution.md` | Feste Regeln des Projekts (Stack, No-Gos, Workflow) |
| `docs/entwickler/architektur.md` | Architekturüberblick und Schichtenmodell |
| `docs/entwickler/runbooks/` | Runbooks für `libdivecomputer`-Updates und Releases |
| `docs/adr/` | Architekturentscheidungen (ADR 0001–0011) |
| `docs/roadmap.md` | Ursprüngliche Planung und Meilensteine |
| `specs/tauchcomputer-import/` | Recherche, Design, Security, UI-Spezifikation, Reviews |
| `packages/libdivecomputer_plugin/` | Natives Tauchcomputer-Plugin (C/JNI/Kotlin/Swift, BLE) |
| `.agents/skills/` | Phasen des Entwicklungsablaufs (Recherche → Review → Doku) |

Der Referenz-Checkout von Submersion (`submersion-referenz/`) ist **nicht** Teil des Repos. Er lässt sich so neu anlegen:

```bash
git clone --depth 1 --recurse-submodules --shallow-submodules https://github.com/submersion-app/submersion.git submersion-referenz
```

## Android-APK prüfen
Unter Android gibt es DiveDown auf zwei Wegen: als APK und, für eingeladene Familie und Freunde, über den internen Test von Google Play. Beide sind mit demselben Schlüssel signiert; Google signiert die Store-App mit einer Kopie davon (Play App Signing, ADR 0005). Man kann deshalb zwischen beiden wechseln, ohne neu zu installieren. Der SHA-256-Fingerabdruck des Zertifikats lautet:

```text
83:4A:81:53:5B:41:26:4E:70:C3:2D:33:9C:D1:A5:B7:ED:F4:85:05:EB:34:05:F6:84:73:88:EE:A6:8D:27:E5
```

Prüfen mit `apksigner` aus den Build-Tools des Android-SDK:

```bash
apksigner verify --print-certs app-release.apk
```

Die Zeile `Signer #1 certificate SHA-256 digest` muss denselben Wert zeigen (dort ohne Doppelpunkte und in Kleinbuchstaben). Stimmt er nicht, die APK nicht installieren.
Obtainium und Android prüfen das Zertifikat bei jedem Update selbst. Einrichtung des Schlüssels: `docs/entwickler/android-release-einrichtung.md`.

## Datenschutz
Die Datenschutzerklärung ist `docs/datenschutz.md` und erscheint über GitHub Pages unter **https://wessleph.github.io/DiveDown/datenschutz/** (Pages-Quelle: Branch `main`, Ordner `/docs`).
Vor jedem Release, das etwas am Umgang mit Daten ändert, wird sie geprüft und angepasst (Phase 60 bzw. 80). Recht: Schweizer DSG, ergänzend DSGVO.

## Lizenz
DiveDown steht unter der **GNU General Public License v3.0 oder später** (siehe `LICENSE`).
Teile stammen aus [Submersion](https://github.com/submersion-app/submersion) (GPL-3.0), siehe `THIRD_PARTY.md`.
Der Tauchplatz-Katalog enthält Daten von OpenStreetMap, verfügbar unter der Open Database License (ODbL).
