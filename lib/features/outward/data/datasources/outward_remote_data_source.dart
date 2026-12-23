import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

abstract interface class OutwardRemoteDataSource {
  Future<List<OutwardOrderModel>> getOrders({String? search});

  Future<String> getNextNumber();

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
  Future<List<OutwardOrderModel>> getOrders({String? search}) async {
    final trimmed = search?.trim() ?? '';
    final json = await _apiClient.get(
      '/api/outward',
      queryParameters: trimmed.isEmpty ? null : {'search': trimmed},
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
  Future<List<AvailableCustomerStock>> getAvailableStock({
    required int customerId,
    int? excludeOutwardId,
  }) async {
    final query = <String, dynamic>{
      'customerId': customerId,
      'excludeOutwardId': ?excludeOutwardId,
    };
    final json = await _apiClient.get('/api/outward/available', queryParameters: query);
    final raw = (json['available'] as List?) ?? const [];
    return raw.whereType<Map>().map((row) {
      final rawItemId = row['itemId'];
      final rawPcs = row['pcs'];
      final rawKg = row['kg'];
      return AvailableCustomerStock(
        itemId: rawItemId is int
            ? rawItemId
            : int.tryParse(rawItemId?.toString() ?? '') ?? 0,
        pcs: rawPcs is num
            ? rawPcs.toInt()
            : int.tryParse(rawPcs?.toString() ?? '') ?? 0,
        kg: rawKg is num
            ? rawKg.toDouble()
            : double.tryParse(rawKg?.toString() ?? '') ?? 0.0,
      );
    }).toList();
  }

  Map<String, dynamic> _buildPayload({
    String? outwardNo,
    required String entryDate,
    required int customerId,
    required String note,
    required List<OutwardLineInput> items,
  }) {
    return {
      if (outwardNo != null && outwardNo.isNotEmpty) 'outwardNo': outwardNo,
      'entryDate': entryDate,
      'customerId': customerId,
      if (note.isNotEmpty) 'note': note,
      'items': items
          .map(
            (line) => {
              'itemId': line.itemId,
              if (line.description.isNotEmpty) 'description': line.description,
              'mode': line.mode.apiValue,
              'qty': line.mode == StockMode.pcs
                  ? line.qty.round()
                  : double.parse(line.qty.toStringAsFixed(3)),
            },
          )
          .toList(),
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
