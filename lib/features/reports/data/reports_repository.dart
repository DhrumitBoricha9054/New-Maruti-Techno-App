import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';

enum ReportType { monthly, customers, items, pi, statement, matrix }

extension ReportTypeX on ReportType {
  String get apiValue => name;

  String get label => switch (this) {
        ReportType.monthly => 'Monthly',
        ReportType.customers => 'Party',
        ReportType.items => 'Items',
        ReportType.pi => 'PI',
        ReportType.statement => 'Statement',
        ReportType.matrix => 'Matrix',
      };
}

class ReportPayload {
  const ReportPayload({
    this.rows = const [],
    this.inwardEntries = const [],
    this.outwardEntries = const [],
    this.totals = const {},
    this.matrixItems = const [],
    this.isMatrixDetail = false,
  });

  final List<Map<String, dynamic>> rows;
  final List<Map<String, dynamic>> inwardEntries;
  final List<Map<String, dynamic>> outwardEntries;
  final Map<String, dynamic> totals;
  final List<Map<String, dynamic>> matrixItems;
  final bool isMatrixDetail;
}

abstract interface class ReportsRemoteDataSource {
  Future<ReportPayload> fetchReport({
    required ReportType type,
    String? from,
    String? to,
    String? month,
    int? customerId,
    int? supplierId,
    String? search,
    String? mode,
  });
}

class ReportsRemoteDataSourceImpl implements ReportsRemoteDataSource {
  const ReportsRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<ReportPayload> fetchReport({
    required ReportType type,
    String? from,
    String? to,
    String? month,
    int? customerId,
    int? supplierId,
    String? search,
    String? mode,
  }) async {
    final isMatrixDetail = type == ReportType.matrix && customerId != null && customerId > 0;
    final query = <String, dynamic>{};
    if (type == ReportType.matrix && mode != null && mode.isNotEmpty) {
      query['mode'] = mode;
    }
    if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
    if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();
    if (month != null && month.trim().isNotEmpty) query['month'] = month.trim();
    if (customerId != null && customerId > 0 && !isMatrixDetail) {
      query['customerId'] = customerId;
    }
    if (supplierId != null && supplierId > 0) {
      query['supplierId'] = supplierId;
    }
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    final String endpoint;
    if (type == ReportType.matrix) {
      endpoint = isMatrixDetail
          ? '/api/reports/matrix/customer/$customerId'
          : '/api/reports/matrix/customers';
    } else {
      endpoint = '/api/reports/${type.apiValue}';
    }

    final json = await _apiClient.get(
      endpoint,
      queryParameters: query.isEmpty ? null : query,
    );

    List<Map<String, dynamic>> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    final rows = parseList(
      json['rows'] ??
          json['data'] ??
          json['matrix'] ??
          json['dates'] ??
          json['months'] ??
          json['customers'] ??
          json['items'] ??
          json['suppliers'],
    );
    final matrixItems = parseList(json['items'] ?? json['columns']);
    final totals = json['totals'] is Map
        ? Map<String, dynamic>.from(json['totals'] as Map)
        : const <String, dynamic>{};

    return ReportPayload(
      rows: rows,
      inwardEntries: parseList(json['inwardEntries']),
      outwardEntries: parseList(json['outwardEntries']),
      totals: totals,
      matrixItems: matrixItems,
      isMatrixDetail:
          type == ReportType.matrix && customerId != null && customerId > 0,
    );
  }
}

abstract interface class ReportsRepository {
  Future<Result<ReportPayload>> fetchReport({
    required ReportType type,
    String? from,
    String? to,
    String? month,
    int? customerId,
    int? supplierId,
    String? search,
    String? mode,
  });
}

class ReportsRepositoryImpl implements ReportsRepository {
  const ReportsRepositoryImpl(this._remote);

  final ReportsRemoteDataSource _remote;

  @override
  Future<Result<ReportPayload>> fetchReport({
    required ReportType type,
    String? from,
    String? to,
    String? month,
    int? customerId,
    int? supplierId,
    String? search,
    String? mode,
  }) async {
    try {
      return Success(
        await _remote.fetchReport(
          type: type,
          from: from,
          to: to,
          month: month,
          customerId: customerId,
          supplierId: supplierId,
          search: search,
          mode: mode,
        ),
      );
    } catch (e) {
      return FailureResult(mapExceptionToFailure(e));
    }
  }
}
