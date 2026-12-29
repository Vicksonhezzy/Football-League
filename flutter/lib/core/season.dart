/// Season labels look like `2025-26`.
String seasonLabel(int startYear) =>
    '$startYear-${((startYear + 1) % 100).toString().padLeft(2, '0')}';

/// Start year of a label. Also reads labels written by the old app (`2023-23`).
int? seasonStartYear(String label) =>
    label.length < 4 ? null : int.tryParse(label.substring(0, 4));

/// The season after [current], or the one starting this year if there is none.
String nextSeasonLabel(String? current, {DateTime? now}) {
  final year = current == null ? null : seasonStartYear(current);
  return seasonLabel(year == null ? (now ?? DateTime.now()).year : year + 1);
}
