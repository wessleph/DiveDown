import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/equipment/equipment.dart';
import '../../domain/import/import_service.dart';
import '../../domain/import/imported_dive.dart';
import '../../domain/partner/partner.dart';
import '../../domain/sites/site_suggestions.dart';
import '../../l10n/app_localizations.dart';
import '../logbook/logbook_screen.dart';
import '../logbook/partner_field.dart';
import '../logbook/site_field.dart';
import '../logbook/sparkline.dart';
import '../settings/equipment_texts.dart';
import '../common/save_failed_dialog.dart';
import 'compare_sheet.dart';
import '../common/app_formats.dart';

/// Saves the dives at [selected] (indices into [dives], the previewed dives
/// with the sites set in the preview), those in [confirmed] although they
/// need confirmation. Returns the ids of the dives saved; throws
/// [PartlySaved] when only some could be saved.
typedef SaveSelected = Future<Set<String>> Function(
  Set<int> selected,
  Set<int> confirmed,
  List<ImportedDive> dives,
);

/// Some dives were saved, [failed] others not (W6, T47.8).
class PartlySaved implements Exception {
  const PartlySaved(this.saved, this.failed);

  final Set<String> saved;
  final int failed;
}

/// Ids of the dives in [results] that were saved. When none was saved and
/// at least one failed, that error is thrown, so the preview shows it
/// instead of „0 Tauchgänge importiert“ (K10, T46.9); when only some
/// failed, [PartlySaved] (T47.8).
Set<String> savedIdsOrThrow(List<ImportResult> results) {
  final saved = {for (final r in results.whereType<Saved>()) r.saved.id!};
  final failed = results.whereType<Failed>();
  if (failed.isEmpty) return saved;
  if (saved.isEmpty) throw failed.first.error;
  throw PartlySaved(saved, failed.length);
}

/// The import preview for every source (ui-spec §5.9): duplicates marked,
/// numbers the dives will get, save and back to the logbook.
class ImportPreview extends ConsumerStatefulWidget {
  const ImportPreview({
    super.key,
    required this.source,
    this.notes = const [],
    required this.dives,
    required this.checks,
    required this.onSave,
  });

  /// „Vom Tauchcomputer: …“ or „Aus Datei: …“ (security.md A2).
  final String source;

  /// Extra lines under the header, e.g. „Übertragung abgebrochen.“
  final List<String> notes;
  final List<ImportedDive> dives;

  /// One per dive, from [ImportService.preview].
  final List<ImportResult> checks;
  final SaveSelected onSave;

  @override
  ConsumerState<ImportPreview> createState() => _ImportPreviewState();
}

class _ImportPreviewState extends ConsumerState<ImportPreview> {
  late final Set<int> _selected = {
    for (final (i, c) in widget.checks.indexed)
      if (c is Saved) i,
  };
  final _similar = <int, Dive>{};

  /// The previewed dives with the sites set here (T25).
  late final List<ImportedDive> _dives = [...widget.dives];

  /// Optional batch partners and equipment applied to saved dives (v1.3).
  List<Partner> _batchPartners = const [];
  Set<String> _batchEquipmentIds = const {};

  /// The logbook as it is, for the numbers (T72); null while it is read.
  List<Dive>? _logbook;
  int _firstNumber = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final dives = ref.read(diveRepositoryProvider);
    final diver = (await ref.read(activeDiverProvider.future))!;
    final logbook = await dives.listWithTanksForDiver(diver.id!);
    final similar = <int, Dive>{};
    for (final (i, check) in widget.checks.indexed) {
      if (check is NeedsConfirmation) {
        final other = await dives.findById(check.possibleMatchId);
        if (other != null) similar[i] = other;
      }
    }
    if (!mounted) return;
    setState(() {
      _logbook = logbook;
      _firstNumber = diver.firstDiveNumber;
      _similar.addAll(similar);
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    Set<String> saved;
    var failed = 0;
    try {
      saved = await widget.onSave(
        {..._selected},
        {
          for (final i in _selected)
            if (widget.checks[i] is NeedsConfirmation) i,
        },
        [..._dives],
      );
    } on PartlySaved catch (partly) {
      saved = partly.saved;
      failed = partly.failed;
    } on Object catch (error) {
      // Nothing was saved; the page can be left or tried again (K10, T46.9).
      if (!mounted) return;
      setState(() => _saving = false);
      await showSaveFailed(context, ref, error, what: 'import');
      return;
    }
    if (!mounted) return;
    if (saved.isNotEmpty &&
        (_batchPartners.isNotEmpty || _batchEquipmentIds.isNotEmpty)) {
      final diver = await ref.read(activeDiverProvider.future);
      final partnerRepo = ref.read(partnerRepositoryProvider);
      final equipmentRepo = ref.read(equipmentRepositoryProvider);
      for (final diveId in saved) {
        if (_batchPartners.isNotEmpty && diver?.id != null) {
          await partnerRepo.setForDive(diver!.id!, diveId, _batchPartners);
        }
        if (_batchEquipmentIds.isNotEmpty) {
          await equipmentRepo.setForDive(diveId, _batchEquipmentIds);
        }
      }
    }
    if (!mounted) return;
    ref.refreshDives();
    // Highlighted once in the logbook (ui-spec §5.2, T32).
    ref.read(recentlyImportedProvider.notifier).mark(saved);
    final text = l10n.importedSnack(saved.length);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          failed == 0 ? text : '$text, ${l10n.importNotSaved(failed)}',
        ),
      ),
    );
    context.go(LogbookScreen.path);
  }

  /// Numbers the selected dives get, in their place by start among the dives
  /// already there, as the repository numbers them (T72). A replaced dive
  /// keeps its place among dives with the same start, new ones come last.
  Map<int, int> _numbers() {
    final logbook = _logbook;
    if (logbook == null) return const {};
    final replaced = {
      for (final i in _selected)
        if (widget.checks[i] case NeedsConfirmation(
          reason: ConfirmReason.sameIdDifferentContent,
          :final possibleMatchId,
        ))
          possibleMatchId: i,
    };
    final newPlace = logbook.fold(0, (m, d) => math.max(m, d.number!)) + 1;
    final order =
        [
          for (final d in logbook)
            (
              start: _seconds(
                replaced.containsKey(d.id)
                    ? _dives[replaced[d.id]!].start
                    : d.start,
              ),
              place: d.number!,
              index: replaced[d.id] ?? -1,
            ),
          for (final i in _selected)
            if (!replaced.containsValue(i))
              (start: _seconds(_dives[i].start), place: newPlace + i, index: i),
        ]..sort((a, b) {
          final byStart = a.start.compareTo(b.start);
          return byStart != 0 ? byStart : a.place.compareTo(b.place);
        });
    return {
      for (final (rank, e) in order.indexed)
        if (e.index >= 0) e.index: _firstNumber + rank,
    };
  }

  /// Wall clock in whole seconds, as the database stores the start.
  static int _seconds(DateTime t) => DateTime.utc(
    t.year,
    t.month,
    t.day,
    t.hour,
    t.minute,
    t.second,
  ).millisecondsSinceEpoch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final numbers = _numbers();
    // Exact duplicates are not imported, so what was removed there does
    // not matter (ui-spec §5.9, T53.3).
    final cleaned = widget.checks
        .where((c) => c is! SkippedDuplicate && c.warnings.removedValues)
        .length;
    return PopScope(
      canPop: !_saving,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.source),
                      for (final note in widget.notes) ...[
                        const SizedBox(height: 8),
                        Text(note),
                      ],
                      if (cleaned > 0) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(l10n.previewValuesRemoved(cleaned)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final (i, dive) in _dives.indexed)
                  _row(l10n, theme, i, dive, numbers[i]),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: _selected.isEmpty || _saving
                            ? null
                            : _chooseSite,
                        icon: const Icon(Icons.add_location_alt_outlined),
                        label: Text(l10n.previewSetSite),
                      ),
                      TextButton.icon(
                        onPressed: _selected.isEmpty || _saving
                            ? null
                            : _choosePartners,
                        icon: const Icon(Icons.group_add_outlined),
                        label: Text(
                          _batchPartners.isEmpty
                              ? l10n.previewSetPartners
                              : '${l10n.previewSetPartners} (${_batchPartners.length})',
                        ),
                      ),
                      if ((ref.watch(equipmentListProvider).value ?? const [])
                          .isNotEmpty)
                        TextButton.icon(
                          onPressed: _selected.isEmpty || _saving
                              ? null
                              : _chooseEquipment,
                          icon: const Icon(Icons.backpack_outlined),
                          label: Text(
                            _batchEquipmentIds.isEmpty
                                ? l10n.previewSetEquipment
                                : '${l10n.previewSetEquipment} (${_batchEquipmentIds.length})',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _button(l10n),
        ],
      ),
    );
  }

  Widget _row(
    AppLocalizations l10n,
    ThemeData theme,
    int i,
    ImportedDive dive,
    int? number,
  ) {
    final colors = theme.extension<DiveColors>()!;
    final check = widget.checks[i];
    // Locked while saving: the choice is already on its way (T50.10).
    final selectable =
        !_saving && (check is Saved || check is NeedsConfirmation);
    final similar = _similar[i];
    final note = switch (check) {
      NeedsConfirmation(reason: ConfirmReason.sameIdDifferentContent) =>
        l10n.previewSameIdOtherData,
      NeedsConfirmation(reason: ConfirmReason.similarInList) =>
        l10n.previewSimilarInList,
      NeedsConfirmation() when similar != null => l10n.previewSimilar(
        l10n.shortDateFormat.format(similar.start),
        context.units.depth(similar.maxDepthM),
        context.units.duration(similar.durationS),
      ),
      // Not loaded yet or gone meanwhile: never „Gleiche Kennung …“ (T53.4).
      NeedsConfirmation() => l10n.previewSimilarPlain,
      SkippedDuplicate() => l10n.previewAlreadyThere,
      Rejected() || Failed() => l10n.previewRejected,
      Saved() => null,
    };

    final title = [
      if (number != null) l10n.diveNumber(number),
      '${l10n.dateFormat.format(dive.start)} · '
          '${l10n.timeFormat.format(dive.start)}',
    ].join('  ');
    final depthAndTime =
        '${context.units.depth(dive.maxDepthM)} · '
        '${context.units.duration(dive.durationS)}';

    void toggle(bool? on) =>
        setState(() => on == true ? _selected.add(i) : _selected.remove(i));

    // Read as one: the tick box with what stands next to it, each once
    // (T61.1, T67.8). „Vergleichen“ stays on its own below.
    final tile = MergeSemantics(
      child: InkWell(
        onTap: selectable ? () => toggle(!_selected.contains(i)) : null,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 16, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _selected.contains(i),
                onChanged: selectable ? toggle : null,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: selectable ? null : colors.onSurfaceMuted,
                        ),
                      ),
                      Text(
                        depthAndTime,
                        style: TextStyle(color: colors.onSurfaceMuted),
                      ),
                      const SizedBox(height: 6),
                      DiveSparkline(
                        dive: dive.toDive(diverId: ''),
                        color: selectable
                            ? colors.depth
                            : colors.onSurfaceMuted,
                        height: 28,
                      ),
                      const SizedBox(height: 4),
                      if (dive.siteName case final site?)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  site,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (note != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (check is NeedsConfirmation) ...[
                              Icon(
                                Icons.warning_amber_outlined,
                                size: 18,
                                color: colors.warning,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Expanded(child: Text(note)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (similar == null || check is! NeedsConfirmation) return tile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tile,
        Padding(
          // Below the texts: the tick box and its padding are 60 wide.
          padding: const EdgeInsetsDirectional.fromSTEB(60, 8, 16, 8),
          child: TextButton.icon(
            onPressed: _saving ? null : () => _compare(i),
            icon: const Icon(Icons.compare_arrows),
            label: Text(l10n.previewCompare),
          ),
        ),
      ],
    );
  }

  /// „Vergleichen“ (ui-spec §5.9, T26).
  Future<void> _compare(int i) async {
    final take = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CompareSheet(
        fresh: _dives[i].toDive(diverId: ''),
        stored: _similar[i]!,
      ),
    );
    if (take == null || !mounted) return;
    setState(() => take ? _selected.add(i) : _selected.remove(i));
  }

  /// „Tauchplatz für Ausgewählte setzen“ (ui-spec §5.9, T25).
  Future<void> _chooseSite() async {
    final targets = {..._selected};
    final result = await showModalBottomSheet<({ChosenSite? site})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SiteSheet(
        count: targets.length,
        canRemove: targets.any((i) => _dives[i].siteName != null),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      for (final i in targets) {
        _dives[i] = _dives[i].withSite(result.site);
      }
    });
  }

  /// Batch partner assignment for selected dives in the preview (v1.3).
  Future<void> _choosePartners() async {
    final result = await showModalBottomSheet<List<Partner>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          _PartnersSheet(count: _selected.length, initial: _batchPartners),
    );
    if (result == null || !mounted) return;
    setState(() => _batchPartners = result);
  }

  /// Batch equipment assignment for selected dives in the preview (v1.3).
  Future<void> _chooseEquipment() async {
    final all = ref.read(equipmentListProvider).value ?? const <Equipment>[];
    if (all.isEmpty) return;
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _EquipmentSheet(
        count: _selected.length,
        all: all,
        initial: _batchEquipmentIds,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _batchEquipmentIds = result);
  }

  Widget _button(AppLocalizations l10n) {
    final count = _selected.length;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: FilledButton(
            onPressed: count == 0 || _saving ? null : _save,
            child: _saving
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : Text(
                    count == 0
                        ? l10n.previewNothing
                        : l10n.previewImport(count),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The sheet behind „Tauchplatz für Ausgewählte setzen“. Pops with the
/// chosen site, with `site: null` for „Tauchplatz entfernen“, or nothing.
class _SiteSheet extends StatefulWidget {
  const _SiteSheet({required this.count, required this.canRemove});

  final int count;
  final bool canRemove;

  @override
  State<_SiteSheet> createState() => _SiteSheetState();
}

class _SiteSheetState extends State<_SiteSheet> {
  final _name = TextEditingController();

  /// A tapped suggestion, as long as the text was not changed afterwards.
  ChosenSite? _chosen;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  ChosenSite? get _site => _chosen ?? ChosenSite.typed(_name.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final site = _site;
    // Above the keyboard and the system navigation bar.
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, bottom: 16 + bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.previewSiteTitle(widget.count),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SiteField(
                controller: _name,
                onChosen: (s) =>
                    setState(() => _chosen = ChosenSite.fromSuggestion(s)),
                onTyped: (_) => setState(() => _chosen = null),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: site == null
                      ? null
                      : () => Navigator.pop(context, (site: site)),
                  child: Text(l10n.previewSiteApply),
                ),
              ),
              if (widget.canRemove) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pop(context, (site: null as ChosenSite?)),
                    child: Text(l10n.previewSiteRemove),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PartnersSheet extends StatefulWidget {
  const _PartnersSheet({required this.count, required this.initial});

  final int count;
  final List<Partner> initial;

  @override
  State<_PartnersSheet> createState() => _PartnersSheetState();
}

class _PartnersSheetState extends State<_PartnersSheet> {
  final _controller = TextEditingController();
  late List<Partner> _chosen = [...widget.initial];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(left: 16, right: 16, bottom: 16 + bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.previewPartnersTitle(widget.count),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              PartnerField(
                controller: _controller,
                chosen: _chosen,
                onChanged: (next) => setState(() => _chosen = next),
                onTyped: () {},
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    final result = _controller.text.trim().isEmpty
                        ? _chosen
                        : withPartnerNamed(
                            _chosen,
                            _controller.text,
                            known: const [],
                          );
                    Navigator.pop(context, result);
                  },
                  child: Text(l10n.previewApply),
                ),
              ),
              if (_chosen.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, const <Partner>[]),
                    child: Text(l10n.previewClearSelection),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EquipmentSheet extends StatefulWidget {
  const _EquipmentSheet({
    required this.count,
    required this.all,
    required this.initial,
  });

  final int count;
  final List<Equipment> all;
  final Set<String> initial;

  @override
  State<_EquipmentSheet> createState() => _EquipmentSheetState();
}

class _EquipmentSheetState extends State<_EquipmentSheet> {
  late final Set<String> _chosen = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final defaults = {
      for (final e in widget.all)
        if (e.isDefault && e.id != null) e.id!,
    };
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.previewEquipmentTitle(widget.count),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (defaults.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ActionChip(
                  avatar: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(l10n.previewUseDefaultEquipment),
                  onPressed: () => setState(() {
                    _chosen
                      ..clear()
                      ..addAll(defaults);
                  }),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in widget.all)
                    CheckboxListTile(
                      value: _chosen.contains(e.id),
                      secondary: Icon(equipmentKindIcon(e.kind)),
                      title: Text(e.name),
                      subtitle: Text(equipmentKindLabel(l10n, e.kind)),
                      onChanged: e.id == null
                          ? null
                          : (on) => setState(
                              () => on == true
                                  ? _chosen.add(e.id!)
                                  : _chosen.remove(e.id!),
                            ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, {..._chosen}),
                child: Text(l10n.previewApply),
              ),
            ),
            if (_chosen.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 48,
                child: TextButton(
                  onPressed: () => Navigator.pop(context, const <String>{}),
                  child: Text(l10n.previewClearSelection),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
