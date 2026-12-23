import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/features/inward/data/models/inward_receipt_model.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';

abstract interface class InwardRemoteDataSource {
  Future<List<InwardReceiptModel>> getReceipts({
    String? search,
    InwardStatus? status,
  });

  Future<String> getNextNumber();

  Future<InwardReceiptModel> createReceipt({
    String? inwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  });

  Future<InwardReceiptModel> updateReceipt({
    required int id,
    String? inwardNo,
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
  }) async {
    final query = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }
    if (status != null) {
      query['status'] = status.name;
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
    return (json['inwardNo'] ?? '').toString();
  }

  Map<String, dynamic> _buildPayload({
    String? inwardNo,
    required String entryDate,
    required int customerId,
    required String note,
    required List<InwardLineInput> items,
  }) {
    return {
      if (inwardNo != null && inwardNo.isNotEmpty) 'inwardNo': inwardNo,
      'entryDate': entryDate,
      'customerId': customerId,
      if (note.isNotEmpty) 'note': note,
      'items': items
          .map(
            (line) => {
              if (line.id != null) 'id': line.id,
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
  Future<InwardReceiptModel> createReceipt({
    String? inwardNo,
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    final json = await _apiClient.post(
      '/api/inward',
      data: _buildPayload(
        inwardNo: inwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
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
    required String entryDate,
    required int customerId,
    String note = '',
    required List<InwardLineInput> items,
  }) async {
    final json = await _apiClient.put(
      '/api/inward/$id',
      data: _buildPayload(
        inwardNo: inwardNo,
        entryDate: entryDate,
        customerId: customerId,
        note: note,
        items: items,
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
