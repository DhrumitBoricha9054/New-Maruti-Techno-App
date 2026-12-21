import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';

class MockGetInwardReceipts extends Mock implements GetInwardReceipts {}

class MockVerifyInwardQc extends Mock implements VerifyInwardQc {}

class MockCreateInwardReceipt extends Mock implements CreateInwardReceipt {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetInwardReceipts getReceipts;
  late MockVerifyInwardQc verifyQc;
  late MockCreateInwardReceipt createReceipt;
  late MockSoundEffectService soundService;

  final pendingReceipt = InwardReceipt(
    id: 'INW-2040',
    supplierName: 'Osram Opto Supply',
    itemName: 'Trimless Gimbal Downlight 3000K',
    quantity: 220,
    status: InwardStatus.pendingQc,
    dock: 'Dock 2',
    timestamp: DateTime(2026, 12, 20, 14, 15),
  );

  final verifiedReceipt = pendingReceipt.copyWith(status: InwardStatus.received);

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(WarehouseSound.qcVerified);
  });

  setUp(() {
    getReceipts = MockGetInwardReceipts();
    verifyQc = MockVerifyInwardQc();
    createReceipt = MockCreateInwardReceipt();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<InwardBloc, InwardState>(
    'verifies QC, updates receipt status, and plays qcVerified sound',
    build: () {
      when(() => verifyQc('INW-2040')).thenAnswer((_) async => Success(verifiedReceipt));
      return InwardBloc(
        getReceipts: getReceipts,
        verifyQc: verifyQc,
        createReceipt: createReceipt,
        soundService: soundService,
      );
    },
    seed: () => InwardState(
      status: InwardLoadStatus.loaded,
      receipts: [pendingReceipt],
    ),
    act: (bloc) => bloc.add(const InwardQcVerifyRequested('INW-2040')),
    expect: () => [
      InwardState(
        status: InwardLoadStatus.loaded,
        receipts: [pendingReceipt],
        activeActionId: 'INW-2040',
      ),
      InwardState(
        status: InwardLoadStatus.loaded,
        receipts: [verifiedReceipt],
        bannerTitle: 'INW-2040 QC verified',
        bannerTick: 1,
      ),
    ],
    verify: (_) {
      verify(() => soundService.play(WarehouseSound.qcVerified)).called(1);
    },
  );
}
