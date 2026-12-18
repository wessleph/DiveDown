# Runbook: Release (iOS & Android)

Dieses Runbook beschreibt den kompletten Release-Ablauf für DiveDown (ADR 0005).

## Voraussetzungen

- `main` ist grün in GitHub Actions (`.github/workflows/ci.yml`: `checks`, `android`, `ios`).
- Datenschutzerklärung (`docs/datenschutz.md`) wurde geprüft, falls sich der Umgang mit Daten geändert hat.
- Lokaler Signierschlüssel für Android ist gemäß [`android-release-einrichtung.md`](../android-release-einrichtung.md) vorhanden (niemals im Repo!).
- GitHub-Environment `release` enthält gültige iOS-Signing-Secrets gemäß [`ios-release-einrichtung.md`](../ios-release-einrichtung.md).

---

## 1. Version erhöhen und prüfen

1. In `pubspec.yaml` `version: X.Y.Z+N` hochzählen (`N` strikt steigend für Play Store und App Store Connect).
2. Lokal alle Prüfungen laufen lassen:
   ```bash
   dart format --output=none --set-exit-if-changed lib test tool integration_test
   flutter analyze
   flutter test
   (cd packages/libdivecomputer_plugin && flutter pub get && flutter test)
   ```
3. Änderung committen, auf `main` pushen und den grünen `CI`-Lauf abwarten.

---

## 2. Android-Release (lokal auf Windows)

Release-Signierung erfolgt **ausschließlich lokal auf dem PC** (Keystore liegt nie in GitHub Secrets, `security.md` A3).

### Release-APK (für direkte Verteilung / Obtainium)
```bash
flutter build apk --release
```
Ausgabe: `build/app/outputs/flutter-apk/app-release.apk`.

**Pflichtprüfung vor Verteilung:**
1. Manifest-Policy prüfen:
   ```bash
   (cd android && ./gradlew :app:processReleaseMainManifest)
   dart run tool/check_android_manifest.dart
   ```
2. Signatur-Fingerabdruck prüfen (muss mit dem SHA-256 in `README.md` übereinstimmen):
   ```bash
   apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
   ```

### Google Play interner Test (AAB)
```bash
flutter build appbundle --release
```
Ausgabe: `build/app/outputs/bundle/release/app-release.aab` — hochladen in der Google Play Console (Track „Interner Test“, Details in [`play-interner-test.md`](../play-interner-test.md)).

---

## 3. iOS-Release (GitHub Actions → TestFlight / App Store)

1. Git-Tag setzen und pushen (oder Workflow `iOS Release` manuell auf `main` auslösen):
   ```bash
   git tag vX.Y.Z
   git push origin vX.Y.Z
   ```
2. GitHub Actions führt `.github/workflows/ios-release.yml` im geschützten Environment `release` aus und lädt die signierte `.ipa` nach TestFlight / App Store Connect hoch.
3. In App Store Connect:
   - Export-Compliance (`ITSAppUsesNonExemptEncryption = false`) und `PrivacyInfo.xcprivacy`-Validierung prüfen.
   - Build im internen TestFlight testen (u. a. BLE-Import, FIT-Teilen, Apple Health, Backup/Restore).
   - Für öffentliche Versionen Release-Notes (DE/EN/ES) gemäß [`app-store-eintrag.md`](../app-store-eintrag.md) prüfen und zur Prüfung einreichen.

---

## Symptome & Diagnose

| Symptom | Typische Ursache | Diagnose |
|---|---|---|
| `check_android_manifest.dart` schlägt fehl | Neues Plugin hat unerlaubte Permission (`INTERNET`, Storage, USB-Host) gemergt | `build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml` prüfen |
| `apksigner` zeigt falschen Fingerabdruck | Debug- oder falscher Keystore aktiv | `android/key.properties` / `android/upload-key.properties` und `android/app/build.gradle.kts` prüfen |
| App Store Connect lehnt Build ab (`ITMS-91053`) | Fehlendes/ungültiges `PrivacyInfo.xcprivacy` | `test/ios/ios_config_test.dart` lokal laufen lassen und Xcode-Resources prüfen |
| `ios-release.yml` scheitert beim Signing | Abgelaufenes Zertifikat oder Provisioning Profile | Ablaufdatum in Apple Developer Portal & GitHub-Environment-Secrets prüfen |
| `ios-release.yml` überspringt den Job | Tag beginnt nicht mit `v` oder falscher Branch | Regel W5 (`refs/tags/v*` oder `refs/heads/main`) prüfen |

---

## Rollback

- **Android (APK / Obtainium):** Vorherige signierte `app-release.apk` behalten; fehlerhaften GitHub-Release als Pre-Release/Draft zurückziehen. Bei bereits installiertem Update muss ein Hotfix mit höherem `versionCode` (`+N+1`) gebaut werden (Android erlaubt kein Downgrade ohne Deinstallation).
- **Google Play:** Release im Play-Console-Track anhalten und korrigiertes AAB mit höherem `versionCode` hochladen.
- **iOS (TestFlight / App Store):** Fehlerhaften Build in TestFlight ablaufen lassen („Expire Build“) bzw. App-Store-Einreichung zurückziehen; Hotfix mit erhöhter Build-Nummer über neuen Tag `vX.Y.(Z+1)` bauen.
