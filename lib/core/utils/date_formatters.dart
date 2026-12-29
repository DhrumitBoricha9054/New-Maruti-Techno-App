/// Pure-Dart date/datetime display helpers converting API ISO strings
/// (`YYYY-MM-DD` / ISO-8601) into user-facing `DD-MM-YYYY` format without
/// mutating values sent back to the backend.
String formatDisplayDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';

  final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(trimmed);
  if (isoMatch != null) {
    final y = isoMatch.group(1)!;
    final m = isoMatch.group(2)!;
    final d = isoMatch.group(3)!;
    return '$d-$m-$y';
  }

  return trimmed;
}

/// Converts ISO date-time strings (`2026-12-29T14:30:00Z` or
/// `2026-12-29 14:30:00`) to `29-12-2026 14:30`, falling back to
/// [formatDisplayDate] when no time component is present.
String formatDisplayDateTime(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';

  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})',
  ).firstMatch(trimmed);
  if (match != null) {
    final y = match.group(1)!;
    final m = match.group(2)!;
    final d = match.group(3)!;
    final hh = match.group(4)!;
    final mm = match.group(5)!;
    return '$d-$m-$y $hh:$mm';
  }

  return formatDisplayDate(trimmed);
}
