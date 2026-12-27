import 'package:flutter_application_1/core/network/api_client.dart';

/// Polls `/api/sync/version` to detect remote changes before re-fetching full module lists.
class SyncVersionService {
  SyncVersionService(this._apiClient);

  final ApiClient _apiClient;
  Map<String, String> _lastVersions = const {};

  Map<String, String> get lastVersions => _lastVersions;

  Future<Map<String, String>> fetchVersions() async {
    final json = await _apiClient.get('/api/sync/version');
    final raw = (json['versions'] as Map?) ?? const {};
    final next = <String, String>{
      for (final entry in raw.entries)
        entry.key.toString(): entry.value?.toString() ?? '',
    };
    _lastVersions = next;
    return next;
  }

  Future<Set<String>> detectChangedModules() async {
    final prev = _lastVersions;
    final next = await fetchVersions();
    if (prev.isEmpty) return next.keys.toSet();
    final changed = <String>{};
    for (final entry in next.entries) {
      if (prev[entry.key] != entry.value) {
        changed.add(entry.key);
      }
    }
    return changed;
  }
}
