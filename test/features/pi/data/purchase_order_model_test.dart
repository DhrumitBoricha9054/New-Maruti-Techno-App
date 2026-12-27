import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/pi/data/models/purchase_order_model.dart';

void main() {
  test('parses GST OFF purchase order and computes grand total without GST', () {
    final json = {
      'id': 1,
      'challanNo': 'CH-1001',
      'entryDate': '2026-12-25',
      'supplierId': 8,
      'supplierName': 'Shree Chemicals',
      'gstEnabled': false,
      'gstPercent': 0,
      'subtotal': 1250.0,
      'gstAmount': 0.0,
      'grandTotal': 1250.0,
      'items': [
        {
          'id': 1,
          'itemId': 2,
          'itemName': 'Chromate Salt',
          'unitFormat': 'KG',
          'qty': 25.0,
          'rate': 50.0,
          'lineTotal': 1250.0,
        },
      ],
    };

    final entity = PurchaseOrderModel.fromJson(json).toEntity();
    expect(entity.gstEnabled, isFalse);
    expect(entity.subtotal, 1250.0);
    expect(entity.gstAmount, 0.0);
    expect(entity.grandTotal, 1250.0);
    expect(entity.items.first.formattedQty, '25 KG');
  });

  test('parses GST ON purchase order accurately', () {
    final json = {
      'id': 2,
      'challanNo': 'CH-1002',
      'entryDate': '2026-12-25',
      'supplierId': 8,
      'supplierName': 'Shree Chemicals',
      'gstEnabled': true,
      'gstPercent': 18.0,
      'subtotal': 1000.0,
      'gstAmount': 180.0,
      'grandTotal': 1180.0,
      'items': [],
    };

    final entity = PurchaseOrderModel.fromJson(json).toEntity();
    expect(entity.gstEnabled, isTrue);
    expect(entity.gstPercent, 18.0);
    expect(entity.gstAmount, 180.0);
    expect(entity.grandTotal, 1180.0);
  });
}
