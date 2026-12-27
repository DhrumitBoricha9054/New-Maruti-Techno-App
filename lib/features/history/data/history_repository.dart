import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';

class UserHistoryLog extends Equatable {
  const UserHistoryLog({
    required this.id,
    required this.username,
    required this.fullName,
    required this.module,
    required this.action,
    this.refLabel = '',
    this.changesSummary = '',
    this.createdAt = '',
  });

  final int id;
  final String username;
  final String fullName;
  final String module;
  final String action;
  final String refLabel;
  final String changesSummary;
  final String createdAt;

  @override
  List<Object?> get props => [
        id,
        username,
        fullName,
        module,
        action,
        refLabel,
        changesSummary,
        createdAt,
      ];
}

abstract interface class HistoryRemoteDataSource {
  Future<List<UserHistoryLog>> getHistory({
    String? search,
    String? module,
    String? action,
  });
}

class HistoryRemoteDataSourceImpl implements HistoryRemoteDataSource {
  const HistoryRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<UserHistoryLog>> getHistory({
    String? search,
    String? module,
    String? action,
  }) async {
    final query = <String, dynamic>{'limit': 300};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (module != null && module.isNotEmpty) query['module'] = module;
    if (action != null && action.isNotEmpty) query['action'] = action;

    final json = await _apiClient.get('/api/history', queryParameters: query);
    final raw = (json['logs'] as List?) ??
        (json['history'] as List?) ??
        (json['entries'] as List?) ??
        const [];

    return raw.whereType<Map>().map((row) {
      final j = Map<String, dynamic>.from(row);
      final rawChanges = j['changes'];
      String summary = '';
      if (rawChanges is Map) {
        summary = rawChanges.entries
            .map((e) => '${e.key}: ${e.value}')
            .take(3)
            .join(' · ');
      } else if (rawChanges != null) {
        summary = rawChanges.toString();
      }
      final rawId = j['id'];
      return UserHistoryLog(
        id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0,
        username: (j['username'] ?? '').toString(),
        fullName: (j['fullName'] ?? j['username'] ?? '').toString(),
        module: (j['module'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        refLabel: (j['refLabel'] ?? j['entityLabel'] ?? '').toString(),
        changesSummary: summary,
        createdAt: (j['createdAt'] ?? j['created_at'] ?? '').toString(),
      );
    }).toList();
  }
}

abstract interface class HistoryRepository {
  Future<Result<List<UserHistoryLog>>> getHistory({
    String? search,
    String? module,
    String? action,
  });
}

class HistoryRepositoryImpl implements HistoryRepository {
  const HistoryRepositoryImpl(this._remote);

  final HistoryRemoteDataSource _remote;

  @override
  Future<Result<List<UserHistoryLog>>> getHistory({
    String? search,
    String? module,
    String? action,
  }) async {
    try {
      return Success(
        await _remote.getHistory(
          search: search,
          module: module,
          action: action,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
