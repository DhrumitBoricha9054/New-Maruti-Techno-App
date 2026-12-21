import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';

class MockGetCatalogItems extends Mock implements GetCatalogItems {}

class MockRestockCatalogItem extends Mock implements RestockCatalogItem {}

class MockAddCatalogItem extends Mock implements AddCatalogItem {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetCatalogItems getItems;
  late MockRestockCatalogItem restockItem;
  late MockAddCatalogItem addItem;
  late MockSoundEffectService soundService;

  const criticalDriver = CatalogItem(
    sku: 'LC-DRV-24V',
    name: '24V Constant Driver 150W',
    category: ItemCategory.drivers,
    quantity: 14,
    reorderAt: 50,
    maxCapacity: 100,
    binLocation: 'Bay B-04',
    unitValue: 185,
  );

  const restockedDriver = CatalogItem(
    sku: 'LC-DRV-24V',
    name: '24V Constant Driver 150W',
    category: ItemCategory.drivers,
    quantity: 64,
    reorderAt: 50,
    maxCapacity: 100,
    binLocation: 'Bay B-04',
    unitValue: 185,
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(const RestockItemParams(sku: 'LC-DRV-24V', addedUnits: 50));
    registerFallbackValue(WarehouseSound.qcVerified);
  });

  setUp(() {
    getItems = MockGetCatalogItems();
    restockItem = MockRestockCatalogItem();
    addItem = MockAddCatalogItem();
    soundService = MockSoundEffectService();

    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<CatalogBloc, CatalogState>(
    'restocks SKU and transitions health from critical to healthy',
    build: () {
      when(() => restockItem(any())).thenAnswer((_) async => const Success(restockedDriver));
      return CatalogBloc(
        getItems: getItems,
        restockItem: restockItem,
        addItem: addItem,
        soundService: soundService,
      );
    },
    seed: () => const CatalogState(
      status: CatalogLoadStatus.loaded,
      items: [criticalDriver],
    ),
    act: (bloc) => bloc.add(
      const CatalogItemRestocked(sku: 'LC-DRV-24V', addedUnits: 50),
    ),
    expect: () => [
      const CatalogState(
        status: CatalogLoadStatus.loaded,
        items: [restockedDriver],
        bannerTitle: 'LC-DRV-24V restocked (+50)',
        bannerTick: 1,
      ),
    ],
  );
}
