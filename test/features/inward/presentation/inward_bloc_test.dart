import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';

class MockGetInwardReceipts extends Mock implements GetInwardReceipts {}

class MockCreateInwardReceipt extends Mock implements CreateInwardReceipt {}

class MockUpdateInwardReceipt extends Mock implements UpdateInwardReceipt {}

class MockDeleteInwardReceipt extends Mock implements DeleteInwardReceipt {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetInwardReceipts getReceipts;
  late MockCreateInwardReceipt createReceipt;
  late MockUpdateInwardReceipt updateReceipt;
  late MockDeleteInwardReceipt deleteReceipt;
  late MockSoundEffectService soundService;

  const entry = InwardReceipt(
    id: 1,
    inwardNo: 'IN-2026-001',
    entryDate: '2026-12-21',
    customerId: 1,
    customerName: 'Apex Lighting',
    status: InwardStatus.pending,
    items: [
      InwardLineItem(
        id: 11,
        itemId: 1,
        itemName: 'LED Housing',
        itemWeight: 0.231,
        mode: StockMode.kg,
        qty: 10.231,
        remainingQty: 10.231,
        usedQty: 0,
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(const GetInwardReceiptsParams());
    registerFallbackValue(
      const InwardEntryParams(
        entryDate: '2026-12-21',
        customerId: 1,
        items: [],
      ),
    );
    registerFallbackValue(WarehouseSound.statusUpdated);
  });

  setUp(() {
    getReceipts = MockGetInwardReceipts();
    createReceipt = MockCreateInwardReceipt();
    updateReceipt = MockUpdateInwardReceipt();
    deleteReceipt = MockDeleteInwardReceipt();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<InwardBloc, InwardState>(
    'creates inward entry and emits banner',
    build: () {
      when(() => createReceipt(any())).thenAnswer((_) async => const Success(entry));
      return InwardBloc(
        getReceipts: getReceipts,
        createReceipt: createReceipt,
        updateReceipt: updateReceipt,
        deleteReceipt: deleteReceipt,
        soundService: soundService,
      );
    },
    seed: () => const InwardState(status: InwardLoadStatus.loaded),
    act: (bloc) => bloc.add(
      const InwardReceiptCreated(
        entryDate: '2026-12-21',
        customerId: 1,
        items: [
          InwardLineInput(itemId: 1, mode: StockMode.kg, qty: 10.231),
        ],
      ),
    ),
    expect: () => const [
      InwardState(
        status: InwardLoadStatus.loaded,
        receipts: [entry],
        bannerTitle: 'IN-2026-001 created',
        bannerTick: 1,
      ),
    ],
  );

  blocTest<InwardBloc, InwardState>(
    'emits 409 conflict message when deleting inward entry with dispatched stock',
    build: () {
      when(() => deleteReceipt(1)).thenAnswer(
        (_) async => const FailureResult(
          ConflictFailure('Cannot delete inward entry with dispatched stock.'),
        ),
      );
      return InwardBloc(
        getReceipts: getReceipts,
        createReceipt: createReceipt,
        updateReceipt: updateReceipt,
        deleteReceipt: deleteReceipt,
        soundService: soundService,
      );
    },
    seed: () => const InwardState(
      status: InwardLoadStatus.loaded,
      receipts: [entry],
    ),
    act: (bloc) => bloc.add(const InwardReceiptDeleted(1)),
    expect: () => const [
      InwardState(
        status: InwardLoadStatus.loaded,
        receipts: [entry],
        activeActionId: 1,
      ),
      InwardState(
        status: InwardLoadStatus.loaded,
        receipts: [entry],
        errorMessage: 'Cannot delete inward entry with dispatched stock.',
        errorTick: 1,
      ),
    ],
  );
}
