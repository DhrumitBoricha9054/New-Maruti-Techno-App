import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/features/inward/data/models/inward_receipt_model.dart';

abstract interface class InwardLocalDataSource {
  Future<List<InwardReceiptModel>> getReceipts();

  Future<InwardReceiptModel> verifyQc(String receiptId);

  Future<InwardReceiptModel> createReceipt({
    required String supplierName,
    required String itemName,
    required int quantity,
    required String dock,
  });
}

class InwardLocalDataSourceImpl implements InwardLocalDataSource {
  final List<InwardReceiptModel> _receipts = [
    InwardReceiptModel(
      id: 'INW-2040',
      supplierName: 'Osram Opto Supply',
      itemName: 'Trimless Gimbal Downlight 3000K',
      quantity: 220,
      status: 'pendingQc',
      dock: 'Dock 2',
      timestamp: DateTime(2026, 12, 20, 14, 15).toIso8601String(),
    ),
    InwardReceiptModel(
      id: 'INW-2041',
      supplierName: 'MeanWell Distribution',
      itemName: '48V DALI Track Driver 150W',
      quantity: 120,
      status: 'received',
      dock: 'Dock 1',
      timestamp: DateTime(2026, 12, 20, 13, 30).toIso8601String(),
    ),
    InwardReceiptModel(
      id: 'INW-2039',
      supplierName: 'Lutron Pro Controls',
      itemName: '0-10V Wall Dimmer Module',
      quantity: 85,
      status: 'received',
      dock: 'Dock 4',
      timestamp: DateTime(2026, 12, 20, 11, 45).toIso8601String(),
    ),
    InwardReceiptModel(
      id: 'INW-2038',
      supplierName: 'Cree Commercial Lighting',
      itemName: 'Linear Architectural Track 2m',
      quantity: 160,
      status: 'pendingQc',
      dock: 'Dock 3',
      timestamp: DateTime(2026, 12, 20, 10, 20).toIso8601String(),
    ),
    InwardReceiptModel(
      id: 'INW-2037',
      supplierName: 'Signify Pro Hub',
      itemName: '24V Constant Driver 150W',
      quantity: 95,
      status: 'pendingQc',
      dock: 'Dock 5',
      timestamp: DateTime(2026, 12, 20, 9, 50).toIso8601String(),
    ),
    InwardReceiptModel(
      id: 'INW-2036',
      supplierName: 'Erco Optics Inc.',
      itemName: 'Magnetic Track Spotlight 18W',
      quantity: 140,
      status: 'received',
      dock: 'Dock 6',
      timestamp: DateTime(2026, 12, 19, 17, 10).toIso8601String(),
    ),
  ];

  int _sequence = 2042;

  @override
  Future<List<InwardReceiptModel>> getReceipts() async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return List<InwardReceiptModel>.unmodifiable(_receipts);
  }

  @override
  Future<InwardReceiptModel> verifyQc(String receiptId) async {
    await Future<void>.delayed(const Duration(milliseconds: 240));
    final index = _receipts.indexWhere((r) => r.id == receiptId);
    if (index == -1) {
      throw CacheException('Receipt $receiptId not found.');
    }
    final current = _receipts[index];
    final updated = InwardReceiptModel(
      id: current.id,
      supplierName: current.supplierName,
      itemName: current.itemName,
      quantity: current.quantity,
      status: 'received',
      dock: current.dock,
      timestamp: DateTime.now().toIso8601String(),
    );
    _receipts[index] = updated;
    return updated;
  }

  @override
  Future<InwardReceiptModel> createReceipt({
    required String supplierName,
    required String itemName,
    required int quantity,
    required String dock,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final created = InwardReceiptModel(
      id: 'INW-${_sequence++}',
      supplierName: supplierName,
      itemName: itemName,
      quantity: quantity,
      status: 'pendingQc',
      dock: dock.isEmpty ? 'Dock 2' : dock,
      timestamp: DateTime.now().toIso8601String(),
    );
    _receipts.insert(0, created);
    return created;
  }
}
