import '../dive/dive.dart';

/// „Einheiten“ in the settings (ui-spec §3, ADR 0010).
enum UnitSystem { metric, imperial }

/// What a number measures, for [UnitFormatter.fromSi] and [toSi]. The tank
/// size needs its working pressure, see [UnitFormatter.volume].
enum Quantity { depth, temperature, pressure, weight }

// Conversion factors (ADR 0010).
const _metresPerFoot = 0.3048;
const _barPerPsi = 0.0689475729;
const _barPerAta = 1.01325;
const _litresPerCubicFoot = 28.316846592;
const _kgPerPound = 0.45359237;

/// The unit system to suggest at the first start for the phone's region
/// (ui-spec §5.1, T76.3).
UnitSystem unitSystemForRegion(String? countryCode) =>
    const {'US', 'LR', 'MM'}.contains(countryCode)
    ? UnitSystem.imperial
    : UnitSystem.metric;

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

  bool get _imperial => system == UnitSystem.imperial;

  /// `m` or `ft`.
  String get depthUnit => _imperial ? 'ft' : 'm';

  /// `l/min` or `cuft/min`.
  String get sacUnit => _imperial ? 'cuft/min' : 'l/min';

  /// `18,4 m`, `60 ft`
  String depth(double metres) {
    final (:value, :unit) = depthParts(metres);
    return '$value $unit';
  }

  /// Number and unit of [depth] apart, for different text sizes.
  ({String value, String unit}) depthParts(double metres) => (
    value: _imperial
        ? '${fromSi(Quantity.depth, metres).round()}'
        : fixed(metres, 1),
    unit: depthUnit,
  );

  /// `21,4 °C`, `70.5 °F`: one decimal, for the value panel.
  String temperatureFine(double celsius) =>
      '${fixed(fromSi(Quantity.temperature, celsius), 1)} $_temperatureUnit';

  String get _temperatureUnit => _imperial ? '°F' : '°C';

  /// `200 → 60 bar`, `2901 → 870 psi`
  String pressureRange(double startBar, double endBar) =>
      '${fromSi(Quantity.pressure, startBar).round()} → ${pressure(endBar)}';

  /// Ambient pressure: `2,8 bar`, `2.8 ata`
  String ambient(double bar) =>
      _imperial ? '${fixed(bar / _barPerAta, 1)} ata' : '${fixed(bar, 1)} bar';

  /// Gas used so far: `1.696 l`, `24.6 cuft`
  String usedGas(double litres) {
    if (_imperial) return '${fixed(litres / _litresPerCubicFoot, 1)} cuft';
    final group = decimalSeparator == ',' ? '.' : ',';
    final digits = '${litres.round()}'.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]}$group',
    );
    return '$digits l';
  }

  /// Lead: `6 kg`, `6,5 kg`, `13.2 lb`
  String weight(double kg) =>
      '${trim(fromSi(Quantity.weight, kg), 1)} ${_imperial ? 'lb' : 'kg'}';

  /// The stored SI [value] as a number in the units shown.
  double fromSi(Quantity quantity, double value) => _imperial
      ? switch (quantity) {
          Quantity.depth => value / _metresPerFoot,
          Quantity.temperature => value * 9 / 5 + 32,
          Quantity.pressure => value / _barPerPsi,
          Quantity.weight => value / _kgPerPound,
        }
      : value;

  /// The number [value] in the units shown as the SI value to store.
  double toSi(Quantity quantity, double value) => _imperial
      ? switch (quantity) {
          Quantity.depth => value * _metresPerFoot,
          Quantity.temperature => (value - 32) * 5 / 9,
          Quantity.pressure => value * _barPerPsi,
          Quantity.weight => value * _kgPerPound,
        }
      : value;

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

  /// `21 °C`, `70 °F`
  String temperature(double celsius) =>
      '${fromSi(Quantity.temperature, celsius).round()} $_temperatureUnit';

  /// `200 bar`, `2901 psi`
  String pressure(double bar) =>
      '${fromSi(Quantity.pressure, bar).round()} ${_imperial ? 'psi' : 'bar'}';

  /// Litres of a tank that holds [cubicFeet] at [workingPressureBar].
  static double litresFromCubicFeet(
    double cubicFeet,
    double workingPressureBar,
  ) => cubicFeet * _litresPerCubicFoot / workingPressureBar;

  /// Air in cubic feet that a tank of [litres] holds at [workingPressureBar].
  static double cubicFeetFromLitres(double litres, double workingPressureBar) =>
      litres * workingPressureBar / _litresPerCubicFoot;

  /// Tank size: `12 l`; `80 cuft` when the working pressure is known.
  String volume(double litres, {double? workingPressureBar}) =>
      _imperial && workingPressureBar != null
      ? '${trim(cubicFeetFromLitres(litres, workingPressureBar), 1)} cuft'
      : '${trim(litres, 1)} l';

  /// `18,0 l/min`, `0.62 cuft/min`
  String sac(double litresPerMinute) => _imperial
      ? '${fixed(litresPerMinute / _litresPerCubicFoot, 2)} $sacUnit'
      : '${fixed(litresPerMinute, 1)} $sacUnit';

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
