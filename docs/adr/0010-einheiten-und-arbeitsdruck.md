# ADR 0010: Imperiale Einheiten und Arbeitsdruck der Flasche

- Status: **angenommen** (2026-12-17)
- Datum: 2026-12-17
- Bezug: ADR 0004 (Datenmodell, SI), ADR 0009 (Sprachen), `ui-spec.md` §3, §5.1, §5.4, §5.11, §6, T76, T77

## Kontext
Die App gibt es seit Version 1.1 auf Englisch und in allen Ländern. Sie zeigt aber nur metrische Werte.
Taucher in den USA rechnen in Fuß, psi, °F und cu ft und kennen ihre Flaschengröße meist nicht in Litern.

## Entscheidung (mit dem Nutzer, 2026-12-17)
- **Ein Schalter:** „Metrisch“ oder „Imperial“. Einzeln umstellbare Einheiten gibt es vorerst nicht.
- **Gespeichert wird weiter nur in SI.** Umgerechnet wird bei Anzeige und Eingabe, an einer Stelle (`UnitFormatter`).
  Umschalten ändert keinen gespeicherten Wert, und ein unverändertes Formularfeld behält den genauen Wert.
- **Vorgabe:** Neue Nutzer wählen beim ersten Start, vorausgewählt nach der Region des Geräts (US, LR, MM → Imperial,
  sonst Metrisch). Ohne gespeicherte Einstellung gilt metrisch, also auch für alle bisherigen Nutzer. Grund: Ein Handy in
  der Schweiz mit der Sprache „English (United States)“ meldet sich ebenfalls als US. Die Region ist deshalb nur ein
  sichtbarer Vorschlag.
- Die Wahl steht in `app_meta` (Schlüssel `unit_system`: `metric`, `imperial`), kein neues Schema. Sie kommt mit in die Sicherung.
- **Umrechnung:** 1 ft = 0,3048 m · 1 psi = 0,0689475729 bar · 1 cu ft = 28,316846592 l · 1 lb = 0,45359237 kg ·
  1 ata = 1,01325 bar.
- **Flaschengröße (T77):** Liter meint das Innenvolumen, cu ft die Luftmenge beim Arbeitsdruck. Umrechnen geht nur mit dem
  Arbeitsdruck: Liter = cu ft × 28,316846592 ÷ Arbeitsdruck in bar (ideales Gas). Dafür bekommt `dive_tanks` die Spalte
  **`working_pressure_bar`** (real, optional), **Schema v5** (bis 2026-12-17: v4, das bekommen jetzt die Tauchpartner, ADR 0011), Migration: nur diese Spalte hinzufügen, mit Test aus einer
  echten v4-Datei. Fehlt der Arbeitsdruck, zeigt die App die Größe auch bei Imperial in Litern und rät nichts.

## Verworfen
- **Automatisch nach Region umstellen:** Wer schon ein Logbuch hat, sähe nach dem Update plötzlich andere Zahlen.
- **In den Einheiten der Eingabe speichern:** widerspricht ADR 0004, und jede Auswertung müsste umrechnen.
- **Arbeitsdruck von 3000 psi annehmen:** Bei Stahlflaschen (z. B. 2400 oder 3442 psi) wäre die Größe falsch, ohne dass man es sieht.

## Folgen
- Einheiten dürfen nicht mehr fest im Code stehen. Alle Texte mit Einheit gibt es in beiden Systemen und drei Sprachen.
- Ein offenes Formular behält das System, mit dem es geöffnet wurde. Sonst würden aus „18,4“ m beim Speichern 18,4 ft.
- T76 bleibt beim Schema v3. Ab T77 lehnen ältere App-Versionen neue Sicherungen ab, wie bei jeder Schemaänderung (T11.4).
- Diagnose-Protokoll und technischer Teil der Feedback-Mail bleiben metrisch.
