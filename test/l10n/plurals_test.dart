// T49.1: German singular and plural (review W17).
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('de'));

  test('T49.1 one and many', () {
    expect(l10n.diagnosticsMore(1), '… 1 weitere Zeile');
    expect(l10n.diagnosticsMore(3), '… 3 weitere Zeilen');
    expect(
      l10n.restoreSummary('20.12.2026', 1),
      'Sicherung vom 20.12.2026 · 1 Tauchgang',
    );
    expect(
      l10n.restoreSummary('20.12.2026', 128),
      'Sicherung vom 20.12.2026 · 128 Tauchgänge',
    );
    expect(l10n.settingsRenumbered(1), '1 Tauchgang neu nummeriert');
    expect(l10n.settingsRenumbered(4), '4 Tauchgänge neu nummeriert');
    expect(l10n.durationSpoken(1), '1 Minute');
    expect(l10n.durationSpoken(47), '47 Minuten');
  });
}
