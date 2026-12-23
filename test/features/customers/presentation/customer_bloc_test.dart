import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/usecases/manage_customers.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';

class MockGetCustomers extends Mock implements GetCustomers {}

class MockCreateCustomer extends Mock implements CreateCustomer {}

class MockUpdateCustomer extends Mock implements UpdateCustomer {}

class MockDeleteCustomer extends Mock implements DeleteCustomer {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockGetCustomers getCustomers;
  late MockCreateCustomer createCustomer;
  late MockUpdateCustomer updateCustomer;
  late MockDeleteCustomer deleteCustomer;
  late MockSoundEffectService soundService;

  const customer = Customer(
    id: 1,
    name: 'Apex Lighting',
    phone: '+91 98250 11220',
    email: 'orders@apex.com',
    items: [CatalogItem(id: 1, name: 'LED Housing', weight: 0.231)],
  );

  setUpAll(() {
    registerFallbackValue(const CustomerParams(name: 'Apex Lighting'));
    registerFallbackValue(WarehouseSound.statusUpdated);
  });

  setUp(() {
    getCustomers = MockGetCustomers();
    createCustomer = MockCreateCustomer();
    updateCustomer = MockUpdateCustomer();
    deleteCustomer = MockDeleteCustomer();
    soundService = MockSoundEffectService();
    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  blocTest<CustomerBloc, CustomerState>(
    'loads customers and assigned items',
    build: () {
      when(() => getCustomers(any()))
          .thenAnswer((_) async => const Success([customer]));
      return CustomerBloc(
        getCustomers: getCustomers,
        createCustomer: createCustomer,
        updateCustomer: updateCustomer,
        deleteCustomer: deleteCustomer,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const CustomersLoaded()),
    expect: () => const [
      CustomerState(status: CustomerLoadStatus.loading),
      CustomerState(
        status: CustomerLoadStatus.loaded,
        customers: [customer],
      ),
    ],
  );
}
