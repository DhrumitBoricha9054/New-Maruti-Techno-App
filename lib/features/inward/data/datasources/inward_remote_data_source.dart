import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/inward/data/models/inward_receipt_model.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

abstract interface class InwardRemoteDataSource {
  Future<List<InwardReceiptModel>> getReceipts({
    String? search,
    InwardStatus? status,
    String? from,
    String? to,
    int? customerId,
  });

  Future<String> getNextNumber();

  Future<InwardReceiptModel> createReceipt({
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  });

  Future<InwardReceiptModel> updateReceipt({
    required int id,
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  });

  Future<void> deleteReceipt(int id);
}

class InwardRemoteDataSourceImpl implements InwardRemoteDataSource {
  const InwardRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<InwardReceiptModel>> getReceipts({
    String? search,
    InwardStatus? status,
    String? from,
    String? to,
    int? customerId,
  }) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (status != null) {
      query['status'] = status.name;
    }
    if (from != null && from.trim().isNotEmpty) {
      query['from'] = from.trim();
    }
    if (to != null && to.trim().isNotEmpty) {
      query['to'] = to.trim();
    }
    if (customerId != null && customerId > 0) {
      query['customerId'] = customerId;
    }
    final json = await _apiClient.get(
      '/api/inward',
      queryParameters: query.isEmpty ? null : query,
    );
    final raw = (json['entries'] as List?) ?? const [];
    return raw
        .whereType<Map>()
        .map((e) => InwardReceiptModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<String> getNextNumber() async {
    final json = await _apiClient.get('/api/inward/next-number');
    return (json['inwardNo'] ?? json['nextNumber'] ?? '').toString().trim();
  }

  Map<String, dynamic> _buildPayload({
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    required String note,
    required List<InwardLineInput> items,
    required bool isUpdate,
  }) {
    final effectiveRef = referenceNo.trim().isNotEmpty
        ? referenceNo.trim()
        : (inwardNo ?? '').trim();
    return {
      if (effectiveRef.isNotEmpty) 'referenceNo': effectiveRef,
      if (isUpdate && inwardNo != null && inwardNo.trim().isNotEmpty)
        'inwardNo': inwardNo.trim(),
      'entryDate': entryDate,
      'customerId': customerId,
      if (isUpdate || note.isNotEmpty) 'note': note,
      'items': items.map((line) {
        final pcs = line.pcsQty > 0 ? line.pcsQty : line.qty;
        final netWt = line.netWeight;
        final grossWt = line.grossWeight;
        final ctn = line.ctnCount;
        return {
          if (line.id != null) 'id': line.id,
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
  Future<InwardReceiptModel> createReceipt({
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    final json = await _apiClient.post(
      '/api/inward',
      data: _buildPayload(
        inwardNo: inwardNo,
        referenceNo: referenceNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
        isUpdate: false,
      ),
    );
    return InwardReceiptModel.fromJson(
      Map<String, dynamic>.from((json['entry'] as Map?) ?? const {}),
    );
  }

  @override
  Future<InwardReceiptModel> updateReceipt({
    required int id,
    String? inwardNo,
    String referenceNo = '',
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    final json = await _apiClient.put(
      '/api/inward/$id',
      data: _buildPayload(
        inwardNo: inwardNo,
        referenceNo: referenceNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
        isUpdate: true,
      ),
    );
    return InwardReceiptModel.fromJson(
      Map<String, dynamic>.from((json['entry'] as Map?) ?? const {}),
    );
  }

  @override
  Future<void> deleteReceipt(int id) async {
    await _apiClient.delete('/api/inward/$id');
  }
}
