import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_remote_data_source.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/data/repositories/outward_repository_impl.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

class MockOutwardRemoteDataSource extends Mock
    implements OutwardRemoteDataSource {}

void main() {
  late MockOutwardRemoteDataSource dataSource;
  late OutwardRepositoryImpl repository;

  setUp(() {
    dataSource = MockOutwardRemoteDataSource();
    repository = OutwardRepositoryImpl(dataSource);
  });

  test('maps OutwardOrderModel JSON and allocations to entity', () {
    final json = {
      'id': 1,
      'outwardNo': 'OUT-2026-001',
      'entryDate': '2026-12-21',
      'customerId': 1,
      'customerName': 'Apex Lighting',
      'note': 'Dispatch #1',
      'items': [
        {
          'id': 21,
          'itemId': 1,
          'itemName': 'LED Housing',
          'itemWeight': 100,
          'description': 'Body casting',
          'mode': 'kg',
          'qty': 12.15,
          'allocations': [
            {
              'inwardNo': 'IN-2026-001',
              'inwardDate': '2026-12-01',
              'qty': 10.231,
            },
          ],
        },
      ],
      'metalConsumptions': [
        {
          'customerItemId': 1,
          'supplierItemId': 9,
          'itemName': 'Silver Alloy',
          'unitFormat': 'KG',
          'process': 'Silver Plating',
          'pcsDispatched': 100,
          'coatingValueUsed': 0.066276,
          'qtyKg': 0.006628,
          'rate': 400,
          'costAmount': 2.65,
          'isShortage': false,
        },
      ],
      'createdAt': '2026-12-21 21:05:00',
      'updatedAt': '2026-12-21 21:05:00',
    };

    final model = OutwardOrderModel.fromJson(json);
    final entity = model.toEntity();

    expect(entity.id, 1);
    expect(entity.outwardNo, 'OUT-2026-001');
    expect(entity.items.first.mode, StockMode.kg);
    expect(entity.items.first.qty, 12.15);
    expect(entity.items.first.allocations.first.inwardNo, 'IN-2026-001');
    expect(entity.metalConsumptions.length, 1);
    expect(entity.metalConsumptions.first.itemName, 'Silver Alloy');
    expect(entity.metalConsumptions.first.qtyKg, 0.006628);
    expect(entity.metalConsumptions.first.costAmount, 2.65);
  });

  test('maps ConflictException (409) from data source to ConflictFailure',
      () async {
    when(
      () => dataSource.createOrder(
        outwardNo: any(named: 'outwardNo'),
        entryDate: any(named: 'entryDate'),
        customerId: any(named: 'customerId'),
        note: any(named: 'note'),
        items: any(named: 'items'),
      ),
    ).thenThrow(const ConflictException('Insufficient stock for LED Housing'));

    final result = await repository.createOrder(
      entryDate: '2026-12-21',
      customerId: 1,
      items: const [
        OutwardLineInput(itemId: 1, mode: StockMode.kg, qty: 50.0),
      ],
    );

    expect(result, isA<FailureResult<OutwardOrder>>());
    result.fold(
      onFailure: (failure) {
        expect(failure, isA<ConflictFailure>());
        expect(failure.message, 'Insufficient stock for LED Housing');
      },
      onSuccess: (_) => fail('Expected failure'),
    );
  });
}
