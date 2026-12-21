import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';

abstract interface class CatalogLocalDataSource {
  Future<List<CatalogItemModel>> getItems();

  Future<CatalogItemModel> restockItem({
    required String sku,
    required int addedUnits,
  });

  Future<CatalogItemModel> addItem({
    required String sku,
    required String name,
    required String category,
    required int quantity,
    required int reorderAt,
    required String binLocation,
  });
}

class CatalogLocalDataSourceImpl implements CatalogLocalDataSource {
  final List<CatalogItemModel> _items = [
    const CatalogItemModel(
      sku: 'LC-DRV-24V',
      name: '24V Constant Driver 150W',
      category: 'drivers',
      quantity: 14,
      reorderAt: 50,
      maxCapacity: 100,
      binLocation: 'Bay B-04',
      unitValue: 185,
    ),
    const CatalogItemModel(
      sku: 'LC-DIM-04',
      name: 'DALI Wall Dimmer Module',
      category: 'controls',
      quantity: 28,
      reorderAt: 60,
      maxCapacity: 120,
      binLocation: 'Bay A-11',
      unitValue: 140,
    ),
    const CatalogItemModel(
      sku: 'LC-TRK-2M',
      name: 'Recessed Track Rail 2m',
      category: 'tracks',
      quantity: 480,
      reorderAt: 120,
      maxCapacity: 500,
      binLocation: 'Bay A-02',
      unitValue: 265,
    ),
    const CatalogItemModel(
      sku: 'LC-DRV-48V',
      name: '48V DALI Track Driver 150W',
      category: 'drivers',
      quantity: 210,
      reorderAt: 80,
      maxCapacity: 300,
      binLocation: 'Bay B-09',
      unitValue: 340,
    ),
    const CatalogItemModel(
      sku: 'LC-DNL-3K',
      name: 'Trimless Gimbal Downlight 3000K',
      category: 'downlights',
      quantity: 32,
      reorderAt: 75,
      maxCapacity: 240,
      binLocation: 'Bay C-01',
      unitValue: 210,
    ),
    const CatalogItemModel(
      sku: 'LC-TRK-4M',
      name: 'Magnetic Track Rail 4m',
      category: 'tracks',
      quantity: 195,
      reorderAt: 60,
      maxCapacity: 260,
      binLocation: 'Bay A-05',
      unitValue: 310,
    ),
  ];

  @override
  Future<List<CatalogItemModel>> getItems() async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    return List<CatalogItemModel>.unmodifiable(_items);
  }

  @override
  Future<CatalogItemModel> restockItem({
    required String sku,
    required int addedUnits,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _items.indexWhere((i) => i.sku == sku);
    if (index == -1) {
      throw CacheException('SKU $sku not found.');
    }
    final current = _items[index];
    final nextQty = current.quantity + addedUnits;
    final updated = CatalogItemModel(
      sku: current.sku,
      name: current.name,
      category: current.category,
      quantity: nextQty,
      reorderAt: current.reorderAt,
      maxCapacity: nextQty > current.maxCapacity ? nextQty + 40 : current.maxCapacity,
      binLocation: current.binLocation,
      unitValue: current.unitValue,
    );
    _items[index] = updated;
    return updated;
  }

  @override
  Future<CatalogItemModel> addItem({
    required String sku,
    required String name,
    required String category,
    required int quantity,
    required int reorderAt,
    required String binLocation,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final created = CatalogItemModel(
      sku: sku,
      name: name,
      category: category,
      quantity: quantity,
      reorderAt: reorderAt,
      maxCapacity: (quantity > reorderAt * 2 ? quantity + 40 : reorderAt * 3),
      binLocation: binLocation,
      unitValue: 165,
    );
    _items.insert(0, created);
    return created;
  }
}
