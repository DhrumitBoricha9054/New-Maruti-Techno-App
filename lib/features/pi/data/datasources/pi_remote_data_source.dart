import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/pi/data/models/purchase_order_model.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';

abstract interface class PiRemoteDataSource {
  Future<List<PurchaseOrderModel>> getPurchases({
    String? search,
    String? from,
    String? to,
    int? supplierId,
  });

  Future<PurchaseOrderModel> getPurchaseDetail(int id);

  Future<PurchaseOrderModel> createPurchase({
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  });

  Future<PurchaseOrderModel> updatePurchase({
    required int id,
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  });

  Future<void> deletePurchase(int id);
}

class PiRemoteDataSourceImpl implements PiRemoteDataSource {
  const PiRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<PurchaseOrderModel>> getPurchases({
    String? search,
    String? from,
    String? to,
    int? supplierId,
  }) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (from != null && from.trim().isNotEmpty) query['from'] = from.trim();
    if (to != null && to.trim().isNotEmpty) query['to'] = to.trim();
    if (supplierId != null && supplierId > 0) {
      query['supplierId'] = supplierId;
    }
    final json = await _apiClient.get(
      '/api/pi',
      queryParameters: query.isEmpty ? null : query,
    );
    final raw = (json['entries'] as List?) ??
        (json['purchases'] as List?) ??
        const [];
    return raw
        .whereType<Map>()
        .map((e) => PurchaseOrderModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<PurchaseOrderModel> getPurchaseDetail(int id) async {
    final json = await _apiClient.get('/api/pi/$id');
    final map = (json['entry'] as Map?) ?? (json['purchase'] as Map?) ?? json;
    return PurchaseOrderModel.fromJson(Map<String, dynamic>.from(map));
  }

  Map<String, dynamic> _buildPayload({
    required String challanNo,
    required String entryDate,
    required int supplierId,
    required String note,
    required bool gstEnabled,
    required double gstPercent,
    required List<PurchaseLineInput> items,
  }) {
    return {
      'challanNo': challanNo,
      'entryDate': entryDate,
      'supplierId': supplierId,
      if (note.isNotEmpty) 'note': note,
      'gstEnabled': gstEnabled,
      'gstPercent': gstEnabled ? gstPercent : 0,
      'items': items
          .map(
            (l) => {
              'itemId': l.itemId,
              'qty': double.parse(l.qty.toStringAsFixed(3)),
              'rate': double.parse(l.rate.toStringAsFixed(2)),
            },
          )
          .toList(),
    };
  }

  @override
  Future<PurchaseOrderModel> createPurchase({
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  }) async {
    final json = await _apiClient.post(
      '/api/pi',
      data: _buildPayload(
        challanNo: challanNo,
        entryDate: entryDate,
        supplierId: supplierId,
        note: note,
        gstEnabled: gstEnabled,
        gstPercent: gstPercent,
        items: items,
      ),
    );
    final map = (json['entry'] as Map?) ?? (json['purchase'] as Map?) ?? json;
    return PurchaseOrderModel.fromJson(Map<String, dynamic>.from(map));
  }

  @override
  Future<PurchaseOrderModel> updatePurchase({
    required int id,
    required String challanNo,
    required String entryDate,
    required int supplierId,
    String note = '',
    bool gstEnabled = false,
    double gstPercent = 0.0,
    required List<PurchaseLineInput> items,
  }) async {
    final json = await _apiClient.put(
      '/api/pi/$id',
      data: _buildPayload(
        challanNo: challanNo,
        entryDate: entryDate,
        supplierId: supplierId,
        note: note,
        gstEnabled: gstEnabled,
        gstPercent: gstPercent,
        items: items,
      ),
    );
    final map = (json['entry'] as Map?) ?? (json['purchase'] as Map?) ?? json;
    return PurchaseOrderModel.fromJson(Map<String, dynamic>.from(map));
  }

  @override
  Future<void> deletePurchase(int id) async {
    await _apiClient.delete('/api/pi/$id');
  }
}
