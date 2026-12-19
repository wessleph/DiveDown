import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/metrics/air_profile.dart';
import '../../domain/metrics/sac_calculator.dart';
import '../../domain/metrics/surface_interval.dart';
import '../../app/storage_full.dart';
import '../../domain/dive/dive_repository.dart';
import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../common/save_failed_dialog.dart';
import '../settings/equipment_texts.dart';
import '../settings/partner_texts.dart';
import '../common/load_error_card.dart';
import 'dive_texts.dart';
import 'logbook_screen.dart';
import 'manual_dive_screen.dart';
import 'profile_chart.dart';
import 'profile_fullscreen_screen.dart';
import 'share_dive_screen.dart';
import '../common/app_formats.dart';

/// Tauchgang-Detail (ui-spec §5.3).
class DiveDetailScreen extends ConsumerWidget {
  const DiveDetailScreen({super.key, required this.diveId});

  static String pathFor(String diveId) => '/logbook/dive/$diveId';

  final String diveId;

  void _edit(BuildContext context) =>
      context.go(ManualDiveScreen.editPathFor(diveId));

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteDialogTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final repository = ref.read(diveRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    // The snackbar outlives this screen, so it must not use [ref].
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await repository.delete(diveId);
    } on Object catch (error) {
      if (!context.mounted) return;
      await showSaveFailed(
        context,
        ref,
        error,
        what: 'delete',
        text: l10n.deleteFailed,
      );
      return;
    }
    // Through the container: the list is refreshed and the undo offered
    // even when this page is already gone (review T50).
    refreshDivesIn(container, diveId: diveId);
    if (context.mounted) context.go(LogbookScreen.path);
    // Soft delete makes the undo possible (ADR 0004).
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.diveDeleted),
        duration: const Duration(seconds: 5),
        persist: false,
        action: SnackBarAction(
          label: l10n.undo,
          onPressed: () => _undo(repository, container, messenger, l10n),
        ),
      ),
    );
  }

  /// Brings the deleted dive back; when that fails, says so and offers it
  /// again (ui-spec §5.3, T73). This page is gone by then.
  Future<void> _undo(
    DiveRepository repository,
    ProviderContainer container,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    try {
      await repository.restore(diveId);
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isStorageFull(error) ? l10n.storageFull : l10n.undoFailed,
          ),
          duration: const Duration(seconds: 10),
          persist: false,
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => _undo(repository, container, messenger, l10n),
          ),
        ),
      );
      await logSaveFailed(
        container.read(diagnosticLogProvider),
        error,
        what: 'undo',
      );
      return;
    }
    refreshDivesIn(container, diveId: diveId);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(diveDetailProvider(diveId));
    final allDives = ref.watch(logbookProvider).value ?? const [];
    final adjacent = adjacentDiveIds(diveId, allDives);
    final openUrl = ref.watch(urlOpenerProvider);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (detail.value != null) ...[
            IconButton(
              tooltip: l10n.shareDiveTooltip,
              icon: const Icon(Icons.share_outlined),
              onPressed: () => context.go(ShareDiveScreen.pathFor(diveId)),
            ),
            IconButton(
              tooltip: l10n.detailEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _edit(context),
            ),
            PopupMenuButton<void>(
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: () => _delete(context, ref),
                  child: Text(l10n.delete),
                ),
              ],
            ),
          ],
        ],
      ),
      body: switch (detail) {
        AsyncData(value: final d?) => _DiveDetail(
          dive: d.dive,
          diverName: d.diverName,
          computerLabel: d.computerLabel,
          surfaceInterval: surfaceIntervalFor(d.dive, allDives),
          previousDiveId: adjacent.previousId,
          nextDiveId: adjacent.nextId,
          onOpenMap: (d.dive.siteLat != null && d.dive.siteLon != null)
              ? () => openUrl(
                  mapsUriFor(
                    d.dive.siteLat!,
                    d.dive.siteLon!,
                    label: d.dive.siteName,
                  ),
                )
              : null,
          onEdit: () => _edit(context),
        ),
        AsyncData() => Center(child: Text(l10n.detailNotFound)),
        // A read error is not „gone“ (T49.5).
        AsyncError() => LoadErrorCard(
          message: l10n.detailLoadError,
          onRetry: () => ref.invalidate(diveDetailProvider(diveId)),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _DiveDetail extends StatelessWidget {
  const _DiveDetail({
    required this.dive,
    required this.diverName,
    required this.computerLabel,
    required this.surfaceInterval,
    required this.previousDiveId,
    required this.nextDiveId,
    required this.onOpenMap,
    required this.onEdit,
  });

  final Dive dive;
  final String? diverName;
  final String? computerLabel;
  final Duration? surfaceInterval;
  final String? previousDiveId;
  final String? nextDiveId;
  final VoidCallback? onOpenMap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final muted = theme.textTheme.bodySmall?.copyWith(
      fontSize: 12.5,
      color: colors.onSurfaceMuted,
    );
    const side = EdgeInsets.symmetric(horizontal: 16);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // Header on the tint gradient (ui-spec §5.3).
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.surfaceTint, theme.colorScheme.surface],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Semantics(
                        label: l10n.diveNumberSpoken(dive.number!),
                        header: true,
                        excludeSemantics: true,
                        child: Text(
                          l10n.diveNumber(dive.number!),
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontSize: 44,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    if (previousDiveId != null || nextDiveId != null) ...[
                      IconButton(
                        tooltip: l10n.detailPreviousDive,
                        icon: const Icon(Icons.chevron_left),
                        onPressed: previousDiveId == null
                            ? null
                            : () => context.go(
                                DiveDetailScreen.pathFor(previousDiveId!),
                              ),
                      ),
                      IconButton(
                        tooltip: l10n.detailNextDive,
                        icon: const Icon(Icons.chevron_right),
                        onPressed: nextDiveId == null
                            ? null
                            : () => context.go(
                                DiveDetailScreen.pathFor(nextDiveId!),
                              ),
                      ),
                    ],
                  ],
                ),
                if (dive.siteName case final site?)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          site,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (onOpenMap != null)
                        IconButton(
                          tooltip: l10n.detailOpenMap,
                          icon: Icon(
                            Icons.map_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          onPressed: onOpenMap,
                        ),
                    ],
                  )
                else
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: AlignmentDirectional.centerStart,
                    ),
                    onPressed: onEdit,
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(l10n.detailAddSite),
                  ),
                const SizedBox(height: 2),
                Text(
                  [
                    l10n.dateFormat.format(dive.start),
                    l10n.timeFormat.format(dive.start),
                    ?diverName,
                    computerLabel ?? sourceLabel(l10n, dive.source),
                  ].join(' · '),
                  style: muted,
                ),
                if (surfaceInterval case final gap?) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.detailSurfaceInterval}: ${formatSurfaceInterval(gap)}',
                    style: muted,
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: side,
          child: _Metrics(dive: dive),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ProfileChart(
            dive: dive,
            onEdit: onEdit,
            onFullscreen: () =>
                context.push(ProfileFullscreenScreen.pathFor(dive.id!)),
          ),
        ),
        if (dive.tanks.length > 1) ...[
          const SizedBox(height: 16),
          Padding(padding: side, child: _SectionTitle(l10n.tanksTitle)),
          for (final t in dive.tanks)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Text(
                [
                  l10n.tankNumber(t.index + 1),
                  if (t.volumeL case final v?)
                    context.units.volume(
                      v,
                      workingPressureBar: t.workingPressureBar,
                    ),
                  ?_pressureText(t, context.units),
                  if (t.gas case final g?) context.units.gas(g),
                ].join(' · '),
              ),
            ),
        ],
        if (dive.events.isNotEmpty) ...[
          const SizedBox(height: 16),
          Padding(padding: side, child: _SectionTitle(l10n.eventsTitle)),
          Padding(
            padding: side,
            child: Column(
              children: [
                for (final g in groupEvents(dive.events)) _EventRow(group: g),
              ],
            ),
          ),
        ],
        _ConditionsSection(dive: dive),
        _EquipmentSection(dive: dive),
        _PartnerSection(dive: dive),
        if (dive.notes case final notes?) ...[
          const SizedBox(height: 16),
          Padding(padding: side, child: _SectionTitle(l10n.notesTitle)),
          Padding(padding: side, child: Text(notes)),
        ],
        if (dive.rating case final stars?) ...[
          const SizedBox(height: 16),
          Padding(
            padding: side,
            child: Semantics(
              label: l10n.ratingSpoken(stars),
              excludeSemantics: true,
              child: Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    Icon(
                      i <= stars ? Icons.star : Icons.star_border,
                      color: colors.warning,
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.group});

  final EventGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final warning = isWarningEvent(group.type);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              ConstrainedBox(
                // Grows with the text size, so the time stays on one line
                // (T54.2).
                constraints: BoxConstraints(
                  minWidth: MediaQuery.textScalerOf(context).scale(48),
                ),
                child: Text(
                  clockText(group.timeS),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
              // Warnings a triangle, the rest a dot: not by colour alone
              // (ui-spec §5.3, §7; T52.3).
              if (warning)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: theme.colorScheme.error,
                  ),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsetsDirectional.only(start: 4, end: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.primary,
                  ),
                ),
              Expanded(
                child: Text(
                  eventLabel(l10n, group.type),
                  semanticsLabel: warning
                      ? l10n.eventWarningSpoken(eventLabel(l10n, group.type))
                      : null,
                ),
              ),
              if (group.count > 1)
                Text(
                  '${group.count}×',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `200 → 50 bar`, null without both pressures.
String? _pressureText(DiveTank? tank, UnitFormatter units) {
  final start = tank?.startPressureBar;
  final end = tank?.endPressureBar;
  if (start == null || end == null) return null;
  return units.pressureRange(start, end);
}

/// „BEDINGUNGEN“: visibility, current and kinds (ui-spec §5.3, T40); left
/// out when none is noted.
class _ConditionsSection extends StatelessWidget {
  const _ConditionsSection({required this.dive});

  final Dive dive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = [
      if (dive.visibility case final v?)
        l10n.visibilityDetail(visibilityLabel(l10n, v, context.unitSystem)),
      if (dive.current case final c?) currentShort(l10n, c),
    ].join(' · ');
    final kinds = diveKindsText(l10n, dive.kinds);
    if (first.isEmpty && kinds.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(l10n.detailConditions),
          if (first.isNotEmpty) Text(first),
          if (kinds.isNotEmpty) Text(kinds),
        ],
      ),
    );
  }
}

/// Lead and the pieces used (ui-spec §5.3 item 5, T31.5); hidden when the
/// dive has neither.
class _EquipmentSection extends ConsumerWidget {
  const _EquipmentSection({required this.dive});

  final Dive dive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final items = ref.watch(diveEquipmentProvider(dive.id!)).value ?? const [];
    final kg = dive.weightKg;
    if (kg == null && items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(l10n.settingsSectionEquipment),
          if (kg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.fitness_center, size: 18, color: colors.depth),
                  const SizedBox(width: 8),
                  Text(l10n.detailWeight),
                  const SizedBox(width: 6),
                  Text(
                    context.units.weight(kg),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in items)
                Chip(
                  avatar: Icon(
                    equipmentKindIcon(e.kind),
                    size: 18,
                    color: e.deleted ? colors.onSurfaceMuted : colors.depth,
                  ),
                  label: EquipmentName(e.name, deleted: e.deleted),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// „TAUCHPARTNER“: guides first, then buddies by name (ui-spec §5.3, T78).
class _PartnerSection extends StatelessWidget {
  const _PartnerSection({required this.dive});

  final Dive dive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<DiveColors>()!;
    final partners = dive.partners ?? const [];
    if (partners.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(l10n.sectionPartners),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in guidesFirst(partners))
                Chip(
                  avatarBoxConstraints: partnerChipIconBox,
                  avatar: Icon(
                    partnerRoleIcon(p.role),
                    size: 18,
                    color: p.deleted ? colors.onSurfaceMuted : colors.depth,
                  ),
                  label: PartnerChipLabel(p),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 6),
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

/// Key figures in three columns of equal height, SAC across the full width
/// (ui-spec §5.3); fewer columns with large text (§4).
class _Metrics extends StatelessWidget {
  const _Metrics({required this.dive});

  final Dive dive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tank = dive.tanks.where((t) => t.index == 0).firstOrNull;
    final sac = const SacCalculator().average(dive);
    final missing = l10n.valueMissing;
    final pressure = _pressureText(tank, context.units);
    final measured = AirProfile(dive).at(0).source == AirSource.measured;

    final tiles = <Widget>[
      _Metric(l10n.metricMaxDepth, context.units.depth(dive.maxDepthM)),
      _Metric(l10n.metricDuration, context.units.duration(dive.durationS)),
      if (dive.avgDepthM case final d?)
        _Metric(l10n.metricAvgDepth, context.units.depth(d)),
      if (dive.minTemperatureC case final t?)
        _Metric(
          l10n.metricWater,
          context.units.temperature(t),
          note: switch (dive.waterType) {
            final w? => waterTypeLabel(l10n, w),
            null => null,
          },
        ),
      if (tank?.gas case final g?)
        _Metric(l10n.metricGas, context.units.gas(g)),
      if (tank != null)
        if (tank.volumeL case final v?)
          _Metric(
            l10n.metricTank,
            context.units.volume(
              v,
              workingPressureBar: tank.workingPressureBar,
            ),
            note: pressure ?? missing,
          )
        else
          _Metric(l10n.metricTank, pressure ?? missing),
    ];

    final sacTile = _Metric(
      l10n.metricSac,
      sac.litresPerMinute == null
          ? missing
          : context.units.sac(sac.litresPerMinute!),
      note: sac.litresPerMinute == null
          ? null
          : measured
          ? l10n.sacMeasured
          : (pressure == null ? null : l10n.sacEstimatedFrom(pressure)),
      extra: sac.missing == SacMissing.pressure
          ? IconButton(
              tooltip: l10n.sacNeedsPressure,
              icon: const Icon(Icons.info_outline),
              // A tooltip alone needs a long press; a tap says it too
              // (T49.3).
              onPressed: () => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(l10n.sacNeedsPressure))),
            )
          : null,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        // One column on small displays (ui-spec §8, T63.1).
        final small = MediaQuery.sizeOf(context).width < 360;
        final columns = scale > 1.5 || small ? 1 : 3;
        const gap = 8.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final rows = <Widget>[];
        for (var i = 0; i < tiles.length; i += columns) {
          final row = tiles.skip(i).take(columns).toList();
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (j, t) in row.indexed) ...[
                    if (j > 0) const SizedBox(width: gap),
                    SizedBox(width: width, child: t),
                  ],
                ],
              ),
            ),
          );
          rows.add(const SizedBox(height: gap));
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...rows, sacTile],
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value, {this.note, this.extra});

  final String label;
  final String value;

  /// Small second line, e.g. „200 → 50 bar“ or „gemessen“.
  final String? note;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceMuted,
                letterSpacing: 0.5,
              ),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                ?extra,
              ],
            ),
            if (note case final n?)
              Text(
                n,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
