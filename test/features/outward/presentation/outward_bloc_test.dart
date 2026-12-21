import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';

class MockGetOutwardOrders extends Mock implements GetOutwardOrders {}

class MockUpdateOutwardOrderStatus extends Mock implements UpdateOutwardOrderStatus {}

class MockCreateOutwardOrder extends Mock implements CreateOutwardOrder {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetOutwardOrders getOrders;
  late MockUpdateOutwardOrderStatus updateStatus;
  late MockCreateOutwardOrder createOrder;
  late MockSoundEffectService soundService;

  final packingOrder = OutwardOrder(
    id: 'OUT-8834',
    clientName: 'Meridian Studio',
    carrier: 'FedEx Freight',
    destination: 'San Jose, CA',
    units: 185,
    status: OutwardStatus.packing,
    updatedAt: DateTime(2026, 12, 20, 14, 30),
  );

  final inTransitOrder = packingOrder.copyWith(status: OutwardStatus.inTransit);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(
      const UpdateOutwardStatusParams(
        orderId: 'OUT-8834',
        status: OutwardStatus.inTransit,
      ),
    );
    registerFallbackValue(WarehouseSound.dispatchOrder);
  });

  setUp(() {
    getOrders = MockGetOutwardOrders();
    updateStatus = MockUpdateOutwardOrderStatus();
    createOrder = MockCreateOutwardOrder();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<OutwardBloc, OutwardState>(
    'loads outward orders cleanly',
    build: () {
      when(() => getOrders(any())).thenAnswer((_) async => Success([packingOrder]));
      return OutwardBloc(
        getOrders: getOrders,
        updateStatus: updateStatus,
        createOrder: createOrder,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const OutwardOrdersLoaded()),
    expect: () => [
      const OutwardState(status: OutwardLoadStatus.loading),
      OutwardState(
        status: OutwardLoadStatus.loaded,
        orders: [packingOrder],
      ),
    ],
  );

  blocTest<OutwardBloc, OutwardState>(
    'marks order ready, plays dispatch sound, and emits banner',
    build: () {
      when(() => updateStatus(any())).thenAnswer((_) async => Success(inTransitOrder));
      return OutwardBloc(
        getOrders: getOrders,
        updateStatus: updateStatus,
        createOrder: createOrder,
        soundService: soundService,
      );
    },
    seed: () => OutwardState(
      status: OutwardLoadStatus.loaded,
      orders: [packingOrder],
    ),
    act: (bloc) => bloc.add(
      const OutwardOrderStatusUpdated(
        orderId: 'OUT-8834',
        nextStatus: OutwardStatus.inTransit,
      ),
    ),
    expect: () => [
      OutwardState(
        status: OutwardLoadStatus.loaded,
        orders: [packingOrder],
        activeActionId: 'OUT-8834',
      ),
      OutwardState(
        status: OutwardLoadStatus.loaded,
        orders: [inTransitOrder],
        lastUpdatedOrderId: 'OUT-8834',
        bannerTitle: 'OUT-8834 marked ready',
        bannerTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.dispatchOrder)).called(1);
    },
  );
}
