# Runbook: `libdivecomputer` aktualisieren

Dieses Runbook beschreibt, wie `libdivecomputer` (für neue Tauchcomputer-Modelle oder Treiber-Bugfixes) sicher aktualisiert wird (ADR 0002, Constitution Regel 7).

## Hintergrund

- Das Submodul liegt unter `packages/libdivecomputer_plugin/third_party/libdivecomputer` und zeigt auf den eigenen Fork **`wessleph/libdivecomputer`** (fest auf einen Commit gepinnt, siehe `.gitmodules` und `THIRD_PARTY.md`).
- DiveDown/Submersion halten zusätzliche Patches unter `packages/libdivecomputer_plugin/patches/` (`0001-*.patch` bis `0010-*.patch`).
- Seit T81 enthält der Fork zusätzlich den Treiber für Suunto Ocean/Nautic aus dem offenen PR #73 (ADR 0002, Nachtrag 2026-12-23). Diese Commits liegen nur im Fork. Ist der PR aufgenommen, den offiziellen Stand nehmen und unsere Ergänzungen mit `test_suunto_nautic_ble_download.c` prüfen.
- **Wichtige DiveDown-Anpassungen im C-Wrapper:** `DIVEDOWN_MAX_SAMPLES`, `DIVEDOWN_MAX_DIVES` (`macos/Classes/libdc_download.c`), Release-Logging (`DIVEDOWN_NO_LOGCAT` in Android, `NDEBUG=1` im Podspec) sowie `libdc_jni.cpp`-Bounds-/Exception-Prüfungen dürfen bei Plugin-Updates nicht verloren gehen.

---

## Ablauf: Update durchführen

### 1. Fork aktualisieren und Patches prüfen
1. Im Fork `wessleph/libdivecomputer` den neuen Upstream-Stand (entweder `submersion-app/libdivecomputer` Branch `submersion-patches` oder Upstream `libdivecomputer/libdivecomputer`) holen und die Patches aus `packages/libdivecomputer_plugin/patches/` prüfen/rebasen.
2. Im DiveDown-Repo das Submodul auf den neuen Commit aktualisieren:
   ```bash
   git -C packages/libdivecomputer_plugin/third_party/libdivecomputer fetch origin
   git -C packages/libdivecomputer_plugin/third_party/libdivecomputer checkout <NEUER_COMMIT_SHA>
   ```
3. Prüfen, ob neue Quelldateien in `third_party/libdivecomputer/src/` hinzugekommen sind:
   - **Android:** `packages/libdivecomputer_plugin/android/src/main/cpp/CMakeLists.txt` prüfen (neue `.c`-Dateien ergänzen, falls nicht per Glob erfasst).
   - **iOS:** `packages/libdivecomputer_plugin/ios/build_libdc.sh` und `ios/config/config.h` prüfen.
   - **Version-Header:** `android/config/libdivecomputer/version.h` und `ios/config/libdivecomputer/version.h` an die neue `libdivecomputer`-Version anpassen.

### 2. Tests lokal und in CI ausführen
```bash
# Dart-Tests (App + Plugin)
flutter analyze
flutter test
(cd packages/libdivecomputer_plugin && flutter pub get && flutter test)

# Android-Build + Kotlin-Tests + Manifest-Policy
flutter build apk --debug
(cd android && ./gradlew :app:testDebugUnitTest :libdivecomputer_plugin:testDebugUnitTest)
(cd android && ./gradlew :app:processReleaseMainManifest)
dart run tool/check_android_manifest.dart
```
Zusätzlich auf einem verbundenen Android-Gerät (EON-Core-Rohdaten-Fixtures):
```bash
flutter test integration_test/eon_core_parse_test.dart
```
Nach dem Push auf einen Branch / `main` in GitHub Actions prüfen:
- **Linux/Android-Job:** `Native C tests (libdivecomputer wrapper)` (`ctest`), `Kotlin unit tests`, `Android debug build`.
- **iOS-Job (auf `main` oder per `workflow_dispatch`):** `Device build`, `Integration tests on the simulator` (`eon_core_parse_test.dart`), `Darwin plugin native tests`.

### 3. Dokumentation & Herkunft nachziehen
- Commit-SHA und Stand in `THIRD_PARTY.md` aktualisieren.
- Falls neue Patches entstanden oder weggefallen sind, `packages/libdivecomputer_plugin/patches/` synchron halten.

---

## Symptome & Diagnose

| Symptom | Typische Ursache | Diagnose |
|---|---|---|
| CMake/NDK-Linkfehler (`undefined reference to dc_...`) | Neue `.c`-Datei in `libdivecomputer/src/` nicht in `android/.../CMakeLists.txt` | Fehlende Symbole mit `git diff <alt>..<neu> -- src/` abgleichen |
| iOS-Build bricht in `Build libdivecomputer` ab | Veraltete `ios/config/config.h` oder neue Autotools-Abhängigkeit | Build-Log des `ios`-Jobs in GitHub Actions prüfen (`build_libdc.sh`) |
| `eon_core_parse_test.dart` schlägt fehl | Geändertes Parser-Verhalten oder verlorener Patch | Rohdaten-Diff gegen `test/fixtures/divecomputer/eon_core/*.expected.json` prüfen |
| `native_limits_test.dart` / `native_logging_test.dart` rot | DiveDown-Limits oder Logcat-Guards beim Sync überschrieben | `git diff packages/libdivecomputer_plugin/` prüfen |
| Tauchcomputer bricht im Release ab, funktioniert im Debug | R8 hat JNI-Klasse/Methode entfernt | `packages/libdivecomputer_plugin/android/consumer-rules.pro` und `mapping.txt` prüfen |

---

## Rollback

Falls nach dem Update ein Tauchcomputer-Download fehlschlägt oder Tests brechen:

```bash
# Submodul-Commit und Plugin-Änderungen auf den letzten grünen Commit zurücksetzen
git checkout <LETZTER_GRUENER_COMMIT> -- packages/libdivecomputer_plugin THIRD_PARTY.md
git submodule update --init --recursive
```
Anschließend `flutter test` und `flutter build apk --debug` erneut verifizieren und den Revert committen.
