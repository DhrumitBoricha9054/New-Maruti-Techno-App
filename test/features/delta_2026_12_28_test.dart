import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/utils/stock_mode.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/catalog/data/models/catalog_item_model.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/repositories/customer_repository.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/customers/domain/usecases/manage_customers.dart';
import 'package:flutter_application_1/features/inventory/data/models/inventory_models.dart';
import 'package:flutter_application_1/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';
import 'package:flutter_application_1/features/inward/presentation/pages/inward_page.dart';
import 'package:flutter_application_1/features/outward/data/models/outward_order_model.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/users/data/models/app_user_model.dart';
import 'package:flutter_application_1/features/users/domain/repositories/user_repository.dart';

class _MockSoundService extends Mock implements SoundEffectService {}

class _MockInwardRepository extends Mock implements InwardRepository {}

class _MockCustomerRepository extends Mock implements CustomerRepository {}

class _MockInventoryRepository extends Mock implements InventoryRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    registerFallbackValue(WarehouseSound.qcVerified);
  });

  group('28 Dec 2026 delta models and calculations', () {
    test('UserPlatform normalizes values and AppUserModel parses platform', () {
      expect(UserPlatform.normalize('WEB'), 'web');
      expect(UserPlatform.normalize('mobile'), 'mobile');
      expect(UserPlatform.normalize('unknown'), 'both');
      expect(UserPlatform.label('web'), 'Web Only');
      expect(UserPlatform.label('mobile'), 'Mobile Only');
      expect(UserPlatform.label('both'), 'Web & Mobile');

      final model = AppUserModel.fromJson({
        'id': 9,
        'username': 'floor1',
        'fullName': 'Floor Operator',
        'role': 'staff',
        'platform': 'mobile',
        'isActive': true,
        'pageAccess': ['dashboard', 'inward'],
      });
      final entity = model.toEntity();
      expect(entity.platform, 'mobile');
    });

    test('CatalogItem formats gm for customer items and kg for supplier items',
        () {
      final customerItem = CatalogItemModel.fromJson({
        'id': 1,
        'name': 'Silver Pin',
        'itemType': 'customer',
        'weight': 100,
        'process': 'Silver Plating',
        'surfaceArea': 789,
        'micron': 8,
        'coatingValue': 0.066276,
      }).toEntity();

      expect(customerItem.formattedWeight, '100 gm');
      expect(customerItem.formattedCoatingValue, '0.066276 g/pcs');
      expect(customerItem.isSystem, isFalse);

      final blankCalcItem = CatalogItemModel.fromJson({
        'id': 2,
        'name': 'No-Calc Pin',
        'itemType': 'customer',
        'weight': 50,
        'process': 'Nickel Plating',
        'coatingValue': null,
      }).toEntity();
      expect(blankCalcItem.formattedCoatingValue, 'Not available');

      final systemSupplierItem = CatalogItemModel.fromJson({
        'id': 9,
        'name': 'Silver Alloy',
        'itemType': 'supplier',
        'unitFormat': 'KG',
        'isSystem': true,
      }).toEntity();
      expect(systemSupplierItem.isSystem, isTrue);
      expect(systemSupplierItem.unitFormat, 'KG');
      expect(systemSupplierItem.formattedWeight, '0.000 kg');

      const proc = PlatingProcessOption(
        value: 'Silver Plating',
        label: 'Silver Plating',
        density: 10.5,
      );
      expect(proc.value, 'Silver Plating');
      expect(proc.label, 'Silver Plating');
      expect(proc.density, 10.5);
      expect(
        kDefaultPlatingProcesses.any((p) => p.label == 'Silver Plating'),
        isTrue,
      );
    });

    test('OutwardOrderModel parses metalConsumptions and AvailableCustomerStock tracks netWeight',
        () {
      final model = OutwardOrderModel.fromJson({
        'id': 5,
        'outwardNo': 'OUT-2026-005',
        'entryDate': '2026-12-28',
        'customerId': 1,
        'customerName': 'Apex Lighting',
        'items': [],
        'metalConsumptions': [
          {
            'customerItemId': 1,
            'supplierItemId': 9,
            'supplierItem': {'name': 'Silver Alloy', 'unitFormat': 'KG'},
            'process': 'Silver Plating',
            'pcsDispatched': 100,
            'coatingValueUsed': 0.066276,
            'qtyKg': 0.006628,
            'rate': 400,
            'costAmount': 2.65,
            'isShortage': true,
          },
        ],
      });
      final order = model.toEntity();
      expect(order.metalConsumptions.length, 1);
      final metal = order.metalConsumptions.first;
      expect(metal.itemName, 'Silver Alloy');
      expect(metal.unitFormat, 'KG');
      expect(metal.qtyKg, 0.006628);
      expect(metal.costAmount, 2.65);
      expect(metal.isShortage, isTrue);

      const netOnly = AvailableCustomerStock(itemId: 1, netWeight: 14.5);
      expect(netOnly.hasStock, isTrue);
    });

    test('InventoryStockBatchModel parses FIFO batch fields', () {
      final batch = InventoryStockBatchModel.fromJson({
        'id': 12,
        'piId': 4,
        'challanNo': 'PI-KG-001',
        'entryDate': '2026-12-28',
        'supplierName': 'Precious Metals Ltd',
        'initialQty': 10,
        'remainingQty': 9.943372,
        'rate': 400,
        'unitFormat': 'KG',
      }).toEntity();

      expect(batch.challanNo, 'PI-KG-001');
      expect(batch.initialQty, 10.0);
      expect(batch.remainingQty, 9.943372);
      expect(batch.rate, 400.0);
      expect(batch.unitFormat, 'KG');
    });

    test('StockModeX.autoCalcPcsFromNetWeightKg converts kg net weight using gm item weight',
        () {
      expect(
        StockModeX.autoCalcPcsFromNetWeightKg(
          netWeightKg: 2.5,
          itemWeightGm: 100,
        ),
        25.0,
      );
      expect(
        StockModeX.autoCalcPcsFromNetWeightKg(
          netWeightKg: 1.0,
          itemWeightGm: 30,
        ),
        33.333,
      );
      expect(
        StockModeX.autoCalcPcsFromNetWeightKg(
          netWeightKg: 0,
          itemWeightGm: 100,
        ),
        isNull,
      );
    });

    testWidgets(
        'showReceiveReceiptSheet auto-calculates PCS from Net Weight (kg) using gm item weight',
        (tester) async {
      await sl.reset();
      await initDependencies();

      final mockSound = _MockSoundService();
      when(() => mockSound.isMuted).thenReturn(false);
      when(() => mockSound.play(any())).thenAnswer((_) async {});
      sl.unregister<SoundEffectService>();
      sl.registerLazySingleton<SoundEffectService>(() => mockSound);

      final inwardRepo = _MockInwardRepository();
      final customerRepo = _MockCustomerRepository();
      final inventoryRepo = _MockInventoryRepository();
      final userRepo = _MockUserRepository();

      when(() => inwardRepo.getReceipts()).thenAnswer((_) async => const Success([]));
      when(() => customerRepo.getCustomers()).thenAnswer(
        (_) async => const Success([
          Customer(
            id: 1,
            name: 'Apex Lighting',
            items: [
              CatalogItem(
                id: 10,
                name: 'Silver Pin',
                itemType: ItemType.customer,
                weight: 100,
                process: 'Silver Plating',
              ),
            ],
          ),
        ]),
      );

      sl.unregister<InwardRepository>();
      sl.registerLazySingleton<InwardRepository>(() => inwardRepo);
      sl.unregister<CustomerRepository>();
      sl.registerLazySingleton<CustomerRepository>(() => customerRepo);
      sl.unregister<InventoryRepository>();
      sl.registerLazySingleton<InventoryRepository>(() => inventoryRepo);
      sl.unregister<UserRepository>();
      sl.registerLazySingleton<UserRepository>(() => userRepo);

      final inwardBloc = InwardBloc(
        getReceipts: GetInwardReceipts(inwardRepo),
        createReceipt: CreateInwardReceipt(inwardRepo),
        updateReceipt: UpdateInwardReceipt(inwardRepo),
        deleteReceipt: DeleteInwardReceipt(inwardRepo),
        soundService: mockSound,
      );
      final customerBloc = CustomerBloc(
        getCustomers: GetCustomers(customerRepo),
        createCustomer: CreateCustomer(customerRepo),
        updateCustomer: UpdateCustomer(customerRepo),
        deleteCustomer: DeleteCustomer(customerRepo),
        soundService: mockSound,
      )..add(const CustomersLoaded());
      addTearDown(() async {
        await inwardBloc.close();
        await customerBloc.close();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: inwardBloc),
              BlocProvider.value(value: customerBloc),
            ],
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showReceiveReceiptSheet(context),
                    child: const Text('Open Inward'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Open Inward'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apex Lighting (1 items)').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Silver Pin (100.000 gm/pc)').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Net Wt (kg)'),
        '2.5',
      );
      await tester.pump();

      final pcsField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'PCS qty'),
      );
      expect(pcsField.controller!.text, '25');
    });
  });
}
