import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/dive/dive_filter.dart';
import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../import/import_screen.dart';
import '../common/hint_row.dart';
import '../common/load_error_card.dart';
import 'dive_detail_screen.dart';
import 'dive_texts.dart';
import '../settings/backup_flows.dart';
import 'manual_dive_screen.dart';
import 'sparkline.dart';
import 'statistics_screen.dart';
import '../common/app_formats.dart';

/// Logbuch (ui-spec §5.2): dives of the active diver by month, newest first.
class LogbookScreen extends ConsumerStatefulWidget {
  const LogbookScreen({super.key});

  static const path = '/logbook';

  @override
  ConsumerState<LogbookScreen> createState() => _LogbookScreenState();
}

class _LogbookScreenState extends ConsumerState<LogbookScreen> {
  final _search = TextEditingController();
  bool _searchOpen = false;
  DiveFilter _filter = const DiveFilter();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      if (_searchOpen) {
        _searchOpen = false;
        _search.clear();
        _filter = const DiveFilter();
      } else {
        _searchOpen = true;
      }
    });
  }

  void _resetFilter() {
    setState(() {
      _search.clear();
      _filter = const DiveFilter();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dives = ref.watch(logbookProvider);
    final hasDives = dives.value?.isNotEmpty ?? false;
    final partnerNames = _searchOpen || _filter.isActive
        ? (ref.watch(divePartnerNamesProvider).value ?? const {})
        : const <String, List<String>>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.navLogbook,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (hasDives)
            IconButton(
              tooltip: _searchOpen
                  ? l10n.logbookSearchClear
                  : l10n.logbookSearchAction,
              icon: Icon(_searchOpen ? Icons.close : Icons.search),
              onPressed: _toggleSearch,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(ManualDiveScreen.newPath),
        icon: const Icon(Icons.edit_outlined),
        label: Text(l10n.logbookManualEntry),
      ),
      body: switch (dives) {
        AsyncData(:final value) when value.isEmpty => const _EmptyLogbook(),
        AsyncData(:final value) => _DiveList(
          allDives: value,
          dives: filterDives(value, _filter, partnerNamesByDive: partnerNames),
          searchBar: _searchOpen || _filter.isActive
              ? _SearchFilterBar(
                  controller: _search,
                  filter: _filter,
                  allDives: value,
                  onChanged: (next) => setState(() => _filter = next),
                  onReset: _resetFilter,
                )
              : null,
          isFiltered: _filter.isActive,
          onResetFilter: _resetFilter,
        ),
        AsyncError() => _LoadError(
          onRetry: () => ref.invalidate(logbookProvider),
        ),
        // Short loads show nothing, so nothing flickers (ui-spec §4).
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _EmptyLogbook extends StatelessWidget {
  const _EmptyLogbook();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 96),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Icon(
              Icons.waves,
              size: 72,
              color: theme.extension<DiveColors>()!.depth,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.logbookEmptyTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.logbookEmptyBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => context.go(ImportScreen.path),
                icon: const Icon(Icons.add_circle_outline),
                label: Text(l10n.navImport),
              ),
              FilledButton.icon(
                onPressed: () => context.go(ManualDiveScreen.newPath),
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.logbookManualEntry),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => LoadErrorCard(
    message: AppLocalizations.of(context).logbookLoadError,
    onRetry: onRetry,
  );
}

class _DiveList extends ConsumerStatefulWidget {
  const _DiveList({
    required this.allDives,
    required this.dives,
    this.searchBar,
    this.isFiltered = false,
    this.onResetFilter,
  });

  /// Full unfiltered logbook for summary tiles.
  final List<Dive> allDives;

  /// Newest first, filtered if a search or filter is active.
  final List<Dive> dives;
  final Widget? searchBar;
  final bool isFiltered;
  final VoidCallback? onResetFilter;

  @override
  ConsumerState<_DiveList> createState() => _DiveListState();
}

/// Highlights the dives of the last import for 3 s once the list is on
/// screen (ui-spec §5.2, T32); leaving the tab ends it at once.
class _DiveListState extends ConsumerState<_DiveList> {
  static const _highlightFor = Duration(seconds: 3);

  Set<String> _highlight = const {};
  Timer? _timer;
  bool _visible = false;
  final _firstNewKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _take(ref.read(recentlyImportedProvider));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _start();
    } else if (_timer != null) {
      // Gone to another tab: the next visit shows no mark (T32.2).
      _timer!.cancel();
      _timer = null;
      _highlight = const {};
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Copies the ids of a new import and empties the provider.
  void _take(Set<String> ids) {
    if (ids.isEmpty) return;
    _highlight = {...ids};
    _timer?.cancel();
    _timer = null;
    Future.microtask(() {
      if (mounted) ref.read(recentlyImportedProvider.notifier).clear();
    });
    if (_visible) _start();
  }

  void _start() {
    if (_highlight.isEmpty || _timer != null) return;
    _timer = Timer(_highlightFor, () {
      if (mounted) setState(() => _highlight = const {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _firstNewKey.currentContext;
      if (target != null && target.mounted) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 300),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      recentlyImportedProvider,
      (_, next) => setState(() => _take(next)),
    );
    final dives = widget.dives;
    final firstNew = dives.where((d) => _highlight.contains(d.id)).firstOrNull;
    final items = <Object>[const _Header()];
    if (dives.isEmpty && widget.isFiltered) {
      items.add(const _EmptyFiltered());
    } else {
      (int, int)? month;
      for (final dive in dives) {
        final m = (dive.start.year, dive.start.month);
        if (m != month) {
          items.add(dive.start);
          month = m;
        }
        items.add(dive);
      }
    }

    return ListView.builder(
      // Room for the FAB below the last row.
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: items.length,
      itemBuilder: (context, i) => switch (items[i]) {
        final Dive dive => _DiveRow(
          key: dive == firstNew ? _firstNewKey : null,
          dive: dive,
          highlighted: _highlight.contains(dive.id),
        ),
        final DateTime start => _MonthHeader(start: start),
        _EmptyFiltered() => _EmptyFilterResult(
          onReset: widget.onResetFilter ?? () {},
        ),
        _Header() => Column(
          children: [
            ?widget.searchBar,
            if (!widget.isFiltered) ...[
              const _BackupReminder(),
              _SummaryTiles(dives: widget.allDives),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppLocalizations.of(
                      context,
                    ).logbookFilterCount(dives.length, widget.allDives.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .extension<DiveColors>()!
                          .onSurfaceMuted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        _ => throw StateError('unexpected item'),
      },
    );
  }
}

/// „Neu“ next to the number of a just imported dive.
class _NewBadge extends StatelessWidget {
  const _NewBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.start});

  final DateTime start;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        child: Text(
          l10n.monthFormat.format(start),
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}

class _DiveRow extends StatelessWidget {
  const _DiveRow({super.key, required this.dive, this.highlighted = false});

  final Dive dive;

  /// Just imported (ui-spec §5.2, T32).
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final site = dive.siteName;
    final units = context.units;
    final depth = units.depthParts(dive.maxDepthM);

    // Read as one element (ui-spec §7).
    final label = [
      if (highlighted) l10n.importedNewSemantics,
      l10n.diveNumberSpoken(dive.number!),
      site ?? l10n.noSite,
      l10n.spokenDateFormat.format(dive.start),
      switch (units.system) {
        UnitSystem.metric => l10n.depthSpoken(depth.value),
        UnitSystem.imperial => l10n.feetSpoken(int.parse(depth.value)),
      },
      l10n.durationSpoken((dive.durationS / 60).round()),
      sourceSpoken(l10n, dive.source),
    ].join(', ');

    void open() => context.go(DiveDetailScreen.pathFor(dive.id!));
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;

    return Semantics(
      label: label,
      button: true,
      onTap: open,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 600),
              decoration: BoxDecoration(
                color: highlighted
                    ? colors.surfaceTint
                    : colors.surfaceTint.withValues(alpha: 0),
                border: Border(
                  left: BorderSide(
                    width: 4,
                    color: highlighted
                        ? theme.colorScheme.primary
                        : theme.colorScheme.primary.withValues(alpha: 0),
                  ),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(10, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flex(
                    // Large text (ui-spec §4): depth moves below the text.
                    direction: stacked ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: stacked ? MainAxisSize.min : MainAxisSize.max,
                    crossAxisAlignment: stacked
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        fit: stacked ? FlexFit.loose : FlexFit.tight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  l10n.diveNumber(dive.number!),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                if (highlighted) ...[
                                  const SizedBox(width: 6),
                                  _NewBadge(text: l10n.importedNew),
                                ],
                              ],
                            ),
                            Text(
                              site ?? l10n.noSite,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                fontStyle: site == null
                                    ? FontStyle.italic
                                    : null,
                                color: site == null
                                    ? colors.onSurfaceMuted
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  sourceIcon(dive.source),
                                  size: 15,
                                  color: colors.onSurfaceMuted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    '${l10n.dateFormat.format(dive.start)} · '
                                    '${l10n.timeFormat.format(dive.start)} · '
                                    '${context.units.duration(dive.durationS)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 12.5,
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12, height: 4),
                      Text.rich(
                        TextSpan(
                          text: depth.value,
                          children: [
                            TextSpan(
                              text: ' ${depth.unit}',
                              style: TextStyle(
                                fontSize: 15,
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: colors.depth,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  DiveSparkline(dive: dive, color: colors.depth),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header {
  const _Header();
}

/// Two tiles for the active diver (ui-spec §5.2): dives and time under water.
class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.dives});

  final List<Dive> dives;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = dives.fold<int>(0, (sum, d) => sum + d.durationS);
    // Both tiles open the statistics (ui-spec §5.15, T39).
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
      child: Semantics(
        button: true,
        label: l10n.statsOpen,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => context.go(StatisticsScreen.path),
          // Both tiles as high as the higher one (T65.5).
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tile(
                    value: '${dives.length}',
                    label: l10n.logbookTileDives(dives.length),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _Tile(
                    value: context.units.underwater(total),
                    label: l10n.logbookTileUnderwater,
                    showChevron: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.value,
    required this.label,
    this.showChevron = false,
  });

  final String value;
  final String label;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceMuted,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ),
            if (showChevron)
              ExcludeSemantics(
                child: Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: colors.onSurfaceMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// „Letzte Sicherung vor 34 Tagen.“ with „Jetzt sichern“ and ✕ for 7 days
/// (ui-spec §5.2, T11.15).
class _BackupReminder extends ConsumerWidget {
  const _BackupReminder();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupReminderProvider).value;
    if (state == null || !state.due) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final last = state.lastBackup;
    final text = last == null
        ? l10n.reminderNever
        : l10n.reminderLast(DateTime.now().toUtc().difference(last).inDays);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.warning),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: HintRow(
            leading: Padding(
              padding: const EdgeInsetsDirectional.only(end: 10),
              child: Icon(Icons.save_alt, color: colors.warning),
            ),
            text: Text(text),
            action: TextButton(
              onPressed: () => showCreateBackup(context, ref),
              child: Text(l10n.reminderAction),
            ),
            trailing: IconButton(
              tooltip: l10n.reminderDismiss,
              icon: const Icon(Icons.close),
              onPressed: () async {
                final settings = ref.read(appSettingsProvider);
                try {
                  await settings.setBackupReminderSnoozedUntil(
                    DateTime.now().toUtc().add(const Duration(days: 7)),
                  );
                  if (context.mounted) ref.invalidate(backupReminderProvider);
                } on Object {
                  // Snoozing a reminder is best effort.
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyFiltered {
  const _EmptyFiltered();
}

class _EmptyFilterResult extends StatelessWidget {
  const _EmptyFilterResult({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          Text(
            l10n.logbookFilterEmpty,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onReset,
            child: Text(l10n.logbookFilterReset),
          ),
        ],
      ),
    );
  }
}

class _SearchFilterBar extends StatelessWidget {
  const _SearchFilterBar({
    required this.controller,
    required this.filter,
    required this.allDives,
    required this.onChanged,
    required this.onReset,
  });

  final TextEditingController controller;
  final DiveFilter filter;
  final List<Dive> allDives;
  final ValueChanged<DiveFilter> onChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final years = availableDiveYears(allDives);
    final kinds = availableDiveKinds(allDives);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.logbookSearchHint,
              prefixIcon: const Icon(Icons.search),
              isDense: true,
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      tooltip: l10n.logbookSearchClear,
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        controller.clear();
                        onChanged(filter.copyWith(query: ''));
                      },
                    )
                  : null,
            ),
            onChanged: (value) => onChanged(filter.copyWith(query: value)),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (years.length > 1)
                  for (final y in years)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: FilterChip(
                        label: Text('$y'),
                        selected: filter.year == y,
                        onSelected: (on) => onChanged(
                          on
                              ? filter.copyWith(year: y)
                              : filter.copyWith(clearYear: true),
                        ),
                      ),
                    ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: FilterChip(
                    label: Text(l10n.logbookFilterRatingHigh),
                    selected: filter.minRating == 4,
                    onSelected: (on) => onChanged(
                      on
                          ? filter.copyWith(minRating: 4)
                          : filter.copyWith(clearMinRating: true),
                    ),
                  ),
                ),
                for (final k in kinds)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: FilterChip(
                      label: Text(diveKindLabel(l10n, k)),
                      selected: filter.kind == k,
                      onSelected: (on) => onChanged(
                        on
                            ? filter.copyWith(kind: k)
                            : filter.copyWith(clearKind: true),
                      ),
                    ),
                  ),
                if (filter.isActive)
                  TextButton(
                    onPressed: onReset,
                    child: Text(l10n.logbookFilterReset),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
