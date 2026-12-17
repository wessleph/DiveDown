import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';

/// Hands the setting „Einheiten“ (ADR 0010) to all screens below it.
class UnitSystemScope extends InheritedWidget {
  const UnitSystemScope({
    super.key,
    required this.system,
    required super.child,
  });

  final UnitSystem system;

  @override
  bool updateShouldNotify(UnitSystemScope old) => old.system != system;
}

/// The units to show: the setting „Einheiten“ with the number format of the
/// app language (ADR 0009, ADR 0010).
extension AppUnits on BuildContext {
  /// Metric without a [UnitSystemScope].
  UnitSystem get unitSystem =>
      dependOnInheritedWidgetOfExactType<UnitSystemScope>()?.system ??
      UnitSystem.metric;

  /// `18,4 m`, `18.4 m`, `60 ft`.
  UnitFormatter get units =>
      AppLocalizations.of(this).unitFormatter(unitSystem);
}

/// „Metrisch“, „Imperial“.
String unitSystemLabel(AppLocalizations l10n, UnitSystem system) =>
    switch (system) {
      UnitSystem.metric => l10n.unitsMetric,
      UnitSystem.imperial => l10n.unitsImperial,
    };

/// Number and date formats of the app language (ADR 0009, ui-spec §3).
/// Dates use the wall-clock fields of a dive's start as stored, never
/// toLocal() (ADR 0004).
extension AppFormats on AppLocalizations {
  /// For a fixed [system], e.g. in an open form (T76.9). Screens use
  /// `context.units`.
  UnitFormatter unitFormatter(UnitSystem system) => switch (system) {
    UnitSystem.metric => UnitFormatter.metric(
      decimalSeparator: decimalSeparator,
      airName: gasAir,
    ),
    UnitSystem.imperial => UnitFormatter.imperial(
      decimalSeparator: decimalSeparator,
      airName: gasAir,
    ),
  };

  /// `14.11.2026`, `14 Nov 2026`, `14/11/2026`.
  DateFormat get dateFormat => DateFormat(formatDate, localeName);

  /// `14.11.`, `14 Nov`, `14/11`.
  DateFormat get shortDateFormat => DateFormat(formatShortDate, localeName);

  /// `10:42`, the same in every language.
  DateFormat get timeFormat => DateFormat('HH:mm', localeName);

  /// `November 2026`, `noviembre de 2026`.
  DateFormat get monthFormat => DateFormat.yMMMM(localeName);

  /// `14. November`, `14 November`, `14 de noviembre` for screen readers.
  DateFormat get spokenDateFormat => DateFormat(formatSpokenDate, localeName);
}
