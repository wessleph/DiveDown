import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/metrics/logbook_stats.dart';
import '../../l10n/app_localizations.dart';
import '../common/icon_badge.dart';
import '../common/tab_app_bar.dart';
import '../common/load_error_card.dart';
import '../settings/partner_texts.dart';
import 'dive_detail_screen.dart';
import 'world_map_card.dart';
import '../common/app_formats.dart';

/// „Statistik“ (ui-spec §5.15, T39): computed from the dives on the device
/// each time it opens, nothing stored.
class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  static const path = '/statistics';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final dives = ref.watch(statisticsDivesProvider);
    final countries = ref.watch(visitedCountriesProvider).value;
    final partners = ref.watch(partnerRankingProvider).value ?? const [];
    final stats = dives.value == null ? null : logbookStats(dives.value!);
    final mapSites = dives.value == null
        ? const <MappedDiveSite>[]
        : mappedDiveSites(dives.value!);

    return Scaffold(
      appBar: tabAppBar(l10n.statsTitle),
      body: switch (stats) {
        // A read error (ui-spec §4, review W2); while loading nothing, the
        // local query is quick and nothing should flicker.
        null when dives.hasError => _LoadError(
          onRetry: () => ref.invalidate(statisticsDivesProvider),
        ),
        null => const SizedBox.shrink(),
        LogbookStats(isEmpty: true) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.statsEmpty, textAlign: TextAlign.center),
          ),
        ),
        final s => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (mapSites.isNotEmpty) ...[
              WorldMapCard(sites: mapSites),
              const SizedBox(height: 8),
            ],
            _Figures([
              ('${s.count}', l10n.logbookTileDives(s.count)),
              (
                context.units.underwater(s.totalDurationS),
                l10n.logbookTileUnderwater,
              ),
              // Only dives at catalogue sites have a country; without any,
              // „Länder 0“ would mislead (T51.3).
              if (countries != null && countries.isNotEmpty)
                ('${countries.length}', l10n.statsCountries),
            ]),
            _Title(l10n.statsRecords),
            _Rows([
              if (s.deepest case final d?)
                _Record(
                  icon: Icons.arrow_downward,
                  label: l10n.statsDeepest,
                  value: context.units.depth(d.maxDepthM),
                  dive: d,
                ),
              if (s.longest case final d?)
                _Record(
                  icon: Icons.timer_outlined,
                  label: l10n.statsLongest,
                  value: context.units.duration(d.durationS),
                  dive: d,
                ),
              if (s.coldest case final d?)
                _Record(
                  icon: Icons.ac_unit,
                  label: l10n.statsColdest,
                  value: context.units.temperature(d.minTemperatureC!),
                  dive: d,
                ),
            ]),
            _Title(l10n.statsPerYear),
            _Panel(child: _Years(s.perYear)),
            if (s.topSites.isNotEmpty) ...[
              _Title(l10n.statsSites),
              _Rows([
                for (final site in s.topSites)
                  _Row(label: site.name, value: l10n.statsTimes(site.count)),
              ]),
            ],
            if (partners.isNotEmpty) ...[
              _Title(l10n.sectionPartners),
              _Rows([
                for (final p in partners)
                  _Row(
                    label: [
                      partnerLabel(l10n, p.partner),
                      if (p.partner.deleted) l10n.equipmentDeletedSuffix,
                    ].join(' '),
                    value: l10n.statsTimes(p.dives),
                  ),
              ]),
            ],
            _Title(l10n.statsAir),
            _Panel(child: _AirTrend(s.sacTrend)),
          ],
        ),
      },
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LoadErrorCard(
    message: AppLocalizations.of(context).statsLoadError,
    onRetry: onRetry,
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 20, 6, 6),
        child: Text(
          text,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: theme.extension<DiveColors>()!.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}

/// Key figures side by side, one below the other where a word would break.
class _Figures extends StatelessWidget {
  const _Figures(this.figures);

  final List<(String value, String label)> figures;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final tiles = [
      for (final (value, label) in figures)
        MergeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.outline),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ];
    // The longest label („Inmersiones“) and the padding of a tile.
    final needed = MediaQuery.textScalerOf(context).scale(74) + 16;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 8.0;
        final width = (box.maxWidth - gap * (tiles.length - 1)) / tiles.length;
        if (width < needed) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: tiles,
          );
        }
        // All as high as the highest (T65.5).
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: [for (final tile in tiles) Expanded(child: tile)],
          ),
        );
      },
    );
  }
}

/// Rows of one section on a card.
class _Rows extends StatelessWidget {
  const _Rows(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0)
            Divider(height: 1, color: Theme.of(context).colorScheme.outline),
          child,
        ],
      ],
    ),
  );
}

/// A drawing on a card.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: child,
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
            const SizedBox(width: 12),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A record with the dive it belongs to; opens that dive.
class _Record extends StatelessWidget {
  const _Record({
    required this.icon,
    required this.label,
    required this.value,
    required this.dive,
  });

  final IconData icon;
  final String label;
  final String value;
  final Dive dive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Beside the figure a word of the label would break (T80.10).
    final narrow =
        MediaQuery.sizeOf(context).width <
        MediaQuery.textScalerOf(context).scale(290);
    final name = Text(label, style: theme.textTheme.bodyLarge);
    final figure = Text(
      value,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minTileHeight: 64,
      leading: IconBadge(icon),
      title: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [name, figure],
            )
          : name,
      subtitle: Text(
        l10n.statsDiveRef('${dive.number ?? ''}', dive.siteName ?? l10n.noSite),
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.extension<DiveColors>()!.onSurfaceMuted,
        ),
      ),
      trailing: narrow ? null : figure,
      onTap: () => context.go(DiveDetailScreen.pathFor(dive.id!)),
    );
  }
}

/// Horizontal bars per year; the numbers are text, not only length.
class _Years extends StatelessWidget {
  const _Years(this.perYear);

  final Map<int, int> perYear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final most = perYear.values.fold(1, math.max);
    // Year and number as wide as their text: Android does not scale all
    // sizes alike, so no width worked out from the scale fits (T65.1).
    Widget cell(Widget child, {String? spoken}) => Semantics(
      container: spoken != null,
      label: spoken,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: child,
      ),
    );
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(),
        2: IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final MapEntry(key: year, value: count) in perYear.entries)
          TableRow(
            children: [
              // Speaks for the row.
              cell(
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  child: Text('$year', softWrap: false),
                ),
                spoken: l10n.statsYearSpoken('$year', count),
              ),
              cell(
                LayoutBuilder(
                  builder: (context, c) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 14,
                      width: math.max(4, c.maxWidth * count / most),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                  ),
                ),
              ),
              cell(
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16),
                  child: Text(
                    '$count',
                    softWrap: false,
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Average SAC of the last dives with air data, oldest left (ui-spec §5.15).
class _AirTrend extends StatelessWidget {
  const _AirTrend(this.points);

  final List<SacPoint> points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (points.length < 2) return Text(l10n.statsAirNone);
    final values = [for (final p in points) p.litresPerMinute];
    final average = values.reduce((a, b) => a + b) / values.length;
    final line = l10n.statsAirLine(
      context.units.sac(average),
      context.units.sac(values.last),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(
                values,
                theme.extension<DiveColors>()!.sac,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(line, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = values.reduce(math.min);
    final hi = values.reduce(math.max);
    final span = math.max(hi - lo, 1.0);
    final path = Path();
    for (final (i, v) in values.indexed) {
      final x = size.width * i / (values.length - 1);
      final y = 4 + (hi - v) / span * (size.height - 8);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values || old.color != color;
}
