/// Space-separated multi-part search matcher mirroring backend `?search=`
/// behavior: splits [query] on whitespace and requires every token to appear
/// in at least one of [fields] (case-insensitive).
bool matchesMultiPartSearch(String query, List<String?> fields) {
  final tokens = query
      .trim()
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return true;

  final haystack = fields
      .where((f) => f != null && f.trim().isNotEmpty)
      .map((f) => f!.toLowerCase())
      .join(' ');
  return tokens.every(haystack.contains);
}
