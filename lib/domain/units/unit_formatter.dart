import '../dive/dive.dart';

/// „Einheiten“ in the settings (ui-spec §3, ADR 0010).
enum UnitSystem { metric, imperial }

/// What a number measures, for [UnitFormatter.fromSi] and [toSi]. The tank
/// size stays in litres until T77.
enum Quantity { depth, temperature, pressure, weight }

/// The unit system to suggest at the first start for the phone's region
/// (ui-spec §5.1, T76.3).
UnitSystem unitSystemForRegion(String? countryCode) =>
    throw UnimplementedError('T76.3');

/// Turns SI values into display text (ui-spec §3). Decimal separator and
/// gas name come from the app language (ADR 0009), German by default.
class UnitFormatter {
  const UnitFormatter.metric({
    this.decimalSeparator = ',',
    this.airName = 'Luft',
  }) : system = UnitSystem.metric;

  const UnitFormatter.imperial({
    this.decimalSeparator = ',',
    this.airName = 'Luft',
  }) : system = UnitSystem.imperial;

  final UnitSystem system;

  /// `,` or `.`, from the app language (ADR 0009).
  final String decimalSeparator;

  /// `Luft`, `Air`, `Aire` (ADR 0009).
  final String airName;

  /// `18,4 m`
  String depth(double metres) => '${fixed(metres, 1)} m';

  /// Number and unit of [depth] apart, for different text sizes.
  ({String value, String unit}) depthParts(double metres) =>
      throw UnimplementedError('T76.1');

  /// `21,4 °C`, `70.5 °F`: one decimal, for the value panel.
  String temperatureFine(double celsius) => throw UnimplementedError('T76.1');

  /// `200 → 60 bar`, `2901 → 870 psi`
  String pressureRange(double startBar, double endBar) =>
      throw UnimplementedError('T76.1');

  /// Ambient pressure: `2,8 bar`, `2.8 ata`
  String ambient(double bar) => throw UnimplementedError('T76.1');

  /// Gas used so far: `1.696 l`, `24.6 cuft`
  String usedGas(double litres) => throw UnimplementedError('T76.1');

  /// Lead: `6 kg`, `6,5 kg`, `13.2 lb`
  String weight(double kg) => throw UnimplementedError('T76.1');

  /// The stored SI [value] as a number in the units shown.
  double fromSi(Quantity quantity, double value) =>
      throw UnimplementedError('T76.1');

  /// The number [value] in the units shown as the SI value to store.
  double toSi(Quantity quantity, double value) =>
      throw UnimplementedError('T76.1');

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
