import '../dive/dive.dart';

/// Turns SI values into display text (ui-spec §3). Decimal separator and
/// gas name come from the app language (ADR 0009), German by default.
/// Only metric for now; imperial comes with the settings screen.
class UnitFormatter {
  const UnitFormatter.metric({
    this.decimalSeparator = ',',
    this.airName = 'Luft',
  });

  /// `,` or `.`, from the app language (ADR 0009).
  final String decimalSeparator;

  /// `Luft`, `Air`, `Aire` (ADR 0009).
  final String airName;

  /// `18,4 m`
  String depth(double metres) => '${fixed(metres, 1)} m';

  /// `47 min`, rounded to whole minutes.
  String duration(int seconds) => '${(seconds / 60).round()} min';

  /// Time under water in the logbook header (ui-spec §5.2): „61 h“ from
  /// 10 h on, below that „7 h 40 min“ or „40 min“.
  String underwater(int seconds) {
    final minutes = (seconds / 60).round();
    if (minutes >= 600) return '${(minutes / 60).round()} h';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  /// `21 °C`
  String temperature(double celsius) => '${celsius.round()} °C';

  /// `200 bar`
  String pressure(double bar) => '${bar.round()} bar';

  /// `12 l`
  String volume(double litres) => '${trim(litres, 1)} l';

  /// `18,0 l/min`
  String sac(double litresPerMinute) => '${fixed(litresPerMinute, 1)} l/min';

  /// `Luft`, `EAN32`, `Tx 21/35`
  String gas(GasMix gas) {
    final o2 = (gas.o2 * 100).round();
    final he = (gas.he * 100).round();
    if (he > 0) return 'Tx $o2/$he';
    if (o2 == 21) return airName;
    return 'EAN$o2';
  }

  /// Number without unit for form fields: up to [decimals] places, no
  /// trailing zeros, with [decimalSeparator] (`18,4`, `18.4`, `12`).
  static String trimmed(
    double value,
    int decimals, {
    String decimalSeparator = ',',
  }) {
    var s = value.toStringAsFixed(decimals);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s.replaceAll('.', decimalSeparator);
  }

  /// [value] with [decimals] places and the app's separator: `21,4`.
  String fixed(double value, int decimals) =>
      value.toStringAsFixed(decimals).replaceAll('.', decimalSeparator);

  /// [trimmed] with the app's separator.
  String trim(double value, int decimals) =>
      trimmed(value, decimals, decimalSeparator: decimalSeparator);
}
