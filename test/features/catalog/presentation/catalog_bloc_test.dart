import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';

class MockGetCatalogItems extends Mock implements GetCatalogItems {}

class MockCreateCatalogItem extends Mock implements CreateCatalogItem {}

class MockUpdateCatalogItem extends Mock implements UpdateCatalogItem {}

class MockDeleteCatalogItem extends Mock implements DeleteCatalogItem {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetCatalogItems getItems;
  late MockCreateCatalogItem createItem;
  late MockUpdateCatalogItem updateItem;
  late MockDeleteCatalogItem deleteItem;
  late MockSoundEffectService soundService;

  const createdItem = CatalogItem(
    id: 1,
    name: 'LED Housing',
    weight: 0.231,
    description: 'Body casting',
  );

  setUpAll(() {
    registerFallbackValue(const CreateCatalogItemParams(name: 'LED Housing'));
    registerFallbackValue(const UpdateCatalogItemParams(id: 1, name: 'LED Housing'));
    registerFallbackValue(WarehouseSound.statusUpdated);
  });

  setUp(() {
    getItems = MockGetCatalogItems();
    createItem = MockCreateCatalogItem();
    updateItem = MockUpdateCatalogItem();
    deleteItem = MockDeleteCatalogItem();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<CatalogBloc, CatalogState>(
    'creates item via API usecase and emits banner',
    build: () {
      when(() => createItem(any()))
          .thenAnswer((_) async => const Success(createdItem));
      return CatalogBloc(
        getItems: getItems,
        createItem: createItem,
        updateItem: updateItem,
        deleteItem: deleteItem,
        soundService: soundService,
      );
    },
    seed: () => const CatalogState(status: CatalogLoadStatus.loaded),
    act: (bloc) => bloc.add(
      const CatalogItemCreated(
        name: 'LED Housing',
        weight: 0.231,
        description: 'Body casting',
      ),
    ),
    expect: () => const [
      CatalogState(
        status: CatalogLoadStatus.loaded,
        items: [createdItem],
        bannerTitle: 'LED Housing added',
        bannerTick: 1,
      ),
    ],
  );

  blocTest<CatalogBloc, CatalogState>(
    'emits conflict error message when deleting referenced item returns 409',
    build: () {
      when(() => deleteItem(1)).thenAnswer(
        (_) async => const FailureResult(
          ConflictFailure('Item is referenced by inward/outward entries.'),
        ),
      );
      return CatalogBloc(
        getItems: getItems,
        createItem: createItem,
        updateItem: updateItem,
        deleteItem: deleteItem,
        soundService: soundService,
      );
    },
    seed: () => const CatalogState(
      status: CatalogLoadStatus.loaded,
      items: [createdItem],
    ),
    act: (bloc) => bloc.add(const CatalogItemDeleted(1)),
    expect: () => const [
      CatalogState(
        status: CatalogLoadStatus.loaded,
        items: [createdItem],
        errorMessage: 'Item is referenced by inward/outward entries.',
        errorTick: 1,
      ),
    ],
  );
}
