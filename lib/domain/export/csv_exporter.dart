import '../dive/dive.dart';
import '../metrics/sac_calculator.dart';
import '../units/unit_formatter.dart';

/// Exports [dives] to RFC 4180 CSV with a UTF-8 BOM (so Excel detects UTF-8
/// automatically) and formula-injection protection on free-text cells.
String exportDivesToCsv(
  List<Dive> dives, {
  UnitSystem units = UnitSystem.metric,
  Map<String, List<String>> equipmentByDive = const {},
}) {
  final ordered = [...dives]
    ..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      return byStart != 0 ? byStart : (a.number ?? 0).compareTo(b.number ?? 0);
    });
  final imperial = units == UnitSystem.imperial;

  final buf = StringBuffer('\uFEFF');
  buf.writeln(
    [
      'Number',
      'Date',
      'Time',
      'Site',
      'Latitude',
      'Longitude',
      'Duration (min)',
      imperial ? 'Max Depth (ft)' : 'Max Depth (m)',
      imperial ? 'Avg Depth (ft)' : 'Avg Depth (m)',
      imperial ? 'Min Temp (F)' : 'Min Temp (C)',
      imperial ? 'Max Temp (F)' : 'Max Temp (C)',
      'Water',
      imperial ? 'Weight (lb)' : 'Weight (kg)',
      'Visibility',
      'Current',
      'Kinds',
      'Tank Volume (L)',
      imperial ? 'Start Pressure (psi)' : 'Start Pressure (bar)',
      imperial ? 'End Pressure (psi)' : 'End Pressure (bar)',
      'O2 (%)',
      'He (%)',
      'SAC (L/min)',
      'Rating',
      'Partners',
      'Equipment',
      'Notes',
    ].map(_cell).join(','),
  );

  const sacCalculator = SacCalculator();
  for (final d in ordered) {
    final tank = d.tanks.isEmpty ? null : d.tanks.first;
    final sac = sacCalculator.average(d).litresPerMinute;
    final partners = [for (final p in d.partners ?? const []) p.name]
        .join('; ');
    final equipment = d.id == null
        ? ''
        : (equipmentByDive[d.id!] ?? const <String>[]).join('; ');
    final kinds = [for (final k in d.kinds) k.name].join('; ');

    buf.writeln(
      [
        _num(d.number),
        _date(d.start),
        _time(d.start),
        _safeText(d.siteName),
        _fixed(d.siteLat, 6),
        _fixed(d.siteLon, 6),
        _fixed(d.durationS / 60.0, 1),
        _fixed(imperial ? d.maxDepthM * 3.280839895 : d.maxDepthM, 1),
        _fixed(
          d.avgDepthM == null
              ? null
              : (imperial ? d.avgDepthM! * 3.280839895 : d.avgDepthM!),
          1,
        ),
        _fixed(
          d.minTemperatureC == null
              ? null
              : (imperial
                    ? d.minTemperatureC! * 9 / 5 + 32
                    : d.minTemperatureC!),
          1,
        ),
        _fixed(
          d.maxTemperatureC == null
              ? null
              : (imperial
                    ? d.maxTemperatureC! * 9 / 5 + 32
                    : d.maxTemperatureC!),
          1,
        ),
        _safeText(d.waterType?.name),
        _fixed(
          d.weightKg == null
              ? null
              : (imperial ? d.weightKg! * 2.2046226218 : d.weightKg!),
          1,
        ),
        _safeText(d.visibility?.name),
        _safeText(d.current?.name),
        _safeText(kinds),
        _fixed(tank?.volumeL, 1),
        _fixed(
          tank?.startPressureBar == null
              ? null
              : (imperial
                    ? tank!.startPressureBar! * 14.503773773
                    : tank!.startPressureBar!),
          0,
        ),
        _fixed(
          tank?.endPressureBar == null
              ? null
              : (imperial
                    ? tank!.endPressureBar! * 14.503773773
                    : tank!.endPressureBar!),
          0,
        ),
        _fixed(tank?.gas == null ? null : tank!.gas!.o2 * 100, 1),
        _fixed(tank?.gas == null ? null : tank!.gas!.he * 100, 1),
        _fixed(sac, 1),
        _num(d.rating),
        _safeText(partners),
        _safeText(equipment),
        _safeText(d.notes),
      ].map(_cell).join(','),
    );
  }

  return buf.toString();
}

String _date(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

String _time(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:'
    '${t.minute.toString().padLeft(2, '0')}';

String _num(int? v) => v == null ? '' : '$v';

String _fixed(double? v, int digits) =>
    v == null || !v.isFinite ? '' : v.toStringAsFixed(digits);

/// Guards spreadsheet apps against formula injection on user-entered text.
String _safeText(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final first = raw.codeUnitAt(0);
  if (first == 0x3D || // =
      first == 0x2B || // +
      first == 0x2D || // -
      first == 0x40 || // @
      first == 0x09 || // \t
      first == 0x0D) {
    return "'$raw";
  }
  return raw;
}

String _cell(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
