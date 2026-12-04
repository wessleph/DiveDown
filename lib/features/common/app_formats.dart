import 'package:intl/intl.dart';

import '../../domain/units/unit_formatter.dart';
import '../../l10n/app_localizations.dart';

/// Number and date formats of the app language (ADR 0009, ui-spec §3).
/// Dates use the wall-clock fields of a dive's start as stored, never
/// toLocal() (ADR 0004).
extension AppFormats on AppLocalizations {
  /// `18,4 m` or `18.4 m`, `Luft`, `Air`, `Aire`.
  UnitFormatter get units =>
      UnitFormatter.metric(decimalSeparator: decimalSeparator, airName: gasAir);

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

  /// Whole numbers with grouping: `1.200`, `1,200`.
  NumberFormat get integerFormat => NumberFormat('#,##0', localeName);
}
