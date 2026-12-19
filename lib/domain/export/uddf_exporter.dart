import '../certification/certification.dart';
import '../dive/dive.dart';
import '../dive/diver.dart';
import '../equipment/equipment.dart';
import '../partner/partner.dart';

/// Exports the logbook as a UDDF 3.2.1 XML document (SI units: m, s, K, Pa, m³)
/// compatible with Subsurface, Submersion, MacDive and other open dive tools.
String exportDivesToUddf({
  required Diver diver,
  required List<Dive> dives,
  List<Equipment> equipment = const [],
  List<Certification> certifications = const [],
  Map<String, List<String>> equipmentIdsByDive = const {},
  required String appVersion,
  required DateTime generatedAt,
}) {
  final ordered = [...dives]
    ..sort((a, b) {
      final byStart = a.start.compareTo(b.start);
      return byStart != 0 ? byStart : (a.number ?? 0).compareTo(b.number ?? 0);
    });

  // Collect unique sites, buddies, and gas mixes for cross-references.
  final siteIds = <String, String>{};
  final siteEntries = <({String id, String name, double? lat, double? lon})>[];
  String? siteRefFor(Dive d) {
    final name = d.siteName?.trim();
    if (name == null || name.isEmpty) return null;
    final key =
        '${name.toLowerCase()}|${d.siteLat?.toStringAsFixed(5) ?? ''}|${d.siteLon?.toStringAsFixed(5) ?? ''}';
    return siteIds.putIfAbsent(key, () {
      final id = 'site_${siteIds.length + 1}';
      siteEntries.add((id: id, name: name, lat: d.siteLat, lon: d.siteLon));
      return id;
    });
  }

  final buddyIds = <String, String>{};
  final buddyEntries = <({String id, String name})>[];
  String buddyRefFor(Partner p) {
    final key = Partner.nameKey(p.name);
    return buddyIds.putIfAbsent(key, () {
      final id = 'buddy_${buddyIds.length + 1}';
      buddyEntries.add((id: id, name: p.name.trim()));
      return id;
    });
  }

  final mixIds = <String, String>{};
  final mixEntries = <({String id, double o2, double he})>[];
  String mixRefFor(GasMix gas) {
    final o2 = gas.o2.clamp(0.0, 1.0);
    final he = gas.he.clamp(0.0, 1.0 - o2);
    final key = '${o2.toStringAsFixed(3)}_${he.toStringAsFixed(3)}';
    return mixIds.putIfAbsent(key, () {
      final id = 'mix_${mixIds.length + 1}';
      mixEntries.add((id: id, o2: o2, he: he));
      return id;
    });
  }

  // Pre-scan all dives so definitions appear before profiledata.
  for (final d in ordered) {
    siteRefFor(d);
    for (final p in d.partners ?? const <Partner>[]) {
      buddyRefFor(p);
    }
    for (final t in d.tanks) {
      if (t.gas case final g?) mixRefFor(g);
    }
  }

  final xml = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<uddf version="3.2.1">')
    ..writeln('  <generator>')
    ..writeln('    <name>DiveDown</name>')
    ..writeln('    <manufacturer id="divedown">')
    ..writeln('      <name>DiveDown</name>')
    ..writeln('    </manufacturer>')
    ..writeln('    <version>${_esc(appVersion)}</version>')
    ..writeln('    <datetime>${_isoUtc(generatedAt)}</datetime>')
    ..writeln('  </generator>')
    ..writeln('  <diver>')
    ..writeln('    <owner id="diver_owner">')
    ..writeln('      <personal>')
    ..writeln('        <firstname>${_esc(diver.name)}</firstname>')
    ..writeln('      </personal>');

  if (equipment.isNotEmpty) {
    xml.writeln('      <equipment>');
    for (final e in equipment) {
      final id = 'eq_${_safeId(e.id ?? e.name)}';
      xml
        ..writeln('        <variouspieces id="$id">')
        ..writeln('          <name>${_esc(e.name)}</name>')
        ..writeln(
          '          <notes><para>${_esc(e.notes ?? e.kind.name)}</para></notes>',
        )
        ..writeln('        </variouspieces>');
    }
    xml.writeln('      </equipment>');
  }

  if (certifications.isNotEmpty) {
    xml.writeln('      <education>');
    for (final c in certifications) {
      xml
        ..writeln('        <certification>')
        ..writeln('          <level>${_esc(c.name)}</level>')
        ..writeln(
          '          <organization>${_esc(c.organization)}</organization>',
        );
      if (c.issuedOn case final issued?) {
        xml.writeln(
          '          <issuedate><datetime>${_isoDate(issued)}</datetime></issuedate>',
        );
      }
      if (c.number case final num?) {
        xml.writeln('          <notes><para>#${_esc(num)}</para></notes>');
      }
      xml.writeln('        </certification>');
    }
    xml.writeln('      </education>');
  }

  xml.writeln('    </owner>');

  for (final b in buddyEntries) {
    xml
      ..writeln('    <buddy id="${b.id}">')
      ..writeln('      <personal>')
      ..writeln('        <firstname>${_esc(b.name)}</firstname>')
      ..writeln('      </personal>')
      ..writeln('    </buddy>');
  }
  xml.writeln('  </diver>');

  if (siteEntries.isNotEmpty) {
    xml.writeln('  <divesite>');
    for (final s in siteEntries) {
      xml
        ..writeln('    <site id="${s.id}">')
        ..writeln('      <name>${_esc(s.name)}</name>');
      if (s.lat != null && s.lon != null) {
        xml
          ..writeln('      <geography>')
          ..writeln('        <latitude>${s.lat!.toStringAsFixed(6)}</latitude>')
          ..writeln(
            '        <longitude>${s.lon!.toStringAsFixed(6)}</longitude>',
          )
          ..writeln('      </geography>');
      }
      xml.writeln('    </site>');
    }
    xml.writeln('  </divesite>');
  }

  if (mixEntries.isNotEmpty) {
    xml.writeln('  <gasdefinitions>');
    for (final m in mixEntries) {
      final o2Frac = m.o2.clamp(0.0, 1.0);
      final heFrac = m.he.clamp(0.0, 1.0 - o2Frac);
      final n2Frac = (1.0 - o2Frac - heFrac).clamp(0.0, 1.0);
      xml
        ..writeln('    <mix id="${m.id}">')
        ..writeln('      <name>${_esc(_mixName(o2Frac, heFrac))}</name>')
        ..writeln('      <o2>${o2Frac.toStringAsFixed(3)}</o2>')
        ..writeln('      <n2>${n2Frac.toStringAsFixed(3)}</n2>')
        ..writeln('      <he>${heFrac.toStringAsFixed(3)}</he>')
        ..writeln('    </mix>');
    }
    xml.writeln('  </gasdefinitions>');
  }

  xml
    ..writeln('  <profiledata>')
    ..writeln('    <repetitiongroup id="rg_1">');

  for (var i = 0; i < ordered.length; i++) {
    final d = ordered[i];
    final diveId = 'dive_${i + 1}';
    final siteRef = siteRefFor(d);
    xml
      ..writeln('      <dive id="$diveId">')
      ..writeln('        <informationbeforedive>');
    if (d.number case final n?) {
      xml.writeln('          <divenumber>$n</divenumber>');
    }
    xml.writeln('          <datetime>${_isoDiveStart(d)}</datetime>');
    if (siteRef != null) {
      xml.writeln('          <link ref="$siteRef"/>');
    }
    for (final p in d.partners ?? const <Partner>[]) {
      xml.writeln('          <link ref="${buddyRefFor(p)}"/>');
    }
    xml.writeln('        </informationbeforedive>');

    for (final t in d.tanks) {
      xml.writeln('        <tankdata>');
      if (t.gas case final g?) {
        xml.writeln('          <link ref="${mixRefFor(g)}"/>');
      }
      if (t.volumeL case final v?) {
        xml.writeln(
          '          <tankvolume>${(v / 1000.0).toStringAsFixed(4)}</tankvolume>',
        );
      }
      if (t.startPressureBar case final p?) {
        xml.writeln(
          '          <tankpressurebegin>${(p * 100000.0).round()}</tankpressurebegin>',
        );
      }
      if (t.endPressureBar case final p?) {
        xml.writeln(
          '          <tankpressureend>${(p * 100000.0).round()}</tankpressureend>',
        );
      }
      xml.writeln('        </tankdata>');
    }

    if (d.samples.isNotEmpty) {
      xml.writeln('        <samples>');
      for (final s in d.samples) {
        xml
          ..writeln('          <waypoint>')
          ..writeln('            <divetime>${s.timeS}</divetime>')
          ..writeln(
            '            <depth>${s.depthM.toStringAsFixed(2)}</depth>',
          );
        if (s.temperatureC case final temp?) {
          xml.writeln(
            '            <temperature>${(temp + 273.15).toStringAsFixed(2)}</temperature>',
          );
        }
        if (s.pressures.isNotEmpty) {
          xml.writeln(
            '            <tankpressure>${(s.pressures.first.pressureBar * 100000.0).round()}</tankpressure>',
          );
        }
        if (s.heartRate case final hr?) {
          xml.writeln('            <heartrate>$hr</heartrate>');
        }
        if (s.ndlS case final ndl?) {
          xml.writeln('            <nodecotime>$ndl</nodecotime>');
        }
        xml.writeln('          </waypoint>');
      }
      xml.writeln('        </samples>');
    }

    xml
      ..writeln('        <informationafterdive>')
      ..writeln(
        '          <greatestdepth>${d.maxDepthM.toStringAsFixed(2)}</greatestdepth>',
      );
    if (d.avgDepthM case final avg?) {
      xml.writeln(
        '          <averagedepth>${avg.toStringAsFixed(2)}</averagedepth>',
      );
    }
    xml.writeln('          <diveduration>${d.durationS}</diveduration>');
    if (d.minTemperatureC case final minT?) {
      xml.writeln(
        '          <lowesttemperature>${(minT + 273.15).toStringAsFixed(2)}</lowesttemperature>',
      );
    }
    if (d.maxTemperatureC case final maxT?) {
      xml.writeln(
        '          <highesttemperature>${(maxT + 273.15).toStringAsFixed(2)}</highesttemperature>',
      );
    }
    if (d.rating case final r?) {
      xml
        ..writeln('          <rating>')
        ..writeln('            <ratingvalue>${r * 2}</ratingvalue>')
        ..writeln('          </rating>');
    }
    final diveEq = d.id == null
        ? const <String>[]
        : (equipmentIdsByDive[d.id!] ?? const <String>[]);
    if (diveEq.isNotEmpty) {
      xml.writeln('          <equipmentused>');
      for (final eqId in diveEq) {
        xml.writeln('            <link ref="eq_${_safeId(eqId)}"/>');
      }
      xml.writeln('          </equipmentused>');
    }
    if (d.notes case final notes?) {
      xml
        ..writeln('          <notes>')
        ..writeln('            <para>${_esc(notes)}</para>')
        ..writeln('          </notes>');
    }
    xml
      ..writeln('        </informationafterdive>')
      ..writeln('      </dive>');
  }

  xml
    ..writeln('    </repetitiongroup>')
    ..writeln('  </profiledata>')
    ..writeln('</uddf>');

  return xml.toString();
}

String _mixName(double o2Frac, double heFrac) {
  final o2Pct = (o2Frac * 100).round();
  final hePct = (heFrac * 100).round();
  if (hePct > 0) return 'TX$o2Pct/$hePct';
  if ((o2Pct - 21).abs() == 0) return 'Air';
  return 'EAN$o2Pct';
}

String _isoDate(DateTime t) =>
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}';

String _isoUtc(DateTime t) {
  final u = t.toUtc();
  return '${_isoDate(u)}T'
      '${u.hour.toString().padLeft(2, '0')}:'
      '${u.minute.toString().padLeft(2, '0')}:'
      '${u.second.toString().padLeft(2, '0')}Z';
}

String _isoDiveStart(Dive d) {
  final t = d.start;
  final base =
      '${_isoDate(t)}T'
      '${t.hour.toString().padLeft(2, '0')}:'
      '${t.minute.toString().padLeft(2, '0')}:'
      '${t.second.toString().padLeft(2, '0')}';
  final offset = d.utcOffsetS;
  if (offset == null) return base;
  final sign = offset >= 0 ? '+' : '-';
  final absMin = offset.abs() ~/ 60;
  final hh = (absMin ~/ 60).toString().padLeft(2, '0');
  final mm = (absMin % 60).toString().padLeft(2, '0');
  return '$base$sign$hh:$mm';
}

String _safeId(String raw) => raw.replaceAll(RegExp('[^A-Za-z0-9_-]'), '_');

/// Escapes XML entities and strips XML 1.0 illegal control characters.
String _esc(String raw) {
  final out = StringBuffer();
  for (final r in raw.runes) {
    final valid =
        r == 0x09 ||
        r == 0x0A ||
        r == 0x0D ||
        (r >= 0x20 && r <= 0xD7FF) ||
        (r >= 0xE000 && r <= 0xFFFD) ||
        (r >= 0x10000 && r <= 0x10FFFF);
    if (!valid) continue;
    switch (r) {
      case 0x26:
        out.write('&amp;');
      case 0x3C:
        out.write('&lt;');
      case 0x3E:
        out.write('&gt;');
      case 0x22:
        out.write('&quot;');
      case 0x27:
        out.write('&apos;');
      default:
        out.writeCharCode(r);
    }
  }
  return out.toString();
}
