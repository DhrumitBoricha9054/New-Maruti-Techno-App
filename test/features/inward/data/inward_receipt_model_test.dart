import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/inward/data/models/inward_receipt_model.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

void main() {
  test('InwardReceiptModel parses BOTH mode, decimal PCS, and weight metadata', () {
    final json = {
      'id': 10,
      'inwardNo': 'IN-2026-099',
      'entryDate': '2026-12-25',
      'customerId': 4,
      'customerName': 'Mehta Fasteners',
      'status': 'partial',
      'items': [
        {
          'id': 101,
          'itemId': 7,
          'itemName': 'Brass Pin',
          'itemWeight': 0.02,
          'mode': 'both',
          'qty': 12.5,
          'pcsQty': 12.5,
          'kgQty': 3.75,
          'remainingQty': 10.0,
          'remainingPcs': 10.0,
          'remainingKg': 3.0,
          'usedQty': 2.5,
          'netWeight': 3.7,
          'grossWeight': 4.1,
          'ctnCount': 2.0,
        },
      ],
    };

    final entity = InwardReceiptModel.fromJson(json).toEntity();
    final line = entity.items.first;

    expect(entity.inwardNo, 'IN-2026-099');
    expect(line.mode, StockMode.both);
    expect(line.pcsQty, 12.5);
    expect(line.kgQty, 3.75);
    expect(line.remainingPcs, 10.0);
    expect(line.remainingKg, 3.0);
    expect(line.netWeight, 3.7);
    expect(line.grossWeight, 4.1);
    expect(line.ctnCount, 2.0);
    expect(line.formattedTotal, '12.5 PCS / 3.750 KG');
  });

  test('OutwardOrderModel and AvailableCustomerStock handle BOTH mode & decimal PCS', () {
    final json = {
      'id': 20,
      'outwardNo': 'OUT-2026-050',
      'entryDate': '2026-12-25',
      'customerId': 4,
      'customerName': 'Mehta Fasteners',
      'items': [
        {
          'id': 201,
          'itemId': 7,
          'itemName': 'Brass Pin',
          'mode': 'both',
          'qty': 2.5,
          'pcsQty': 2.5,
          'kgQty': 0.75,
          'netWeight': 0.75,
          'grossWeight': 0.9,
          'ctnCount': 1.0,
          'allocations': [
            {
              'inwardNo': 'IN-2026-099',
              'inwardDate': '2026-12-25',
              'qty': 2.5,
              'pcs': 2.5,
              'kg': 0.75,
            },
          ],
        },
      ],
    };

    final entity = OutwardOrderModel.fromJson(json).toEntity();
    final line = entity.items.first;
    expect(line.mode, StockMode.both);
    expect(line.pcsQty, 2.5);
    expect(line.kgQty, 0.75);
    expect(line.allocations.first.formattedForMode(StockMode.both), '2.5 PCS / 0.750 KG');

    const stock = AvailableCustomerStock(
      itemId: 7,
      pcs: 0,
      kg: 0,
      bothPcs: 10.5,
      bothKg: 3.0,
    );
    expect(stock.bothPcs, 10.5);
    expect(stock.bothKg, 3.0);
  });
}
