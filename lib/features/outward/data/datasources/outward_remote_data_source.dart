import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

abstract interface class OutwardRemoteDataSource {
  Future<List<OutwardOrderModel>> getOrders({
    String? search,
    String? from,
    String? to,
    int? customerId,
  });

  Future<String> getNextNumber();

  Future<List<int>> getOpenCustomerIds();

  Future<List<AvailableCustomerStock>> getAvailableStock({
    required int customerId,
    int? excludeOutwardId,
  });

  Future<OutwardOrderModel> createOrder({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  });

  Future<OutwardOrderModel> updateOrder({
    required int id,
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  });

  Future<void> deleteOrder(int id);
}

class OutwardRemoteDataSourceImpl implements OutwardRemoteDataSource {
  const OutwardRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<OutwardOrderModel>> getOrders({
    String? search,
    String? from,
    String? to,
    int? customerId,
  }) async {
    final query = <String, dynamic>{};
    final trimmed = search?.trim() ?? '';
    if (trimmed.isNotEmpty) query['search'] = trimmed;
    if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
    if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();
    if (customerId != null && customerId > 0) query['customerId'] = customerId;

    final json = await _apiClient.get(
      '/api/outward',
      queryParameters: query.isEmpty ? null : query,
    );
    final raw = (json['entries'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => OutwardOrderModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<String> getNextNumber() async {
    final json = await _apiClient.get('/api/outward/next-number');
    return (json['outwardNo'] ?? '').toString();
  }

  @override
  Future<List<int>> getOpenCustomerIds() async {
    final json = await _apiClient.get('/api/outward/open-customers');
    final raw = (json['customerIds'] as List?) ?? const [];
    return raw.map(_asInt).where((id) => id > 0).toList();
  }

  @override
  Future<List<AvailableCustomerStock>> getAvailableStock({
    required int customerId,
    int? excludeOutwardId,
  }) async {
    final query = <String, dynamic>{
      'customerId': customerId,
      'excludeOutwardId': ?excludeOutwardId,
    };
    final json =
        await _apiClient.get('/api/outward/available', queryParameters: query);
    final raw = (json['available'] as List?) ?? const [];
    return raw.whereType<Map>().map((row) {
      return AvailableCustomerStock(
        itemId: _asInt(row['itemId']),
        pcs: _asDouble(row['pcs']),
        kg: _asDouble(row['kg']),
        netWeight: _asDouble(row['netWeight']),
        bothPcs: _asDouble(row['bothPcs']),
        bothKg: _asDouble(row['bothKg']),
      );
    }).toList();
  }

  static int _asInt(dynamic v) => v is int
      ? v
      : (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0);

  static double _asDouble(dynamic v) => v is double
      ? v
      : (v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0);

  Map<String, dynamic> _buildPayload({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    required String note,
    required List<OutwardLineInput> items,
    required bool isUpdate,
  }) {
    return {
      if (outwardNo != null && outwardNo.trim().isNotEmpty)
        'outwardNo': outwardNo.trim(),
      'entryDate': entryDate,
      'customerId': customerId,
      if (isUpdate || note.isNotEmpty) 'note': note,
      'items': items.map((line) {
        final pcs = line.pcsQty > 0 ? line.pcsQty : line.qty;
        final netWt = line.netWeight;
        final grossWt = line.grossWeight;
        final ctn = line.ctnCount;
        return {
          'itemId': line.itemId,
          if (isUpdate || line.description.isNotEmpty)
            'description': line.description,
          'pcsQty': double.parse(pcs.toStringAsFixed(3)),
          if (netWt != null && netWt > 0)
            'netWeight': double.parse(netWt.toStringAsFixed(3)),
          if (grossWt != null && grossWt > 0)
            'grossWeight': double.parse(grossWt.toStringAsFixed(3)),
          if (ctn != null && ctn > 0)
            'ctnCount': double.parse(ctn.toStringAsFixed(3)),
        };
      }).toList(),
    };
  }

  @override
  Future<OutwardOrderModel> createOrder({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  }) async {
    final json = await _apiClient.post(
      '/api/outward',
      data: _buildPayload(
        outwardNo: outwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
        isUpdate: false,
      ),
    );
    return OutwardOrderModel.fromJson(
      Map<String, dynamic>.from((json['entry'] as Map?) ?? const {}),
    );
  }

  @override
  Future<OutwardOrderModel> updateOrder({
    required int id,
    String? outwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<OutwardLineInput> items,
  }) async {
    final json = await _apiClient.put(
      '/api/outward/$id',
      data: _buildPayload(
        outwardNo: outwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
        isUpdate: true,
      ),
    );
    return OutwardOrderModel.fromJson(
      Map<String, dynamic>.from((json['entry'] as Map?) ?? const {}),
    );
  }

  @override
  Future<void> deleteOrder(int id) async {
    await _apiClient.delete('/api/outward/$id');
  }
}
