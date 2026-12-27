import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';

void main() {
  test('parses customer item with process, surfaceArea, and micron', () {
    final json = {
      'id': 1,
      'name': 'Zinc Bolt M8',
      'itemType': 'customer',
      'weight': 0.045,
      'description': 'Hex bolt',
      'process': 'Zinc Blue',
      'surfaceArea': '12.5 sqcm',
      'micron': '8-10',
      'createdAt': '2026-12-25 10:00:00',
      'updatedAt': '2026-12-25 10:00:00',
    };

    final entity = CatalogItemModel.fromJson(json).toEntity();

    expect(entity.itemType, ItemType.customer);
    expect(entity.isSupplier, isFalse);
    expect(entity.process, 'Zinc Blue');
    expect(entity.surfaceArea, '12.5 sqcm');
    expect(entity.micron, '8-10');
  });

  test('parses supplier item with unitFormat and stockQty', () {
    final json = {
      'id': 2,
      'name': 'Chromate Salt',
      'itemType': 'supplier',
      'weight': 0.0,
      'unitFormat': 'kg',
      'stockQty': 42.5,
      'description': 'Blue passivate chemical',
    };

    final entity = CatalogItemModel.fromJson(json).toEntity();

    expect(entity.itemType, ItemType.supplier);
    expect(entity.isSupplier, isTrue);
    expect(entity.unitFormat, 'KG');
    expect(entity.stockQty, 42.5);
    expect(entity.formattedStockQty, '42.5 KG');
  });
}
