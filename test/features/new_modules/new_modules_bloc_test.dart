import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/employees/domain/entities/employee_entities.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';
import 'package:flutter_application_1/features/history/data/history_repository.dart';
import 'package:flutter_application_1/features/history/presentation/bloc/history_bloc.dart';
import 'package:flutter_application_1/features/inventory/domain/entities/inventory_item.dart';
import 'package:flutter_application_1/features/inventory/domain/usecases/manage_inventory.dart';
import 'package:flutter_application_1/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:flutter_application_1/features/pi/domain/entities/purchase_order.dart';
import 'package:flutter_application_1/features/pi/domain/usecases/manage_purchase_orders.dart';
import 'package:flutter_application_1/features/pi/presentation/bloc/pi_bloc.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';

class MockGetInventoryStock extends Mock implements GetInventoryStock {}

class MockAdjustInventoryStock extends Mock implements AdjustInventoryStock {}

class MockGetPurchaseOrders extends Mock implements GetPurchaseOrders {}

class MockCreatePurchaseOrder extends Mock implements CreatePurchaseOrder {}

class MockUpdatePurchaseOrder extends Mock implements UpdatePurchaseOrder {}

class MockDeletePurchaseOrder extends Mock implements DeletePurchaseOrder {}

class MockEmployeesRepository extends Mock implements EmployeesRepository {}

class MockReportsRepository extends Mock implements ReportsRepository {}

class MockHistoryRepository extends Mock implements HistoryRepository {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

void main() {
  late MockSoundEffectService soundService;
  late MockGetInventoryStock getInventoryStock;
  late MockAdjustInventoryStock adjustInventoryStock;
  late MockGetPurchaseOrders getPurchaseOrders;
  late MockCreatePurchaseOrder createPurchaseOrder;
  late MockUpdatePurchaseOrder updatePurchaseOrder;
  late MockDeletePurchaseOrder deletePurchaseOrder;
  late MockEmployeesRepository employeesRepo;
  late MockReportsRepository reportsRepo;
  late MockHistoryRepository historyRepo;

  setUpAll(() {
    registerFallbackValue(const GetInventoryStockParams());
    registerFallbackValue(ReportType.monthly);
    registerFallbackValue(WarehouseSound.statusUpdated);
  });

  setUp(() {
    soundService = MockSoundEffectService();
    getInventoryStock = MockGetInventoryStock();
    adjustInventoryStock = MockAdjustInventoryStock();
    getPurchaseOrders = MockGetPurchaseOrders();
    createPurchaseOrder = MockCreatePurchaseOrder();
    updatePurchaseOrder = MockUpdatePurchaseOrder();
    deletePurchaseOrder = MockDeletePurchaseOrder();
    employeesRepo = MockEmployeesRepository();
    reportsRepo = MockReportsRepository();
    historyRepo = MockHistoryRepository();
    when(() => soundService.play(any())).thenAnswer((_) async {});
  });

  const stockItem = InventoryStockItem(
    id: 2,
    name: 'Chromate Salt',
    itemType: ItemType.supplier,
    unitFormat: 'KG',
    stockQty: 42.5,
  );

  blocTest<InventoryBloc, InventoryState>(
    'InventoryBloc loads supplier stock by default',
    build: () {
      when(() => getInventoryStock(any()))
          .thenAnswer((_) async => const Success([stockItem]));
      return InventoryBloc(
        getStock: getInventoryStock,
        adjustStock: adjustInventoryStock,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const InventoryLoaded()),
    expect: () => const [
      InventoryState(status: InventoryLoadStatus.loading),
      InventoryState(
        status: InventoryLoadStatus.loaded,
        items: [stockItem],
      ),
    ],
  );

  const po = PurchaseOrder(
    id: 1,
    challanNo: 'CH-1001',
    entryDate: '2026-12-25',
    supplierId: 8,
    supplierName: 'Shree Chemicals',
    items: [],
  );

  blocTest<PiBloc, PiState>(
    'PiBloc loads purchase orders',
    build: () {
      when(() => getPurchaseOrders(any()))
          .thenAnswer((_) async => const Success([po]));
      return PiBloc(
        getPurchases: getPurchaseOrders,
        createPurchase: createPurchaseOrder,
        updatePurchase: updatePurchaseOrder,
        deletePurchase: deletePurchaseOrder,
        soundService: soundService,
      );
    },
    act: (bloc) => bloc.add(const PiLoaded()),
    expect: () => const [
      PiState(status: PiLoadStatus.loading),
      PiState(status: PiLoadStatus.loaded, orders: [po]),
    ],
  );

  const staff = Employee(id: 1, name: 'Ramesh Patel', hourlyRate: 120.0);

  blocTest<EmployeesBloc, EmployeesState>(
    'EmployeesBloc loads staff, attendance, advances, and settlements',
    build: () {
      when(
        () => employeesRepo.getEmployees(
          includeInactive: any(named: 'includeInactive'),
        ),
      ).thenAnswer((_) async => const Success([staff]));
      when(() => employeesRepo.getAttendance(any()))
          .thenAnswer((_) async => const Success([]));
      when(
        () => employeesRepo.getAdvances(employeeId: any(named: 'employeeId')),
      ).thenAnswer((_) async => const Success([]));
      when(
        () => employeesRepo.getSettlements(employeeId: any(named: 'employeeId')),
      ).thenAnswer((_) async => const Success([]));
      return EmployeesBloc(repo: employeesRepo, soundService: soundService);
    },
    act: (bloc) => bloc.add(const EmployeesLoaded('2026-12-25')),
    expect: () => const [
      EmployeesState(loading: true, attendanceDate: '2026-12-25'),
      EmployeesState(
        loading: false,
        attendanceDate: '2026-12-25',
        employees: [staff],
      ),
    ],
  );

  blocTest<EmployeesBloc, EmployeesState>(
    'EmployeesBloc reorders staff and calls API',
    build: () {
      when(() => employeesRepo.reorderEmployees(any()))
          .thenAnswer((_) async => const Success(null));
      return EmployeesBloc(repo: employeesRepo, soundService: soundService);
    },
    seed: () => const EmployeesState(
      attendanceDate: '2026-12-25',
      employees: [
        staff,
        Employee(id: 2, name: 'Suresh Desai', hourlyRate: 110.0),
      ],
    ),
    act: (bloc) => bloc.add(const EmployeesReordered([2, 1])),
    verify: (bloc) {
      expect(bloc.state.employees.map((e) => e.id).toList(), [2, 1]);
      verify(() => employeesRepo.reorderEmployees([2, 1])).called(1);
    },
  );

  blocTest<ReportsBloc, ReportsState>(
    'ReportsBloc fetches report with supplierId and search filters',
    build: () {
      const payload = ReportPayload(
        rows: [
          {'month': '2026-12', 'inwardPcs': 100},
        ],
      );
      when(
        () => reportsRepo.fetchReport(
          type: any(named: 'type'),
          from: any(named: 'from'),
          to: any(named: 'to'),
          month: any(named: 'month'),
          customerId: any(named: 'customerId'),
          supplierId: any(named: 'supplierId'),
          search: any(named: 'search'),
        ),
      ).thenAnswer((_) async => const Success(payload));
      return ReportsBloc(reportsRepo);
    },
    act: (bloc) => bloc.add(
      const ReportFiltersUpdated(
        from: '2026-12-01',
        to: '2026-12-25',
        supplierId: 8,
        search: 'Shree',
      ),
    ),
    verify: (bloc) {
      expect(bloc.state.loading, isFalse);
      expect(bloc.state.supplierId, 8);
      expect(bloc.state.search, 'Shree');
      expect(bloc.state.payload.rows.length, 1);
    },
  );

  blocTest<HistoryBloc, HistoryState>(
    'HistoryBloc loads audit logs cleanly',
    build: () {
      when(
        () => historyRepo.getHistory(
          search: any(named: 'search'),
          module: any(named: 'module'),
          action: any(named: 'action'),
        ),
      ).thenAnswer(
        (_) async => const Success([
          UserHistoryLog(
            id: 1,
            username: 'KADMIN',
            fullName: 'KADMIN',
            module: 'pi',
            action: 'create',
            refLabel: 'CH-1001',
          ),
        ]),
      );
      return HistoryBloc(historyRepo);
    },
    act: (bloc) => bloc.add(const HistoryLoaded()),
    expect: () => const [
      HistoryState(loading: true),
      HistoryState(
        loading: false,
        logs: [
          UserHistoryLog(
            id: 1,
            username: 'KADMIN',
            fullName: 'KADMIN',
            module: 'pi',
            action: 'create',
            refLabel: 'CH-1001',
          ),
        ],
      ),
    ],
  );
}
