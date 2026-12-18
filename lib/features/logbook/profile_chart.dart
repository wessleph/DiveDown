import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/dive.dart';
import '../../domain/metrics/air_profile.dart';
import '../../domain/metrics/sac_calculator.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units/depth_axis.dart';
import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';
import 'dive_texts.dart';
import 'profile_axes.dart';
import 'time_window.dart';
import '../common/app_formats.dart';

/// `m:ss` from seconds, e.g. „23:00“.
String clockText(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// Chips over the plot are [ProfileLayer]s (ui-spec §6, T37): no NDL, most
/// computers send none. The choice is remembered for all dives (T38).

/// Profile with layer chips, a plot that follows taps and drags, and the
/// value panel for the chosen moment (ui-spec §6).
///
/// The plot (`ValueKey('profile-plot')`) maps the visible time range (the
/// whole dive unless zoomed) onto its full width; the panel has
/// `ValueKey('profile-values')`.
/// The first sample of every minute, for the minute table (T49.8): also
/// for samples at odd intervals (Apple Watch, FIT), not only those on a
/// full minute.
List<DiveSample> minuteRows(List<DiveSample> samples) {
  final rows = <DiveSample>[];
  var minute = -1;
  for (final s in samples) {
    final m = s.timeS ~/ 60;
    if (m != minute) {
      rows.add(s);
      minute = m;
    }
  }
  return rows;
}

class ProfileChart extends ConsumerStatefulWidget {
  const ProfileChart({
    super.key,
    required this.dive,
    required this.onEdit,
    this.onFullscreen,
    this.fullscreen = false,
    this.header,
  });

  final Dive dive;

  /// Opens the form, for „Start- und Enddruck eintragen“.
  final VoidCallback onEdit;

  /// Shows „Vollbild“ next to „Als Tabelle anzeigen“ (T27).
  final VoidCallback? onFullscreen;

  /// Full-screen layout: plot over the full height, values beside it,
  /// two fingers zoom and move the time axis, double tap resets (T27).
  final bool fullscreen;

  /// Full screen: „Schließen“ and the title, left of the layer chips.
  final Widget? header;

  @override
  ConsumerState<ProfileChart> createState() => _ProfileChartState();
}

class _ProfileChartState extends ConsumerState<ProfileChart> {
  static const _plotKey = ValueKey('profile-plot');
  static const _plotHeight = 210.0;
  static const _leftAxis = 36.0;

  late AirProfile _air;
  late List<DiveSample> _samples;
  late int _index;

  /// The event the last tap landed next to; its text shows in the value
  /// panel (ui-spec §6, T52.2).
  DiveEvent? _event;

  /// How close a tap must be to an event marker to pick it.
  static const _eventReach = 16.0;

  /// The visible time range; the whole dive unless zoomed (T27).
  late TimeWindow _window;
  TimeWindow? _gestureStart;
  double _gestureFocus = 0;

  /// Fingers on the full-screen plot.
  int _pointers = 0;

  bool _hasPulse = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void didUpdateWidget(ProfileChart old) {
    super.didUpdateWidget(old);
    if (old.dive != widget.dive) _prepare();
  }

  void _prepare() {
    _samples = widget.dive.samples;
    _air = AirProfile(widget.dive);
    _hasPulse = _samples.any((s) => s.heartRate != null);
    _index = 0;
    _event = null;
    for (var i = 1; i < _samples.length; i++) {
      if (_samples[i].depthM > _samples[_index].depthM) _index = i;
    }
    _window = TimeWindow.full(math.max(1, _endS));
  }

  /// The layers this dive can show.
  List<ProfileLayer> get _available => [
    ProfileLayer.temperature,
    // Without any pressure the chip would switch nothing on.
    if (_air.at(0).missing == null) ProfileLayer.pressure,
    if (_measured) ProfileLayer.consumption,
    if (_hasPulse) ProfileLayer.pulse,
  ];

  /// The layers that are on: the remembered ones this dive has, else
  /// temperature and pressure. Apple Watch dives have no pressure; the pulse
  /// takes its place (T6.11, T38). Only the remembered choice counts, so
  /// the detail and the full screen always agree (review W1).
  List<ProfileLayer> _layersOn(List<ProfileLayer>? saved) {
    final available = _available;
    final wanted =
        saved ?? const [ProfileLayer.temperature, ProfileLayer.pressure];
    final on = <ProfileLayer>[];
    for (final l in wanted) {
      final layer =
          l == ProfileLayer.pressure &&
              !available.contains(l) &&
              _hasPulse &&
              !wanted.contains(ProfileLayer.pulse)
          ? ProfileLayer.pulse
          : l;
      if (available.contains(layer) && !on.contains(layer)) on.add(layer);
    }
    return on.take(2).toList();
  }

  int get _endS =>
      _samples.isEmpty ? widget.dive.durationS : _samples.last.timeS;

  bool get _measured => _air.at(0).source == AirSource.measured;

  void _pick(double dx, double width) {
    if (_samples.isEmpty || width <= 0) return;
    var t = _window.timeAt((dx / width).clamp(0.0, 1.0));
    // A tap next to an event marker jumps onto the event (T52.2).
    final reachS = _eventReach / width * _window.lengthS;
    DiveEvent? event;
    for (final e in widget.dive.events) {
      // Zoomed: what cannot be seen cannot be picked (T54.6).
      if (e.timeS < _window.startS || e.timeS > _window.endS) continue;
      final off = (e.timeS - t).abs();
      if (off <= reachS && (event == null || off < (event.timeS - t).abs())) {
        event = e;
      }
    }
    if (event != null) t = event.timeS.toDouble();
    final best = _nearestSample(t);
    if (best != _index || event != _event) {
      setState(() {
        _index = best;
        _event = event;
      });
    }
  }

  int _nearestSample(num t) {
    var best = 0;
    for (var i = 1; i < _samples.length; i++) {
      if ((_samples[i].timeS - t).abs() < (_samples[best].timeS - t).abs()) {
        best = i;
      }
    }
    return best;
  }

  /// The picked event and the others at the same sample, each kind once
  /// (T54.5).
  List<DiveEvent> get _pickedEvents {
    final picked = _event;
    if (picked == null) return const [];
    final types = <String>{};
    return [
      for (final e in [picked, ...widget.dive.events])
        if (_nearestSample(e.timeS) == _index && types.add(e.type)) e,
    ];
  }

  void _scaleStart(ScaleStartDetails d, double width) {
    _gestureStart = _window;
    _gestureFocus = width <= 0 ? 0 : (d.localFocalPoint.dx - _leftAxis) / width;
  }

  void _scaleUpdate(ScaleUpdateDetails d, double width) {
    final start = _gestureStart;
    if (start == null || width <= 0) return;
    if (d.pointerCount < 2) {
      _pick(d.localFocalPoint.dx - _leftAxis, width);
      return;
    }
    // Keep the moment that was under the fingers under them now.
    final focus = (d.localFocalPoint.dx - _leftAxis) / width;
    final next = start
        .zoom(d.horizontalScale, _gestureFocus)
        .pan(_gestureFocus - focus);
    setState(() => _window = next);
  }

  void _toggle(ProfileLayer layer, AppLocalizations l10n) {
    final on = [..._layersOn(ref.read(profileLayersProvider).value)];
    if (!on.remove(layer)) {
      on.add(layer);
      if (on.length > 2) {
        final dropped = on.removeAt(0);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(l10n.profileAxesLimit(_label(dropped, l10n)))),
        );
      }
    }
    ref.read(profileLayersProvider.notifier).set(on).catchError((Object _) {});
  }

  String _label(ProfileLayer layer, AppLocalizations l10n) => switch (layer) {
    ProfileLayer.temperature => l10n.chipTemperature,
    ProfileLayer.pressure => _measured ? l10n.chipAir : l10n.chipAirEstimated,
    ProfileLayer.consumption => l10n.chipSac,
    ProfileLayer.pulse => l10n.chipPulse,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final estimatedProfile = _samples.length < 2;
    final air = _samples.isEmpty ? null : _air.at(_samples[_index].timeS);
    final hasAir = air != null && air.missing == null;
    final layers = _available;
    final on = _layersOn(ref.watch(profileLayersProvider).value);
    final deepest = _samples.isEmpty ? null : _samples[_deepestIndex()];

    final chipList = [
      for (final layer in layers)
        FilterChip(
          label: Text(_label(layer, l10n)),
          selected: on.contains(layer),
          onSelected: (_) => _toggle(layer, l10n),
          // On/off by a tick too, not by colour alone (T50.13, ui-spec §7).
          showCheckmark: true,
        ),
    ];
    final chips = Semantics(
      label: l10n.chipLayersSpoken,
      container: true,
      // Full screen: one line that moves sideways, so the chips take no
      // height from the profile (T64.1).
      child: widget.fullscreen
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(spacing: 8, children: chipList),
            )
          : Wrap(spacing: 8, runSpacing: 8, children: chipList),
    );

    final units = context.units;
    final rightAxis = switch (units.system) {
      UnitSystem.metric => profileRightAxis,
      UnitSystem.imperial => profileRightAxisImperial,
    };
    final plot = Semantics(
      label: l10n.profileSemantics(
        context.units.depth(widget.dive.maxDepthM),
        context.units.duration(deepest?.timeS ?? 0),
        context.units.duration(widget.dive.durationS),
      ),
      excludeSemantics: true,
      container: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final plotWidth = constraints.maxWidth - _leftAxis - rightAxis;
          void pick(Offset local) => _pick(local.dx - _leftAxis, plotWidth);
          final painted = Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _ProfilePainter(
                    dive: widget.dive,
                    air: _air,
                    colors: colors,
                    grid: colors.outline,
                    labels: theme.textTheme.labelSmall!.copyWith(
                      color: colors.onSurfaceMuted,
                    ),
                    left: _leftAxis,
                    right: rightAxis,
                    from: _window.startS,
                    to: _window.endS,
                    cursor: estimatedProfile ? null : _index,
                    temperature: on.contains(ProfileLayer.temperature),
                    airLayer: on.contains(ProfileLayer.pressure),
                    sac: on.contains(ProfileLayer.consumption),
                    pulse: on.contains(ProfileLayer.pulse),
                    cursorColor: theme.colorScheme.onSurface,
                    background: theme.colorScheme.surface,
                    eventColor: theme.colorScheme.primary,
                    warningColor: theme.colorScheme.error,
                    units: units,
                  ),
                ),
              ),
              Positioned(
                left: _leftAxis,
                right: rightAxis,
                top: 0,
                bottom: 0,
                child: const SizedBox.expand(key: _plotKey),
              ),
            ],
          );
          return widget.fullscreen
              // A tap would wait for the double tap to lose; the first
              // finger going down picks the moment right away.
              ? Listener(
                  onPointerDown: (e) {
                    if (++_pointers == 1) pick(e.localPosition);
                  },
                  onPointerUp: (_) => _pointers--,
                  onPointerCancel: (_) => _pointers--,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: () => setState(
                      () => _window = TimeWindow.full(math.max(1, _endS)),
                    ),
                    onScaleStart: (d) => _scaleStart(d, plotWidth),
                    onScaleUpdate: (d) => _scaleUpdate(d, plotWidth),
                    onScaleEnd: (_) => _gestureStart = null,
                    child: painted,
                  ),
                )
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => pick(d.localPosition),
                  onHorizontalDragStart: (d) => pick(d.localPosition),
                  onHorizontalDragUpdate: (d) => pick(d.localPosition),
                  child: painted,
                );
        },
      ),
    );

    final values = estimatedProfile
        ? <Widget>[
            Text(
              l10n.estimatedProfile,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ]
        : <Widget>[
            _ValuePanel(
              sample: _samples[_index],
              events: _pickedEvents,
              dive: widget.dive,
              air: air!,
              onEdit: widget.onEdit,
            ),
            const SizedBox(height: 6),
            Text(
              hasAir && air.source == AirSource.estimated
                  ? l10n.profileDisclaimerEstimated
                  : l10n.profileDisclaimer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            ),
          ];

    if (widget.fullscreen) {
      final range = _window.isFull
          ? null
          : Text(
              l10n.profileRange(
                clockText(_window.startS.round()),
                clockText(_window.endS.round()),
              ),
              key: const ValueKey('profile-range'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceMuted,
              ),
            );
      final graph = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?range,
          Expanded(child: plot),
        ],
      );
      final panel = SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: values,
        ),
      );
      final body = LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth > constraints.maxHeight
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: graph),
                  const SizedBox(width: 12),
                  SizedBox(width: 300, child: panel),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 3, child: graph),
                  const SizedBox(height: 8),
                  Expanded(flex: 2, child: panel),
                ],
              ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (widget.header case final header?)
                Expanded(flex: 2, child: header),
              if (!estimatedProfile) ...[
                const SizedBox(width: 8),
                Expanded(flex: 3, child: chips),
              ],
            ],
          ),
          Expanded(child: body),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!estimatedProfile) chips,
        const SizedBox(height: 4),
        SizedBox(height: _plotHeight, child: plot),
        if (!estimatedProfile) const SizedBox(height: 8),
        ...values,
        if (!estimatedProfile)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton(
                onPressed: () => _showTable(context),
                child: Text(l10n.profileShowTable),
              ),
              if (widget.onFullscreen case final open?)
                TextButton.icon(
                  onPressed: open,
                  icon: const Icon(Icons.open_in_full),
                  label: Text(l10n.profileFullscreen),
                ),
            ],
          ),
      ],
    );
  }

  int _deepestIndex() {
    var best = 0;
    for (var i = 1; i < _samples.length; i++) {
      if (_samples[i].depthM > _samples[best].depthM) best = i;
    }
    return best;
  }

  void _showTable(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = minuteRows(_samples);
    // Only columns with values (T55.5).
    final columns = <(String, String Function(DiveSample))>[
      (l10n.valueTime, (s) => clockText(s.timeS)),
      (l10n.valueDepth, (s) => context.units.depth(s.depthM)),
      if (rows.any((s) => s.temperatureC != null))
        (
          l10n.valueTemperature,
          (s) => switch (s.temperatureC) {
            final t? => context.units.temperature(t),
            null => '',
          },
        ),
      if (rows.any((s) => _air.at(s.timeS).pressureBar != null))
        (
          _measured ? l10n.chipAir : l10n.chipAirEstimated,
          (s) => switch (_air.at(s.timeS).pressureBar) {
            final p? => context.units.pressure(p),
            null => '',
          },
        ),
      if (rows.any((s) => s.heartRate != null))
        (
          l10n.valuePulse,
          (s) => s.heartRate == null ? '' : '${s.heartRate} /min',
        ),
    ];
    // Five columns still fit on 375 dp, four on 320 dp.
    final gap = columns.length > 4 ? 8.0 : 14.0;
    // Read as one line with the headings (T56.2): the first cell speaks
    // for the row, the others stay silent.
    TableRow row(List<String> cells, {TextStyle? style, String? spoken}) =>
        TableRow(
          children: [
            for (final (i, cell) in cells.indexed)
              Semantics(
                label: i == 0 ? spoken : null,
                excludeSemantics: true,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    top: 4,
                    bottom: 4,
                    end: i == cells.length - 1 ? 0 : gap,
                  ),
                  child: Text(cell, style: style, softWrap: false),
                ),
              ),
          ],
        );
    String spoken(DiveSample s) => [
      for (final (heading, value) in columns)
        if (value(s) case final v when v.isNotEmpty) '$heading $v',
    ].join(', ');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        // All rows at once: at most a few hundred minutes.
        builder: (context, controller) => SingleChildScrollView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profileTableTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              // As wide as the texts need; with large text it can be moved
              // sideways instead of breaking words (T56.1).
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(),
                  children: [
                    row([
                      for (final (heading, _) in columns) heading,
                    ], style: Theme.of(context).textTheme.labelMedium),
                    for (final s in rows)
                      row([
                        for (final (_, value) in columns) value(s),
                      ], spoken: spoken(s)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The values of the chosen moment (ui-spec §6). Missing values are left
/// out instead of showing „—“.
class _ValuePanel extends StatelessWidget {
  const _ValuePanel({
    required this.sample,
    required this.events,
    required this.dive,
    required this.air,
    required this.onEdit,
  });

  final DiveSample sample;
  final List<DiveEvent> events;
  final Dive dive;
  final AirAtTime air;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final ambient = ambientPressureBar(sample.depthM, dive.waterType);
    final estimated = air.source == AirSource.estimated;
    String about(String v) => estimated ? l10n.valueAbout(v) : v;

    final cells = <(String, String)>[
      (l10n.valueTime, clockText(sample.timeS)),
      (l10n.valueDepth, context.units.depth(sample.depthM)),
      if (sample.temperatureC case final t?)
        (l10n.valueTemperature, context.units.temperatureFine(t)),
      if (sample.heartRate case final r?) (l10n.valuePulse, '$r /min'),
      if (sample.ndlS case final n?) (l10n.valueNdl, context.units.duration(n)),
      (l10n.valueAmbient, context.units.ambient(ambient)),
      if (air.litresPerMinuteNow case final now?)
        (l10n.valueAirNow, about(context.units.sac(now))),
    ];

    final tank = dive.tanks.where((t) => t.index == 0).firstOrNull;
    final label = theme.textTheme.labelSmall?.copyWith(
      color: colors.onSurfaceMuted,
      letterSpacing: 0.5,
    );
    final value = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w800,
    );

    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        key: const ValueKey('profile-values'),
        decoration: BoxDecoration(
          color: colors.surfaceRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.outline),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in events) ...[
                _EventLine(e),
                const SizedBox(height: 8),
              ],
              LayoutBuilder(
                builder: (context, constraints) {
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  final columns = scale > 1.5 ? 2 : 3;
                  final width =
                      (constraints.maxWidth - 10 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      for (final (l, v) in cells)
                        SizedBox(
                          width: width,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l, style: label),
                              Text(v, style: value),
                            ],
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              Divider(height: 1, color: colors.outline),
              const SizedBox(height: 6),
              ...switch (air) {
                AirAtTime(missing: AirMissing.pressure) => [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: onEdit,
                      child: Text(l10n.airEnterPressure),
                    ),
                  ),
                ],
                AirAtTime(missing: AirMissing.volume) => [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: onEdit,
                      child: Text(l10n.sacAddTankSize),
                    ),
                  ),
                ],
                AirAtTime(
                  :final double pressureBar,
                  :final double usedLitres,
                ) =>
                  [
                    _AirLine(
                      label: l10n.valueTankLeft,
                      value: about(context.units.pressure(pressureBar)),
                      color: colors.accent,
                    ),
                    _AirLine(
                      label: l10n.valueUsed,
                      value: about(context.units.usedGas(usedLitres)),
                      color: colors.accent,
                    ),
                    if (estimated &&
                        tank?.startPressureBar != null &&
                        tank?.endPressureBar != null &&
                        tank?.volumeL != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          l10n.airEstimateNote(
                            context.units.pressureRange(
                              tank!.startPressureBar!,
                              tank.endPressureBar!,
                            ),
                            context.units.volume(
                              tank.volumeL!,
                              workingPressureBar: tank.workingPressureBar,
                            ),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                  ],
                _ => const <Widget>[],
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _AirLine extends StatelessWidget {
  const _AirLine({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 8,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.extension<DiveColors>()!.onSurfaceMuted,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// The event at the picked moment, a warning with its triangle (T52.2).
class _EventLine extends StatelessWidget {
  const _EventLine(this.event);

  final DiveEvent event;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final warning = isWarningEvent(event.type);
    final text = eventLabel(l10n, event.type);
    return Semantics(
      label: warning ? l10n.eventWarningSpoken(text) : text,
      excludeSemantics: true,
      child: Row(
        children: [
          if (warning) ...[
            Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter({
    required this.dive,
    required this.air,
    required this.colors,
    required this.grid,
    required this.labels,
    required this.left,
    required this.right,
    required this.from,
    required this.to,
    required this.cursor,
    required this.temperature,
    required this.airLayer,
    required this.sac,
    required this.pulse,
    required this.cursorColor,
    required this.background,
    required this.eventColor,
    required this.warningColor,
    required this.units,
  });

  /// The setting „Einheiten“ and the decimal separator of the app language.
  final UnitFormatter units;
  final Dive dive;
  final AirProfile air;
  final DiveColors colors;
  final Color grid;
  final TextStyle labels;
  final double left;
  final double right;

  /// The visible time range in seconds (T27).
  final double from;
  final double to;
  final int? cursor;
  final bool temperature;
  final bool airLayer;
  final bool sac;
  final bool pulse;
  final Color cursorColor;
  final Color background;
  final Color eventColor;
  final Color warningColor;

  static const _top = 8.0;
  static const _bottom = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final samples = dive.samples;
    final estimated = samples.length < 2;
    final end = estimated ? dive.durationS : samples.last.timeS;
    if (end <= 0 || to <= from) return;
    final w = size.width - left - right;
    final h = size.height - _top - _bottom;
    final axis = depthAxis(dive.maxDepthM, units);
    double x(num t) => left + (t - from) / (to - from) * w;
    double y(num d) => _top + d / axis.scaleM * h;

    // Grid and depth labels.
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final (:depthM, :label) in axis.ticks) {
      final at = y(depthM);
      canvas.drawLine(Offset(left, at), Offset(left + w, at), gridPaint);
      _text(canvas, label, Offset(left - 4, at), right: true);
    }
    final minutes = (to - from) / 60;
    final tick = minutes <= 6
        ? 1
        : minutes <= 12
        ? 2
        : minutes <= 20
        ? 5
        : (minutes <= 60 ? 15 : 30);
    // Start after the left edge, so „0 min“ does not touch the depth labels.
    for (
      var m = (from / 60 / tick).floor() * tick + tick;
      m * 60 <= to;
      m += tick
    ) {
      _text(
        canvas,
        '$m min',
        Offset(x(m * 60), size.height - _bottom / 2 + 2),
        center: true,
      );
    }

    // Curves only over the plot and the right axis when zoomed.
    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(left - 6, 0, w + right + 6, size.height));

    // Depth.
    final points = estimated
        ? [
            Offset(x(0), y(0)),
            Offset(x(end * 0.05), y(dive.maxDepthM)),
            Offset(x(end * 0.95), y(dive.maxDepthM)),
            Offset(x(end), y(0)),
          ]
        : [for (final s in samples) Offset(x(s.timeS), y(s.depthM))];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)
      ..lineTo(points.last.dx, y(0))
      ..lineTo(points.first.dx, y(0))
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.depth.withValues(alpha: 0.05),
            colors.depth.withValues(alpha: 0.42),
          ],
        ).createShader(Rect.fromLTWH(left, _top, w, h)),
    );
    final depthPaint = Paint()
      ..color = colors.depth
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    if (estimated) {
      _dashed(canvas, line, depthPaint);
      canvas.restore();
      return;
    }
    canvas.drawPath(line, depthPaint);

    // Right axes: temperature, air, SAC, pulse (at most two are on). The
    // labels come last, so they can make room for each other (T55.2).
    ({double lo, double hi})? temperatureRange;
    double? pressureMax;
    double? sacMax;
    ({int lo, int hi})? pulseRange;
    if (temperature) {
      final temps = [
        for (final s in samples)
          if (s.temperatureC case final t?) (s.timeS, t),
      ];
      if (temps.isNotEmpty) {
        final lo = temps.map((e) => e.$2).reduce(math.min).floorToDouble() - 1;
        final hi = temps.map((e) => e.$2).reduce(math.max).ceilToDouble() + 1;
        double ty(double t) => _top + (hi - t) / (hi - lo) * h * 0.5;
        final path = Path();
        for (final (i, (t, v)) in temps.indexed) {
          i == 0 ? path.moveTo(x(t), ty(v)) : path.lineTo(x(t), ty(v));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = colors.temperature
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        temperatureRange = (lo: lo, hi: hi);
      }
    }
    final start = air.at(0);
    if (airLayer && start.pressureBar != null) {
      // Worked out once for the scale and the curve (T56.3).
      final bars = [for (final s in samples) air.at(s.timeS).pressureBar!];
      final top = bars.fold(math.max(start.pressureBar!, 1.0), math.max);
      double py(double p) => _top + (1 - p / top) * h;
      final path = Path();
      for (final (i, s) in samples.indexed) {
        i == 0
            ? path.moveTo(x(s.timeS), py(bars[i]))
            : path.lineTo(x(s.timeS), py(bars[i]));
      }
      final paint = Paint()
        ..color = colors.pressure
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      start.source == AirSource.estimated
          ? _dashed(canvas, path, paint)
          : canvas.drawPath(path, paint);
      pressureMax = top;
    }
    if (sac && start.source == AirSource.measured) {
      // Step line over fixed one-minute segments (ui-spec §6, T7.3).
      final segments = const SacCalculator().segments(dive);
      if (segments.isNotEmpty) {
        final hi = math.max(
          1.0,
          segments.map((e) => e.litresPerMinute).reduce(math.max),
        );
        double py(double r) => _top + (1 - r / hi) * h * 0.6 + h * 0.4;
        final path = Path();
        for (final (i, seg) in segments.indexed) {
          final y = py(seg.litresPerMinute);
          i == 0
              ? path.moveTo(x(seg.startS), y)
              : path.lineTo(x(seg.startS), y);
          path.lineTo(x(seg.endS), y);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = colors.sac
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        sacMax = hi;
      }
    }

    // Heart rate in the lower half (Apple Watch, T6.11).
    if (pulse) {
      final rates = [
        for (final s in samples)
          if (s.heartRate case final r?) (s.timeS, r.toDouble()),
      ];
      if (rates.isNotEmpty) {
        final lo = (rates.map((e) => e.$2).reduce(math.min) / 10).floor() * 10;
        final hi = (rates.map((e) => e.$2).reduce(math.max) / 10).ceil() * 10;
        final span = math.max(10, hi - lo);
        double py(double r) => _top + h * 0.5 + (hi - r) / span * h * 0.5;
        final path = Path();
        for (final (i, (t, r)) in rates.indexed) {
          i == 0 ? path.moveTo(x(t), py(r)) : path.lineTo(x(t), py(r));
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        pulseRange = (lo: lo, hi: hi);
      }
    }
    for (final l in rightAxisLabels(
      height: h,
      temperature: temperatureRange,
      pressureMax: pressureMax,
      sacMax: sacMax,
      pulse: pulseRange,
      units: units,
    )) {
      _text(
        canvas,
        l.text,
        Offset(left + w + 4, _top + l.y),
        color: switch (l.curve) {
          AxisCurve.temperature => colors.temperature,
          AxisCurve.pressure => colors.pressure,
          AxisCurve.sac => colors.sac,
          AxisCurve.pulse => colors.accent,
        },
      );
    }

    // Event markers: warnings a triangle, the rest a dot, so the shape
    // tells them apart without colour (ui-spec §6, §7; T52.1).
    for (final e in dive.events) {
      // Zoomed: only what is in the visible part (T56.5).
      if (e.timeS < from || e.timeS > to) continue;
      final s = samples.lastWhere(
        (s) => s.timeS <= e.timeS,
        orElse: () => samples.first,
      );
      final at = Offset(x(e.timeS), y(s.depthM));
      if (isWarningEvent(e.type)) {
        final triangle = Path()
          ..moveTo(at.dx, at.dy - 5.5)
          ..lineTo(at.dx + 5, at.dy + 3.5)
          ..lineTo(at.dx - 5, at.dy + 3.5)
          ..close();
        // The edge sets the marker off from the curve (T54.3).
        canvas.drawPath(
          triangle,
          Paint()
            ..color = background
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 4,
        );
        canvas.drawPath(triangle, Paint()..color = warningColor);
      } else {
        canvas.drawCircle(at, 5.5, Paint()..color = background);
        canvas.drawCircle(at, 3.5, Paint()..color = eventColor);
      }
    }

    // Cursor.
    final c = cursor;
    if (c != null) {
      final s = samples[c];
      final cx = x(s.timeS);
      canvas.drawLine(
        Offset(cx, _top),
        Offset(cx, _top + h),
        Paint()
          ..color = cursorColor.withValues(alpha: 0.6)
          ..strokeWidth = 1,
      );
      canvas.drawCircle(
        Offset(cx, y(s.depthM)),
        6,
        Paint()..color = background,
      );
      canvas.drawCircle(
        Offset(cx, y(s.depthM)),
        4.5,
        Paint()..color = colors.depth,
      );
    }
    canvas.restore();
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 9) {
        canvas.drawPath(metric.extractPath(d, d + 5), paint);
      }
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    bool right = false,
    bool center = false,
    Color? color,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: labels.copyWith(color: color ?? labels.color, fontSize: 10),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = right
        ? at.dx - painter.width
        : (center ? at.dx - painter.width / 2 : at.dx);
    painter
      ..paint(canvas, Offset(dx, at.dy - painter.height / 2))
      // Frees the native paragraph at once, not at garbage collection.
      ..dispose();
  }

  @override
  bool shouldRepaint(_ProfilePainter old) =>
      old.dive != dive ||
      old.units.system != units.system ||
      old.units.decimalSeparator != units.decimalSeparator ||
      old.cursor != cursor ||
      old.from != from ||
      old.to != to ||
      old.temperature != temperature ||
      old.airLayer != airLayer ||
      old.sac != sac ||
      old.pulse != pulse ||
      old.colors != colors ||
      old.eventColor != eventColor ||
      old.warningColor != warningColor ||
      old.background != background;
}
