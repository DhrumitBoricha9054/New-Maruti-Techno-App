import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/exceptions.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_local_data_source.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/data/repositories/outward_repository_impl.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';

class MockOutwardLocalDataSource extends Mock implements OutwardLocalDataSource {}

void main() {
  late MockOutwardLocalDataSource dataSource;
  late OutwardRepositoryImpl repository;

  setUp(() {
    dataSource = MockOutwardLocalDataSource();
    repository = OutwardRepositoryImpl(dataSource);
  });

  test('maps OutwardOrderModel JSON and entity correctly', () {
    final json = {
      'id': 'OUT-8834',
      'clientName': 'Meridian Studio',
      'carrier': 'FedEx Freight',
      'destination': 'San Jose, CA',
      'units': 185,
      'status': 'packing',
      'updatedAt': '2026-12-20T14:30:00.000',
    };

    final model = OutwardOrderModel.fromJson(json);
    expect(model.toJson(), json);

    final entity = model.toEntity();
    expect(entity.id, 'OUT-8834');
    expect(entity.status, OutwardStatus.packing);
    expect(entity.units, 185);
  });

  test('maps CacheException from data source to CacheFailure', () async {
    when(() => dataSource.getOrders()).thenThrow(const CacheException('Read failed'));

    final result = await repository.getOrders();

    expect(result, isA<FailureResult<List<OutwardOrder>>>());
    result.fold(
      onFailure: (failure) {
        expect(failure, isA<CacheFailure>());
        expect(failure.message, 'Read failed');
      },
      onSuccess: (_) => fail('Expected failure'),
    );
  });
}
