import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../l10n/app_localizations.dart';

/// A mapped dive location with coordinates and number of dives logged there.
class MappedDiveSite {
  const MappedDiveSite({
    required this.lat,
    required this.lon,
    required this.count,
  });

  final double lat;
  final double lon;
  final int count;
}

/// Groups dives with valid coordinates into rounded map pins (~1 km grid) so
/// repeated dives at the same site appear as one pin.
List<MappedDiveSite> mappedDiveSites(List<Dive> dives) {
  final buckets = <(int, int), ({double latSum, double lonSum, int count})>{};
  for (final d in dives) {
    final lat = d.siteLat;
    final lon = d.siteLon;
    if (lat == null ||
        lon == null ||
        !lat.isFinite ||
        !lon.isFinite ||
        lat < -90 ||
        lat > 90 ||
        lon < -180 ||
        lon > 180) {
      continue;
    }
    final key = ((lat * 100).round(), (lon * 100).round());
    final prev = buckets[key];
    buckets[key] = prev == null
        ? (latSum: lat, lonSum: lon, count: 1)
        : (
            latSum: prev.latSum + lat,
            lonSum: prev.lonSum + lon,
            count: prev.count + 1,
          );
  }
  return [
    for (final b in buckets.values)
      MappedDiveSite(
        lat: b.latSum / b.count,
        lon: b.lonSum / b.count,
        count: b.count,
      ),
  ];
}

/// Offline vector world map showing visited dive sites (v1.3).
/// Draws simplified continent silhouettes in equirectangular projection with
/// zero network access or external tile dependencies.
class WorldMapCard extends StatelessWidget {
  const WorldMapCard({super.key, required this.sites});

  final List<MappedDiveSite> sites;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final countText = l10n.statsMapCount(sites.length);

    return Semantics(
      label: '${l10n.statsWorldMap}, $countText',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 2.0,
              child: CustomPaint(
                painter: _WorldMapPainter(
                  sites: sites,
                  oceanColor: colors.surfaceTint,
                  landColor: colors.outline,
                  gridColor: colors.outline.withValues(alpha: 0.45),
                  pinColor: theme.colorScheme.primary,
                  pinRingColor: colors.surfaceRaised,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Text(
                countText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorldMapPainter extends CustomPainter {
  _WorldMapPainter({
    required this.sites,
    required this.oceanColor,
    required this.landColor,
    required this.gridColor,
    required this.pinColor,
    required this.pinRingColor,
  });

  final List<MappedDiveSite> sites;
  final Color oceanColor;
  final Color landColor;
  final Color gridColor;
  final Color pinColor;
  final Color pinRingColor;

  /// Projects (lon, lat) in degrees to canvas coordinates. Latitude is framed
  /// between 82° N and 60° S so oceans & dive regions use the full card area.
  static Offset _project(double lon, double lat, Size size) {
    final x = ((lon + 180.0) / 360.0) * size.width;
    final clampedLat = lat.clamp(-60.0, 82.0);
    final y = ((82.0 - clampedLat) / 142.0) * size.height;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = oceanColor);

    // Subtle equator and tropic reference lines.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.7;
    for (final lat in const [23.5, 0.0, -23.5]) {
      final y = _project(0, lat, size).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Simplified continent polygons (lon, lat).
    final landPaint = Paint()
      ..color = landColor
      ..style = PaintingStyle.fill;
    for (final poly in _continents) {
      final path = Path();
      for (var i = 0; i < poly.length; i++) {
        final pt = _project(poly[i].$1, poly[i].$2, size);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, landPaint);
    }

    // Dive site pins.
    final haloPaint = Paint()..color = pinColor.withValues(alpha: 0.22);
    final ringPaint = Paint()..color = pinRingColor;
    final dotPaint = Paint()..color = pinColor;
    for (final site in sites) {
      final pt = _project(site.lon, site.lat, size);
      final r = 3.2 + math.min(site.count - 1, 5) * 0.45;
      canvas.drawCircle(pt, r + 3.0, haloPaint);
      canvas.drawCircle(pt, r + 1.2, ringPaint);
      canvas.drawCircle(pt, r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_WorldMapPainter old) =>
      old.sites != sites ||
      old.oceanColor != oceanColor ||
      old.landColor != landColor ||
      old.pinColor != pinColor;
}

/// Simplified vector continent silhouettes as (longitude, latitude) rings.
const List<List<(double, double)>> _continents = [
  // North & Central America
  [
    (-168, 66),
    (-156, 71),
    (-136, 69),
    (-110, 70),
    (-90, 68),
    (-80, 62),
    (-62, 58),
    (-55, 52),
    (-66, 44),
    (-74, 40),
    (-81, 31),
    (-80, 25),
    (-83, 30),
    (-90, 29),
    (-97, 26),
    (-97, 19),
    (-88, 21),
    (-84, 10),
    (-78, 8),
    (-82, 8),
    (-87, 13),
    (-92, 15),
    (-105, 20),
    (-110, 24),
    (-117, 32),
    (-124, 42),
    (-126, 50),
    (-138, 58),
    (-152, 60),
    (-165, 60),
  ],
  // Greenland
  [(-52, 60), (-42, 60), (-22, 70), (-18, 81), (-44, 83), (-68, 76), (-54, 68)],
  // South America
  [
    (-78, 9),
    (-70, 12),
    (-60, 8),
    (-50, 1),
    (-35, -6),
    (-38, -14),
    (-41, -22),
    (-52, -33),
    (-62, -39),
    (-66, -46),
    (-68, -55),
    (-74, -52),
    (-73, -40),
    (-71, -30),
    (-71, -18),
    (-81, -5),
    (-80, 1),
  ],
  // Europe
  [
    (-9, 37),
    (-9, 43),
    (-2, 44),
    (-4, 48),
    (2, 51),
    (8, 54),
    (10, 58),
    (5, 61),
    (15, 69),
    (28, 71),
    (42, 67),
    (58, 68),
    (58, 54),
    (44, 46),
    (36, 45),
    (28, 41),
    (24, 37),
    (19, 40),
    (14, 45),
    (16, 40),
    (12, 42),
    (7, 44),
    (3, 42),
    (-5, 36),
  ],
  // Great Britain & Ireland
  [(-6, 50), (1, 51), (1, 55), (-3, 58), (-6, 57), (-5, 53)],
  // Africa
  [
    (-17, 15),
    (-13, 28),
    (-6, 36),
    (10, 37),
    (12, 33),
    (25, 32),
    (33, 31),
    (38, 22),
    (43, 12),
    (51, 11),
    (41, -2),
    (40, -15),
    (34, -25),
    (28, -33),
    (18, -34),
    (14, -22),
    (12, -12),
    (9, 4),
    (1, 6),
    (-8, 5),
    (-15, 11),
  ],
  // Madagascar
  [(44, -25), (47, -25), (50, -13), (47, -14), (44, -20)],
  // Asia
  [
    (27, 41),
    (36, 37),
    (35, 31),
    (40, 20),
    (44, 13),
    (59, 22),
    (56, 26),
    (49, 30),
    (61, 25),
    (68, 23),
    (77, 8),
    (85, 20),
    (92, 22),
    (98, 16),
    (101, 6),
    (104, 2),
    (104, 10),
    (109, 12),
    (108, 21),
    (118, 24),
    (122, 31),
    (120, 38),
    (128, 35),
    (130, 42),
    (141, 46),
    (142, 54),
    (156, 52),
    (164, 60),
    (178, 66),
    (160, 70),
    (125, 73),
    (100, 76),
    (72, 72),
    (58, 68),
    (58, 54),
    (44, 46),
    (40, 41),
  ],
  // Japan
  [(130, 31), (135, 34), (141, 38), (145, 44), (140, 42), (136, 36), (130, 33)],
  // Indonesia / SE Asia islands
  [(95, 5), (105, -6), (115, -8), (126, -8), (122, -4), (110, -4), (98, 1)],
  [(117, 6), (126, 7), (125, 18), (120, 18), (119, 11)],
  [(131, -2), (141, -3), (150, -10), (143, -9), (134, -5)],
  // Australia
  [
    (114, -22),
    (122, -18),
    (131, -12),
    (136, -12),
    (142, -11),
    (146, -18),
    (153, -27),
    (150, -37),
    (140, -38),
    (131, -32),
    (115, -34),
    (113, -27),
  ],
  // New Zealand
  [(167, -46), (172, -44), (178, -37), (174, -35), (172, -41), (167, -44)],
];
