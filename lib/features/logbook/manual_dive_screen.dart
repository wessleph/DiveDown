import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/dive/dive_repository.dart';
import '../../domain/dive/manual_dive_draft.dart';
import '../../domain/equipment/equipment.dart';
import '../../domain/partner/partner.dart';
import '../../domain/sites/site_suggestions.dart';
import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../settings/equipment_edit_screen.dart';
import '../settings/equipment_texts.dart';
import '../common/hint_row.dart';
import '../common/save_failed_dialog.dart';
import 'dive_detail_screen.dart';
import 'dive_texts.dart';
import 'logbook_screen.dart';
import 'partner_field.dart';
import 'site_field.dart';
import '../common/app_formats.dart';
import '../common/dive_date_picker.dart';

/// Manuell eintragen / Bearbeiten (ui-spec §5.4).
class ManualDiveScreen extends ConsumerStatefulWidget {
  const ManualDiveScreen({super.key, this.diveId});

  static const newPath = '/logbook/new';
  static String editPathFor(String diveId) => '/logbook/dive/$diveId/edit';

  /// The dive to edit; null for a new one.
  final String? diveId;

  @override
  ConsumerState<ManualDiveScreen> createState() => _ManualDiveScreenState();
}

/// Text fields of the form, in screen order (site has no validation).
const _textFields = [
  ManualDiveField.duration,
  ManualDiveField.maxDepth,
  ManualDiveField.avgDepth,
  ManualDiveField.temperature,
  ManualDiveField.tankVolume,
  ManualDiveField.workingPressure,
  ManualDiveField.startPressure,
  ManualDiveField.endPressure,
  ManualDiveField.o2,
  ManualDiveField.weight,
];

class _ManualDiveScreenState extends ConsumerState<ManualDiveScreen> {
  final _controllers = {
    for (final f in _textFields) f: TextEditingController(),
  };
  final _focus = {for (final f in _textFields) f: FocusNode()};
  final _site = TextEditingController();
  final _notes = TextEditingController();

  /// Set once loaded; null while the dive is read.
  ManualDiveDraft? _initial;
  Dive? _original;
  late DateTime _start;
  WaterType? _waterType;
  int? _rating;

  /// The units of this form: the setting at the moment it was opened, until
  /// it is closed (ADR 0010, T76.9).
  UnitSystem _units = UnitSystem.metric;
  bool get _imperial => _units == UnitSystem.imperial;

  /// The tank size is in litres, not cubic feet (T77).
  bool _tankInLitres = true;

  /// Conditions (T40).
  WaterVisibility? _visibility;
  WaterCurrent? _current;
  Set<DiveKind> _kinds = {};

  /// „Zuletzt bei Elphinstone: Sicht gut · …“ for the current site (T40).
  LastConditions? _lastConditions;

  /// Selected equipment (ADR 0007); null until loaded.
  Set<String>? _equipment;

  /// Pieces of the edited dive that were deleted since (shown muted).
  List<Equipment> _deletedOnDive = const [];

  /// Who was there, and a name typed but not confirmed yet (T78).
  List<Partner> _partners = const [];
  final _partnerName = TextEditingController();

  /// „Zuletzt bei Elphinstone: 6 kg“ for the current site (T31.3).
  ({double weightKg, String siteName})? _lastWeight;
  int _hintRequest = 0;

  /// Catalogue link and position of the chosen site (ADR 0006); cleared as
  /// soon as the name is typed over.
  ({String? id, double? lat, double? lon}) _siteLink = _noLink;
  static const _noLink = (id: null, lat: null, lon: null);
  Map<ManualDiveField, ManualDiveError> _errors = const {};
  bool _submitted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [..._controllers.values, _site, _notes, _partnerName]) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    // Loaded before the app shows its first screen.
    final units = ref.read(unitSystemProvider).value ?? UnitSystem.metric;
    final ManualDiveDraft draft;
    if (widget.diveId case final id?) {
      final dive = await ref.read(diveRepositoryProvider).findById(id);
      if (dive == null || !mounted) return;
      _original = dive;
      draft = ManualDiveDraft.fromDive(
        dive,
        decimalSeparator: AppLocalizations.of(context).decimalSeparator,
        units: units,
      );
      _deletedOnDive = [
        for (final e in await ref.read(equipmentRepositoryProvider).forDive(id))
          if (e.deleted) e,
      ];
    } else {
      final now = clock.now();
      final defaults = await ref.read(equipmentListProvider.future);
      draft = ManualDiveDraft(
        units: units,
        tankInLitres: units == UnitSystem.metric,
        workingPressure: units == UnitSystem.metric
            ? ''
            : ManualDiveDraft.suggestedWorkingPressure,
        start: DateTime(now.year, now.month, now.day, now.hour, now.minute),
        equipmentIds: {
          for (final e in defaults)
            if (e.isDefault) e.id!,
        },
      );
    }
    if (!mounted) return;
    setState(() {
      _initial = draft;
      _fill(draft);
    });
    _refreshWeightHint();
  }

  /// Looks up the lead of the last dive at the current site.
  Future<void> _refreshWeightHint() async {
    final request = ++_hintRequest;
    final repo = ref.read(diveRepositoryProvider);
    final diverFuture = _original?.diverId != null
        ? Future.value(_original!.diverId)
        : ref.read(activeDiverProvider.future).then((d) => d?.id);
    final diver = await diverFuture;
    if (!mounted || request != _hintRequest) return;
    final site = _site.text.trim();
    final last = diver == null || (site.isEmpty && _siteLink.id == null)
        ? null
        : await repo.lastWeightAt(
            diver,
            siteName: site,
            siteCatalogueId: _siteLink.id,
            excludeDiveId: _original?.id,
          );
    if (!mounted || request != _hintRequest) return;
    final conditions = diver == null || (site.isEmpty && _siteLink.id == null)
        ? null
        : await repo.lastConditionsAt(
            diver,
            siteName: site,
            siteCatalogueId: _siteLink.id,
            excludeDiveId: _original?.id,
          );
    if (!mounted || request != _hintRequest) return;
    setState(() {
      _lastWeight = last;
      _lastConditions = conditions;
    });
  }

  void _fill(ManualDiveDraft d) {
    final texts = {
      ManualDiveField.duration: d.duration,
      ManualDiveField.maxDepth: d.maxDepth,
      ManualDiveField.avgDepth: d.avgDepth,
      ManualDiveField.temperature: d.temperature,
      ManualDiveField.tankVolume: d.tankVolume,
      ManualDiveField.workingPressure: d.workingPressure,
      ManualDiveField.startPressure: d.startPressure,
      ManualDiveField.endPressure: d.endPressure,
      ManualDiveField.o2: d.o2,
      ManualDiveField.weight: d.weight,
    };
    for (final MapEntry(:key, :value) in texts.entries) {
      _controllers[key]!.text = value;
    }
    _units = d.units;
    _tankInLitres = d.tankInLitres;
    _site.text = d.siteName;
    _siteLink = (id: d.siteCatalogueId, lat: d.siteLat, lon: d.siteLon);
    _notes.text = d.notes;
    _start = d.start;
    _waterType = d.waterType;
    _rating = d.rating;
    _visibility = d.visibility;
    _current = d.current;
    _kinds = {...d.kinds};
    _equipment = d.equipmentIds == null ? null : {...d.equipmentIds!};
    _partners = d.partners ?? const [];
  }

  ManualDiveDraft get _draft {
    String t(ManualDiveField f) => _controllers[f]!.text;
    return ManualDiveDraft(
      units: _units,
      siteName: _site.text,
      siteCatalogueId: _siteLink.id,
      siteLat: _siteLink.lat,
      siteLon: _siteLink.lon,
      start: _start,
      duration: t(ManualDiveField.duration),
      maxDepth: t(ManualDiveField.maxDepth),
      avgDepth: t(ManualDiveField.avgDepth),
      temperature: t(ManualDiveField.temperature),
      tankInLitres: _tankInLitres,
      tankVolume: t(ManualDiveField.tankVolume),
      workingPressure: t(ManualDiveField.workingPressure),
      startPressure: t(ManualDiveField.startPressure),
      endPressure: t(ManualDiveField.endPressure),
      o2: t(ManualDiveField.o2),
      weight: t(ManualDiveField.weight),
      equipmentIds: _equipment == null ? null : {..._equipment!},
      partners: _partners,
      visibility: _visibility,
      current: _current,
      kinds: {..._kinds},
      waterType: _waterType,
      notes: _notes.text,
      rating: _rating,
    );
  }

  bool get _dirty {
    final a = _initial;
    if (a == null) return false;
    final b = _draft;
    return a.siteName != b.siteName ||
        a.siteCatalogueId != b.siteCatalogueId ||
        a.start != b.start ||
        a.duration != b.duration ||
        a.maxDepth != b.maxDepth ||
        a.avgDepth != b.avgDepth ||
        a.temperature != b.temperature ||
        a.tankVolume != b.tankVolume ||
        // Without a size it is not stored.
        (b.tankVolume.trim().isNotEmpty &&
            a.workingPressure != b.workingPressure) ||
        a.startPressure != b.startPressure ||
        a.endPressure != b.endPressure ||
        a.o2 != b.o2 ||
        a.weight != b.weight ||
        !_sameSet(a.equipmentIds, b.equipmentIds) ||
        !_sameSet(_people(a), _people(b)) ||
        _partnerName.text.trim().isNotEmpty ||
        a.waterType != b.waterType ||
        a.visibility != b.visibility ||
        a.current != b.current ||
        a.kinds.length != b.kinds.length ||
        !a.kinds.containsAll(b.kinds) ||
        a.notes != b.notes ||
        a.rating != b.rating;
  }

  /// Someone new has no id, only a name.
  static Set<String> _people(ManualDiveDraft d) => {
    for (final p in d.partners ?? const <Partner>[]) p.id ?? 'new: ${p.name}',
  };

  static bool _sameSet(Set<String>? a, Set<String>? b) =>
      (a ?? const {}).length == (b ?? const {}).length &&
      (a ?? const {}).containsAll(b ?? const {});

  void _siteChosen(SiteSuggestion s) {
    _siteLink = switch (s) {
      OwnSiteSuggestion(:final site) => (
        id: site.catalogueId,
        lat: site.lat,
        lon: site.lon,
      ),
      CatalogueSiteSuggestion(:final site) => (
        id: site.id,
        lat: site.lat,
        lon: site.lon,
      ),
      NewSiteSuggestion() => _noLink,
    };
    _changed();
    _refreshWeightHint();
  }

  void _siteTyped(String _) {
    _siteLink = _noLink;
    _changed();
    _refreshWeightHint();
  }

  /// Rebuilds for the dirty state and, after the first save, inline errors.
  void _changed() => setState(() {
    if (_submitted) _errors = _draft.validate(original: _original);
  });

  /// A name still in the field counts as confirmed (T78.8).
  void _confirmPartnerName() {
    if (_partnerName.text.trim().isEmpty) return;
    _partners = withPartnerNamed(
      _partners,
      _partnerName.text,
      known: ref.read(recentPartnersProvider).value ?? const [],
    );
    _partnerName.clear();
  }

  Future<void> _save() async {
    _confirmPartnerName();
    final errors = _draft.validate(original: _original);
    setState(() {
      _submitted = true;
      _errors = errors;
    });
    if (errors.isNotEmpty) {
      _focus[errors.keys.first]?.requestFocus();
      return;
    }

    setState(() => _saving = true);
    final SaveDiveResult result;
    final repo = ref.read(diveRepositoryProvider);
    final diverFuture = _original?.diverId != null
        ? Future.value(_original!.diverId)
        : ref.read(activeDiverProvider.future).then((d) => d!.id!);
    try {
      final diverId = await diverFuture;
      if (!mounted) return;
      result = await repo.save(
        _draft.toDive(diverId: diverId, original: _original),
      );
    } on Object catch (error) {
      // The input stays; „Speichern“ works again (K10, T46.9).
      if (!mounted) return;
      setState(() => _saving = false);
      await showSaveFailed(context, ref, error);
      return;
    }
    if (!mounted) return;
    ref.refreshDives(diveId: result.dive.id);

    _initial = _draft; // nothing left to discard
    context.go(
      _original == null
          ? LogbookScreen.path
          : DiveDetailScreen.pathFor(result.dive.id!),
    );
  }

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.discardTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final now = clock.now();
    final picked = await showDiveDatePicker(
      context: context,
      initialDate: _start.isAfter(now) ? now : _start,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    _start = _withDate(_start, picked);
    _changed();
  }

  Future<void> _pickTime() async {
    final picked = await showDiveTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _start.hour, minute: _start.minute),
    );
    if (picked == null || !mounted) return;
    _start = _withTime(_start, picked.hour, picked.minute);
    _changed();
  }

  /// Keeps the UTC flag of [start], so edited wall-clock times stay put.
  static DateTime _withDate(DateTime start, DateTime d) => start.isUtc
      ? DateTime.utc(d.year, d.month, d.day, start.hour, start.minute)
      : DateTime(d.year, d.month, d.day, start.hour, start.minute);

  static DateTime _withTime(DateTime start, int hour, int minute) => start.isUtc
      ? DateTime.utc(start.year, start.month, start.day, hour, minute)
      : DateTime(start.year, start.month, start.day, hour, minute);

  String _errorText(AppLocalizations l10n, ManualDiveError e) => switch (e) {
    ManualDiveError.required => l10n.errorRequired,
    ManualDiveError.notANumber => l10n.errorNotANumber,
    ManualDiveError.dateInFuture => l10n.errorDateInFuture,
    ManualDiveError.durationOutOfRange => l10n.errorDuration,
    ManualDiveError.depthOutOfRange =>
      _imperial ? l10n.errorDepthImperial : l10n.errorDepth,
    ManualDiveError.avgDepthAboveMax => l10n.errorAvgDepthAboveMax,
    ManualDiveError.temperatureOutOfRange =>
      _imperial ? l10n.errorTemperatureImperial : l10n.errorTemperature,
    ManualDiveError.volumeOutOfRange =>
      _tankInLitres ? l10n.errorVolume : l10n.errorVolumeImperial,
    ManualDiveError.volumeNotPositive => l10n.errorVolumeNotPositive,
    ManualDiveError.workingPressureOutOfRange => l10n.errorWorkingPressure,
    ManualDiveError.pressureOutOfRange =>
      _imperial ? l10n.errorPressureImperial : l10n.errorPressure,
    ManualDiveError.endPressureNotBelowStart => l10n.errorEndPressure,
    ManualDiveError.o2OutOfRange => l10n.errorO2,
    ManualDiveError.weightOutOfRange =>
      _imperial ? l10n.errorWeightImperial : l10n.errorWeight,
  };

  /// „Zuletzt bei Elphinstone: 6 kg · Übernehmen“, unless the field already
  /// has that value (ui-spec §5.4).
  Widget? _weightHint(AppLocalizations l10n) {
    final last = _lastWeight;
    if (last == null) return null;
    final units = l10n.unitFormatter(_units);
    final number = units.trim(units.fromSi(Quantity.weight, last.weightKg), 1);
    double? parse(String text) =>
        double.tryParse(text.trim().replaceAll(',', '.'));
    final field = _controllers[ManualDiveField.weight]!;
    if (parse(field.text) == parse(number)) return null;
    final colors = Theme.of(context).extension<DiveColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: HintRow(
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: Icon(Icons.history, size: 18, color: colors.onSurfaceMuted),
        ),
        text: Text(
          l10n.weightLastAt(last.siteName, units.weight(last.weightKg)),
          style: TextStyle(color: colors.onSurfaceMuted),
        ),
        action: TextButton(
          onPressed: () {
            field.text = number;
            _changed();
          },
          child: Text(l10n.weightApply),
        ),
      ),
    );
  }

  /// Visibility, current and kinds as chips, with the hint from the last
  /// dive at the site (ui-spec §5.4, T40).
  Widget _conditions(AppLocalizations l10n) {
    final theme = Theme.of(context);
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title(l10n.fieldVisibility),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in WaterVisibility.values)
              ChoiceChip(
                label: Text(visibilityLabel(l10n, v, _units)),
                selected: _visibility == v,
                onSelected: (on) {
                  _visibility = on ? v : null;
                  _changed();
                },
              ),
          ],
        ),
        title(l10n.fieldCurrent),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in WaterCurrent.values)
              ChoiceChip(
                label: Text(currentLabel(l10n, c)),
                selected: _current == c,
                onSelected: (on) {
                  _current = on ? c : null;
                  _changed();
                },
              ),
          ],
        ),
        title(l10n.fieldDiveKinds),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final k in DiveKind.values)
              FilterChip(
                label: Text(diveKindLabel(l10n, k)),
                selected: _kinds.contains(k),
                onSelected: (on) {
                  on ? _kinds.add(k) : _kinds.remove(k);
                  _changed();
                },
              ),
          ],
        ),
        ?_conditionsHint(l10n),
      ],
    );
  }

  /// „Zuletzt bei Elphinstone: Sicht gut · Strömung leicht · Riff“ ·
  /// „Übernehmen“, while none of the three is chosen (T40).
  Widget? _conditionsHint(AppLocalizations l10n) {
    final last = _lastConditions;
    if (last == null) return null;
    if (_visibility != null || _current != null || _kinds.isNotEmpty) {
      return null;
    }
    final text = [
      if (last.visibility case final v?) visibilityShort(l10n, v),
      if (last.current case final c?) currentShort(l10n, c),
      if (last.kinds.isNotEmpty)
        diveKindsText(l10n, last.kinds, separator: ', '),
    ].join(' · ');
    final colors = Theme.of(context).extension<DiveColors>()!;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: HintRow(
        leading: Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: Icon(Icons.history, size: 18, color: colors.onSurfaceMuted),
        ),
        text: Text(
          l10n.conditionsLastAt(last.siteName, text),
          style: TextStyle(color: colors.onSurfaceMuted),
        ),
        action: TextButton(
          onPressed: () {
            _visibility = last.visibility;
            _current = last.current;
            _kinds = {...last.kinds};
            _changed();
          },
          child: Text(l10n.weightApply),
        ),
      ),
    );
  }

  /// Filter chips for the equipment (ui-spec §5.4, T31.4).
  Widget _equipmentChips(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final live = ref.watch(equipmentListProvider).value ?? const [];
    final items = [
      ...live,
      for (final e in _deletedOnDive)
        if (_equipment?.contains(e.id) ?? false) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.fieldEquipment, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        if (items.isEmpty)
          HintRow(
            text: Text(l10n.equipmentNoneInForm),
            action: TextButton(
              onPressed: () => context.push(EquipmentEditScreen.newPath),
              child: Text(l10n.equipmentCreateLink),
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in items)
                FilterChip(
                  avatar: _equipment?.contains(e.id) ?? false
                      ? null
                      : Icon(equipmentKindIcon(e.kind), size: 18),
                  label: EquipmentName(e.name, deleted: e.deleted),
                  selected: _equipment?.contains(e.id) ?? false,
                  onSelected: (on) {
                    final next = {...?_equipment};
                    on ? next.add(e.id!) : next.remove(e.id);
                    _equipment = next;
                    _changed();
                  },
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loaded = _initial != null;

    Widget field(
      ManualDiveField f,
      String label, {
      bool required = false,
      bool decimal = false,
      bool signed = false,
    }) {
      final error = _errors[f];
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: _controllers[f],
          focusNode: _focus[f],
          keyboardType: decimal
              ? TextInputType.numberWithOptions(decimal: true, signed: signed)
              : TextInputType.number,
          textInputAction: TextInputAction.next,
          onChanged: (_) => _changed(),
          decoration: InputDecoration(
            labelText: required ? l10n.requiredField(label) : label,
            errorText: error == null ? null : _errorText(l10n, error),
            errorMaxLines: 3,
          ),
        ),
      );
    }

    Widget pickerField(
      String label,
      String value,
      VoidCallback onTap, {
      String? error,
    }) {
      return InkWell(
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: l10n.requiredField(label),
            errorText: error,
            errorMaxLines: 3,
          ),
          child: Text(value),
        ),
      );
    }

    final startError = _errors[ManualDiveField.start];

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          // Smaller rather than cut off with large text (T65.3).
          title: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              widget.diveId == null ? l10n.formNewTitle : l10n.formEditTitle,
            ),
          ),
        ),
        bottomNavigationBar: !loaded
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                    ),
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.save),
                  ),
                ),
              ),
        body: !loaded
            ? const SizedBox.shrink()
            : ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SiteField(
                      controller: _site,
                      onChosen: _siteChosen,
                      onTyped: _siteTyped,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SizedBox(
                        width: 160,
                        child: pickerField(
                          l10n.fieldDate,
                          l10n.dateFormat.format(_start),
                          _pickDate,
                          error: startError == null
                              ? null
                              : _errorText(l10n, startError),
                        ),
                      ),
                      SizedBox(
                        width: 160,
                        child: pickerField(
                          l10n.fieldStartTime,
                          l10n.timeFormat.format(_start),
                          _pickTime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  field(
                    ManualDiveField.duration,
                    l10n.fieldDuration,
                    required: true,
                  ),
                  field(
                    ManualDiveField.maxDepth,
                    _imperial ? l10n.fieldMaxDepthImperial : l10n.fieldMaxDepth,
                    required: true,
                    decimal: true,
                  ),
                  field(
                    ManualDiveField.avgDepth,
                    _imperial ? l10n.fieldAvgDepthImperial : l10n.fieldAvgDepth,
                    decimal: true,
                  ),
                  field(
                    ManualDiveField.temperature,
                    _imperial
                        ? l10n.fieldTemperatureImperial
                        : l10n.fieldTemperature,
                    decimal: true,
                    // Down to −5 °C: iOS shows the minus only so (T49.2).
                    signed: true,
                  ),
                  field(
                    ManualDiveField.tankVolume,
                    _tankInLitres
                        ? l10n.fieldTankVolume
                        : l10n.fieldTankVolumeImperial,
                    decimal: true,
                  ),
                  if (_imperial)
                    field(
                      ManualDiveField.workingPressure,
                      l10n.fieldWorkingPressure,
                    ),
                  field(
                    ManualDiveField.startPressure,
                    _imperial
                        ? l10n.fieldStartPressureImperial
                        : l10n.fieldStartPressure,
                  ),
                  field(
                    ManualDiveField.endPressure,
                    _imperial
                        ? l10n.fieldEndPressureImperial
                        : l10n.fieldEndPressure,
                  ),
                  field(ManualDiveField.o2, l10n.fieldO2),
                  field(
                    ManualDiveField.weight,
                    _imperial ? l10n.fieldWeightImperial : l10n.fieldWeight,
                    decimal: true,
                  ),
                  ?_weightHint(l10n),
                  _equipmentChips(l10n),
                  const SizedBox(height: 12),
                  PartnerField(
                    controller: _partnerName,
                    chosen: _partners,
                    onChanged: (people) {
                      _partners = people;
                      _changed();
                    },
                    onTyped: _changed,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.fieldWaterType,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  SegmentedButton<WaterType>(
                    emptySelectionAllowed: true,
                    showSelectedIcon: false,
                    segments: [
                      for (final w in WaterType.values)
                        ButtonSegment(
                          value: w,
                          label: Text(waterTypeLabel(l10n, w)),
                        ),
                    ],
                    selected: {?_waterType},
                    onSelectionChanged: (s) {
                      _waterType = s.firstOrNull;
                      _changed();
                    },
                  ),
                  _conditions(l10n),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _notes,
                    minLines: 3,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => _changed(),
                    decoration: InputDecoration(labelText: l10n.fieldNotes),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.fieldRating,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: l10n.ratingStars(i),
                          isSelected: (_rating ?? 0) >= i,
                          icon: const Icon(Icons.star_border),
                          selectedIcon: const Icon(Icons.star),
                          onPressed: () {
                            // Tapping the current rating again clears it.
                            _rating = _rating == i ? null : i;
                            _changed();
                          },
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
