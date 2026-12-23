# ADR 0002: Tauchcomputer-Anbindung über das übernommene `libdivecomputer_plugin`

- Status: **angenommen** (2026-11-18)
- Datum: 2026-11-18
- Ersetzt einen Punkt der Constitution: „libdivecomputer via `dart:ffi`“ (siehe Konsequenzen)

## Kontext
Die Recherche (Option B) ging von eigenen `dart:ffi`-Bindings aus. Submersion zeigt einen anderen, erprobten Weg:
- Das Paket `packages/libdivecomputer_plugin` hat rund 19.500 Zeilen und **importiert nichts aus der Submersion-App**, es ist also in sich geschlossen.
- Die Schnittstelle zu Dart ist mit **Pigeon** typsicher erzeugt (`DiveComputerHostApi` / `DiveComputerFlutterApi`):
  `getDeviceDescriptors`, `startDiscovery`, `startDownload`, `cancelDownload`, `submitPinCode`, `parseRawDiveData` sowie die Callbacks `onDiveDownloaded`, `onDownloadProgress` und `onError`.
- **BLE läuft nativ pro Plattform**: Kotlin auf Android, Swift auf iOS, jeweils mit eigenen `BleIoStream`, `BleScanner` und Diagnose-Code.
  Das ist genau der schwierige Teil, den wir sonst selbst bauen müssten (libdivecomputer hat kein eigenes BLE).
- libdivecomputer ist als Git-Submodul eingebunden: `submersion-app/libdivecomputer`, Branch `submersion-patches`, mit 10 Patches, vor allem für Shearwater.
- **Suunto EON Core** wird unterstützt (`DC_FAMILY_SUUNTO_EONSTEEL`, BLE und USB-HID).
  Für die **Suunto Ocean** gibt es in diesem Stand noch keinen Treiber.

## Optionen
1. Eigene `dart:ffi`-Bindings plus eigener BLE-Transport (Option B aus der Recherche).
2. **Das Plugin als eigenes Paket übernehmen** (`packages/libdivecomputer_plugin`).
3. Das Plugin als Git-Abhängigkeit direkt aus dem Submersion-Repo einbinden.

## Entscheidung
**Option 2.** Wir übernehmen das Plugin vollständig nach `packages/libdivecomputer_plugin/`. Änderungen am Plugin halten wir klein und kennzeichnen sie.
- Für **libdivecomputer** gibt es eine Update-Quelle: zuerst Submersions Fork (`submersion-patches`). Wir prüfen, ob wir einen eigenen Fork brauchen. Falls ja, ist das Original `libdivecomputer/libdivecomputer` mit denselben Patches die Basis.
  Damit kommt der Ocean-Treiber (PR #73), sobald er gemergt ist, mit dem nächsten Update.
- Desktop-Teile (Linux, Windows, macOS) nehmen wir zunächst **nicht** mit, es gibt nur iOS und Android.
  **Korrektur vom 2026-11-18 (security.md §9.2):** `macos/Classes/` bleibt erhalten, weil der Android-Build die C-Wrapper von dort kompiliert (`android/src/main/cpp/CMakeLists.txt:6`). Entfernt werden nur `linux/`, `windows/` und die macOS-Einträge im Plugin-`pubspec.yaml`.
- **Korrektur vom 2026-11-18 (Security A3):** Für libdivecomputer legen wir **einen eigenen Fork** an, mit Submersions Patches als Ausgangspunkt. Das Submodul wird auf einen geprüften Commit gepinnt, **ohne** `branch =`-Eintrag.
- Option 3 verwerfen wir, weil jedes Upstream-Update ungeprüft durchschlagen würde.

## Konsequenzen
- **Die Constitution wird angepasst:** „`libdivecomputer` über das native Plugin (Pigeon + Kotlin/JNI bzw. Swift)“ statt „via `dart:ffi`“.
- Plattformspezifischer Code (Kotlin und Swift) ist damit Teil von DiveDown. Wir bauen ihn aber nicht selbst neu, sondern pflegen ihn nur mit.
- iOS: libdivecomputer wird per `build_libdc.sh` statisch gebaut. Weil DiveDown unter GPL-3 steht und der gesamte Quellcode öffentlich ist, ist die LGPL-Pflicht zum Neu-Linken erfüllt.
- Mindestversionen: iOS 15, Android minSdk 26 (wie Submersion, endgültig festgelegt in ADR 0005).
- Das Runbook `docs/entwickler/runbooks/libdivecomputer-update.md` (Phase 80) beschreibt: Submodul hochziehen → Patches prüfen → Fixture-Tests → TestFlight.

## Nachtrag 2026-11-20: Übernahme umgesetzt
- Plugin übernommen vom Stand Submersion `e78a87cb`. Seitdem gab es upstream nur eine Plugin-Änderung (#4775, Shearwater Avelo), die wir nicht brauchen.
- libdivecomputer kommt aus dem eigenen Fork `wessleph/libdivecomputer`. Der Branch `divedown` zeigt auf `fbd2c42`, damit der Commit im Fork erreichbar ist. Das Submodul ist auf den Commit gepinnt, `.gitmodules` hat **keinen** `branch =`-Eintrag.
- `ios/Classes/` besteht wie upstream aus Symlinks auf `darwin/Sources/` und `macos/Classes/`. Sie sind als Git-Symlinks eingecheckt und funktionieren auf dem macOS-Runner. Unter Windows erscheinen sie als kleine Textdateien: **Swift-Code nur in `darwin/Sources/` bearbeiten, C-Wrapper nur in `macos/Classes/`.**
- Der Kotlin-Paketname `com.submersion.libdivecomputer` bleibt, damit Upstream-Diffs sauber bleiben. Er ist für Nutzer nicht sichtbar.

## Nachtrag 2026-12-23: Ocean-Treiber vor der Aufnahme übernommen (T81)
Vorgesehen war, auf die Aufnahme von PR #73 in libdivecomputer zu warten. Der PR ist weiter offen. Der Nutzer hat entschieden, den Treiber jetzt als **experimentell** zu übernehmen.
- **Im Fork, Branch `divedown`:** Zusammenführung von [PR #73](https://github.com/libdivecomputer/libdivecomputer/pull/73) (Stand `6635415`, LGPL-2.1+), dazu drei Änderungen aus dem Fork `deepsealabs/libdivecomputer` (andere Sportarten erkennen und früh überspringen) und eine eigene (leere Einträge überspringen, höchstens 16 MB je Eintrag). Commit: `3ab1693`.
- **Neuer eingebetteter Baustein:** `heatshrink` (nur der Entpacker, ISC-Lizenz, verträglich mit GPL-3).
- **Kein eigenes Protokoll:** Wir haben nichts selbst entschlüsselt.
- **Folge:** Bis der PR aufgenommen ist, pflegen wir den Treiber mit. Wird er aufgenommen, ersetzt der offizielle Stand unseren; unsere Ergänzungen dann einzeln prüfen (Runbook `libdivecomputer-update.md`).
- **Risiko:** `hdlc.c` nutzt auch die EON Core. Vor einer Veröffentlichung wird sie deshalb erneut am Gerät geprüft.
