# Drittanbieter-Code und -Daten

Liste aller übernommenen Teile (ADR 0001). Jede übernommene Datei trägt zusätzlich einen Herkunftskopf.

| Teil | Herkunft | Stand | Lizenz | Ziel in DiveDown |
|---|---|---|---|---|
| Tauchplatz-Katalog (gefiltert, 5.401 Plätze) | Submersion `assets/data/site_catalogue.json`, Commit `e78a87cb` (Katalog vom 2026-11-17), nur Quellen OSM, Wikidata, curated, research | 2026-11-18 | ODbL-1.0 (OSM, Submersion) / CC0-1.0 (Wikidata) | `assets/data/dive_sites.json.gz`, erzeugt mit `tool/build_site_catalogue.py` |
| `libdivecomputer_plugin` (ohne `linux/`, `windows/` und die reinen macOS-Teile) | Submersion `packages/libdivecomputer_plugin`, Commit `e78a87cb` | 2026-11-20 | GPL-3.0 | `packages/libdivecomputer_plugin/` |
| libdivecomputer (Git-Submodul, fest auf Commit gepinnt) | Eigener Fork [`wessleph/libdivecomputer`](https://github.com/wessleph/libdivecomputer), Commit `3ab1693` (= `submersion-app/libdivecomputer`, Branch `submersion-patches`, `86a60df`, mit den Patches aus `patches/`; dazu seit T81 der Treiber für Suunto Ocean/Nautic aus dem offenen [PR #73](https://github.com/libdivecomputer/libdivecomputer/pull/73), Stand `6635415`, drei angepasste Commits aus `deepsealabs/libdivecomputer` und ein eigener; diese liegen nur als Commits im Fork, nicht in `patches/`) | 2026-12-23 | LGPL-2.1+ | `packages/libdivecomputer_plugin/third_party/libdivecomputer` |
| heatshrink, nur der Entpacker (Scott Vokes) | mit PR #73 in libdivecomputer eingebettet, `src/heatshrink/` | 2026-12-23 | ISC (in der App unter „Open-Source-Lizenzen“) | `packages/libdivecomputer_plugin/third_party/libdivecomputer/src/heatshrink/` |
| usb-serial-for-android v3.9.0 (`e1018ab`) | über Submersion eingebettet, unverändert, siehe `packages/libdivecomputer_plugin/android/third_party/usb-serial-for-android/VENDORED.md` | 2026-11-20 | MIT | `packages/libdivecomputer_plugin/android/src/main/java/com/hoho/android/usbserial/` |
| FIT-Extraktoren (`fit_constants`, `fit_message_access`, `fit_profile_extractor`, `fit_gas_extractor`, `fit_tank_extractor`, `fit_time_resolver`) und der Ablauf von `FitParserService` | Submersion `lib/features/dive_import/data/services/fit/…`, Commit `e78a87cb` | 2026-11-20 | GPL-3.0 | `lib/data/import/fit/` |
| FIT-Test-Fixture `005_oc-trimix-two-deco-gases.fit` und der Test-Helfer `test/support/fit_builder.dart` | Submersion `test/dives/…`, `test/features/dive_import/data/services/fit_parser_service_test.dart`, Commit `e78a87cb` | 2026-11-20 | GPL-3.0 | `test/fixtures/fit/`, `test/support/` |
| Ablauf des HealthKit-Imports (tiefster Wert je Sekunde, Temperatur und Puls zum nächsten Tiefenpunkt bis 30 s, Uhrzeit statt Zeitpunkt), neu geschrieben für DiveDowns Modell; der Swift-Kanal ist eigener Code | Submersion `lib/features/dive_import/data/services/healthkit_service.dart`, Commit `4e638982` | 2026-11-26 | GPL-3.0 | `lib/data/import/health/health_dive_mapper.dart` |
| Schrift Manrope (Medium, SemiBold, Bold, ExtraBold), unverändert | [`googlefonts/manrope`](https://github.com/googlefonts/manrope), Commit `468c0db`, `fonts/ttf/` | 2026-11-22 | OFL-1.1 (`assets/fonts/OFL.txt`, in der App unter „Open-Source-Lizenzen“) | `assets/fonts/` |

**Verteilung über Apple (ADR 0008):** Für die übernommenen Submersion-Teile gibt es **keine** Zusatzerlaubnis für App Store und TestFlight. Der Projektinhaber verteilt sie dort bewusst ohne (Entscheidung vom 2026-11-29); die Zusatzerlaubnis in `LICENSE` gilt nur für den eigenen Code.

Ohne Herkunftskopf bleiben nur Dateien, in die kein Kommentar passt oder die unverändert eingebettet sind: Binär-Fixtures (`*.bin`), die libdivecomputer-Patches (`patches/*.patch`, ein Kopf würde `git am` stören), die Symlinks unter `ios/Classes/` und die usb-serial-Quellen.
