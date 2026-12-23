import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';

class MockGetOutwardOrders extends Mock implements GetOutwardOrders {}

class MockCreateOutwardOrder extends Mock implements CreateOutwardOrder {}

class MockUpdateOutwardOrder extends Mock implements UpdateOutwardOrder {}

class MockDeleteOutwardOrder extends Mock implements DeleteOutwardOrder {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetOutwardOrders getOrders;
  late MockCreateOutwardOrder createOrder;
  late MockUpdateOutwardOrder updateOrder;
  late MockDeleteOutwardOrder deleteOrder;
  late MockSoundEffectService soundService;

  const order = OutwardOrder(
    id: 1,
    outwardNo: 'OUT-2026-001',
    entryDate: '2026-12-21',
    customerId: 1,
    customerName: 'Apex Lighting',
    items: [
      OutwardLineItem(
        id: 21,
        itemId: 1,
        itemName: 'LED Housing',
        mode: StockMode.kg,
        qty: 12.15,
        allocations: [
          OutwardAllocation(
            inwardNo: 'IN-2026-001',
            inwardDate: '2026-12-01',
            qty: 10.231,
          ),
        ],
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const OutwardEntryParams(
        entryDate: '2026-12-21',
        customerId: 1,
        items: [],
      ),
    );
    registerFallbackValue(WarehouseSound.dispatchOrder);
  });

  setUp(() {
    getOrders = MockGetOutwardOrders();
    createOrder = MockCreateOutwardOrder();
    updateOrder = MockUpdateOutwardOrder();
    deleteOrder = MockDeleteOutwardOrder();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<OutwardBloc, OutwardState>(
    'loads outward orders cleanly',
    build: () {
      when(() => getOrders(any())).thenAnswer((_) async => const Success([order]));
      return OutwardBloc(
        getOrders: getOrders,
        createOrder: createOrder,
        updateOrder: updateOrder,
        deleteOrder: deleteOrder,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const OutwardOrdersLoaded()),
    expect: () => const [
      OutwardState(status: OutwardLoadStatus.loading),
      OutwardState(
        status: OutwardLoadStatus.loaded,
        orders: [order],
      ),
    ],
  );

  blocTest<OutwardBloc, OutwardState>(
    'creates outward order, plays dispatch sound, and emits banner',
    build: () {
      when(() => createOrder(any())).thenAnswer((_) async => const Success(order));
      return OutwardBloc(
        getOrders: getOrders,
        createOrder: createOrder,
        updateOrder: updateOrder,
        deleteOrder: deleteOrder,
        soundService: soundService,
      );
    },
    seed: () => const OutwardState(status: OutwardLoadStatus.loaded),
    act: (bloc) => bloc.add(
      const OutwardOrderCreated(
        entryDate: '2026-12-21',
        customerId: 1,
        items: [
          OutwardLineInput(itemId: 1, mode: StockMode.kg, qty: 12.15),
        ],
      ),
    ),
    expect: () => const [
      OutwardState(
        status: OutwardLoadStatus.loaded,
        orders: [order],
        bannerTitle: 'OUT-2026-001 dispatched',
        bannerTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.dispatchOrder)).called(1);
    },
  );

  blocTest<OutwardBloc, OutwardState>(
    'emits conflict error message when server returns 409 insufficient stock',
    build: () {
      when(() => createOrder(any())).thenAnswer(
        (_) async => const FailureResult(
          ConflictFailure('Insufficient stock for LED Housing'),
        ),
      );
      return OutwardBloc(
        getOrders: getOrders,
        createOrder: createOrder,
        updateOrder: updateOrder,
        deleteOrder: deleteOrder,
        soundService: soundService,
      );
    },
    seed: () => const OutwardState(status: OutwardLoadStatus.loaded),
    act: (bloc) => bloc.add(
      const OutwardOrderCreated(
        entryDate: '2026-12-21',
        customerId: 1,
        items: [
          OutwardLineInput(itemId: 1, mode: StockMode.kg, qty: 999),
        ],
      ),
    ),
    expect: () => const [
      OutwardState(
        status: OutwardLoadStatus.loaded,
        errorMessage: 'Insufficient stock for LED Housing',
        errorTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.error)).called(1);
    },
  );
}
