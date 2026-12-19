import 'dive.dart';

/// Filter criteria for searching and narrowing the logbook list (v1.3).
class DiveFilter {
  const DiveFilter({this.query = '', this.year, this.kind, this.minRating});

  final String query;
  final int? year;
  final DiveKind? kind;
  final int? minRating;

  bool get isActive =>
      query.trim().isNotEmpty ||
      year != null ||
      kind != null ||
      minRating != null;

  DiveFilter copyWith({
    String? query,
    int? year,
    bool clearYear = false,
    DiveKind? kind,
    bool clearKind = false,
    int? minRating,
    bool clearMinRating = false,
  }) => DiveFilter(
    query: query ?? this.query,
    year: clearYear ? null : (year ?? this.year),
    kind: clearKind ? null : (kind ?? this.kind),
    minRating: clearMinRating ? null : (minRating ?? this.minRating),
  );
}

/// Filters [dives] according to [filter]. Search matches site name, notes,
/// dive number, and partner names for each dive.
List<Dive> filterDives(
  List<Dive> dives,
  DiveFilter filter, {
  Map<String, List<String>> partnerNamesByDive = const {},
}) {
  if (!filter.isActive) return dives;
  final needle = filter.query.trim().toLowerCase();
  return [
    for (final d in dives)
      if (_matches(d, filter, needle, partnerNamesByDive)) d,
  ];
}

bool _matches(
  Dive dive,
  DiveFilter filter,
  String needle,
  Map<String, List<String>> partnerNamesByDive,
) {
  if (filter.year != null && dive.start.year != filter.year) return false;
  if (filter.kind != null && !dive.kinds.contains(filter.kind)) return false;
  if (filter.minRating != null && (dive.rating ?? 0) < filter.minRating!) {
    return false;
  }
  if (needle.isEmpty) return true;
  if (dive.siteName?.toLowerCase().contains(needle) ?? false) return true;
  if (dive.notes?.toLowerCase().contains(needle) ?? false) return true;
  if (dive.number != null) {
    final numStr = '${dive.number}';
    if (numStr == needle || '#$numStr' == needle) return true;
  }
  final partners = dive.id == null
      ? const <String>[]
      : (partnerNamesByDive[dive.id!] ?? const <String>[]);
  for (final name in partners) {
    if (name.toLowerCase().contains(needle)) return true;
  }
  return false;
}

/// Distinct years present in [dives], newest first.
List<int> availableDiveYears(List<Dive> dives) {
  final years = {for (final d in dives) d.start.year}.toList()
    ..sort((a, b) => b.compareTo(a));
  return years;
}

/// Distinct dive kinds present in [dives], in enum order.
List<DiveKind> availableDiveKinds(List<Dive> dives) {
  final present = {for (final d in dives) ...d.kinds};
  return [
    for (final k in DiveKind.values)
      if (present.contains(k)) k,
  ];
}
