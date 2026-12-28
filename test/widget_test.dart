import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:flutter_application_1/core/di/injection_container.dart';
import 'package:flutter_application_1/core/network/sync_version_service.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/core/theme/app_theme.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/core/widgets/app_buttons.dart';
import 'package:flutter_application_1/core/widgets/lucide_icon.dart';
import 'package:flutter_application_1/core/widgets/orbital_brand_logo.dart';
import 'package:flutter_application_1/core/widgets/state_cards.dart';
import 'package:flutter_application_1/core/widgets/warehouse_card.dart';
import 'package:flutter_application_1/core/widgets/warehouse_date_field.dart';
import 'package:flutter_application_1/core/widgets/warehouse_sheet.dart';
import 'package:flutter_application_1/features/auth/domain/entities/user_session.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/auth_entry_stage.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/login_page.dart';
import 'package:flutter_application_1/features/auth/presentation/pages/splash_page.dart';
import 'package:flutter_application_1/features/catalog/domain/entities/catalog_item.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:flutter_application_1/features/customers/domain/entities/customer.dart';
import 'package:flutter_application_1/features/customers/domain/repositories/customer_repository.dart';
import 'package:flutter_application_1/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/dashboard/presentation/pages/home_page.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';
import 'package:flutter_application_1/features/history/data/history_repository.dart';
import 'package:flutter_application_1/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';
import 'package:flutter_application_1/features/pi/domain/repositories/pi_repository.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/shell/presentation/pages/warehouse_shell_page.dart';
import 'package:flutter_application_1/features/users/domain/repositories/user_repository.dart';

class MockAuthBloc extends Mock implements AuthBloc {}

class MockSoundEffectService extends Mock implements SoundEffectService {}

class MockDashboardRepository extends Mock implements DashboardRepository {}

class MockInwardRepository extends Mock implements InwardRepository {}

class MockOutwardRepository extends Mock implements OutwardRepository {}

class MockCatalogRepository extends Mock implements CatalogRepository {}

class MockCustomerRepository extends Mock implements CustomerRepository {}

class MockUserRepository extends Mock implements UserRepository {}

class MockPiRepository extends Mock implements PiRepository {}

class MockInventoryRepository extends Mock implements InventoryRepository {}

class MockEmployeesRepository extends Mock implements EmployeesRepository {}

class MockReportsRepository extends Mock implements ReportsRepository {}

class MockHistoryRepository extends Mock implements HistoryRepository {}

void main() {
  late MockDashboardRepository dashboardRepo;
  late MockInwardRepository inwardRepo;
  late MockOutwardRepository outwardRepo;
  late MockCatalogRepository catalogRepo;
  late MockCustomerRepository customerRepo;
  late MockUserRepository userRepo;
  late MockPiRepository piRepo;
  late MockInventoryRepository inventoryRepo;
  late MockEmployeesRepository employeesRepo;
  late MockReportsRepository reportsRepo;
  late MockHistoryRepository historyRepo;

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    registerFallbackValue(WarehouseSound.dispatchOrder);
    registerFallbackValue(ItemType.supplier);

    await sl.reset();
    await initDependencies();

    if (sl.isRegistered<SyncVersionService>()) {
      sl.unregister<SyncVersionService>();
    }

    sl.unregister<SoundEffectService>();
    final mockSound = MockSoundEffectService();
    when(() => mockSound.isMuted).thenReturn(false);
    when(() => mockSound.play(any())).thenAnswer((_) async {});
    sl.registerLazySingleton<SoundEffectService>(() => mockSound);

    dashboardRepo = MockDashboardRepository();
    inwardRepo = MockInwardRepository();
    outwardRepo = MockOutwardRepository();
    catalogRepo = MockCatalogRepository();
    customerRepo = MockCustomerRepository();
    userRepo = MockUserRepository();
    piRepo = MockPiRepository();
    inventoryRepo = MockInventoryRepository();
    employeesRepo = MockEmployeesRepository();
    reportsRepo = MockReportsRepository();
    historyRepo = MockHistoryRepository();

    sl.unregister<DashboardRepository>();
    sl.registerLazySingleton<DashboardRepository>(() => dashboardRepo);

    sl.unregister<InwardRepository>();
    sl.registerLazySingleton<InwardRepository>(() => inwardRepo);

    sl.unregister<OutwardRepository>();
    sl.registerLazySingleton<OutwardRepository>(() => outwardRepo);

    sl.unregister<CatalogRepository>();
    sl.registerLazySingleton<CatalogRepository>(() => catalogRepo);

    sl.unregister<CustomerRepository>();
    sl.registerLazySingleton<CustomerRepository>(() => customerRepo);

    sl.unregister<UserRepository>();
    sl.registerLazySingleton<UserRepository>(() => userRepo);

    sl.unregister<PiRepository>();
    sl.registerLazySingleton<PiRepository>(() => piRepo);

    sl.unregister<InventoryRepository>();
    sl.registerLazySingleton<InventoryRepository>(() => inventoryRepo);

    sl.unregister<EmployeesRepository>();
    sl.registerLazySingleton<EmployeesRepository>(() => employeesRepo);

    sl.unregister<ReportsRepository>();
    sl.registerLazySingleton<ReportsRepository>(() => reportsRepo);

    sl.unregister<HistoryRepository>();
    sl.registerLazySingleton<HistoryRepository>(() => historyRepo);

    when(() => dashboardRepo.getDashboard()).thenAnswer(
      (_) async => const Success(
        DashboardSummary(
          kpis: DashboardKpis(
            totalItems: 12,
            totalCustomers: 5,
            totalSuppliers: 3,
            totalInwards: 24,
            pendingInwards: 6,
            partialInwards: 8,
            completedInwards: 10,
            totalOutwards: 18,
          ),
          dailyActivity: [
            DailyActivityPoint(
              date: '2026-12-25',
              label: '25 Dec',
              inwardCount: 5,
              outwardCount: 3,
            ),
            DailyActivityPoint(
              date: '2026-12-26',
              label: '26 Dec',
              inwardCount: 7,
              outwardCount: 4,
            ),
          ],
          piMonthly: [
            PiMonthlyPoint(
              month: '2026-11',
              label: 'Nov 26',
              subtotal: 8000,
              gstAmount: 1440,
              grandTotal: 9440,
              count: 2,
            ),
            PiMonthlyPoint(
              month: '2026-12',
              label: 'Dec 26',
              subtotal: 12000,
              gstAmount: 2160,
              grandTotal: 14160,
              count: 3,
            ),
          ],
          employeesToday: EmployeesTodaySummary(
            date: '2026-12-26',
            presentCount: 6,
            absentCount: 1,
            totalHours: 48.0,
          ),
          allItems: [
            DashboardItemSummary(
              id: 1,
              name: 'LED Housing',
              itemType: 'customer',
              inwardCount: 4,
              outwardCount: 2,
              piCount: 0,
            ),
          ],
          stockBalance: [
            StockBalanceItem(
              itemId: 1,
              itemName: 'LED Housing',
              remainingPcs: 50,
              remainingKg: 12.35,
            ),
          ],
          recentInwards: [
            RecentInwardItem(
              id: 10,
              inwardNo: 'IN-2026-010',
              entryDate: '2026-12-21',
              customerName: 'Apex Lighting',
              status: 'partial',
            ),
          ],
        ),
      ),
    );

    when(() => inwardRepo.getReceipts()).thenAnswer(
      (_) async => const Success([
        InwardReceipt(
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
              mode: StockMode.kg,
              qty: 10.231,
              remainingQty: 10.231,
              usedQty: 0,
            ),
          ],
        ),
      ]),
    );

    when(() => outwardRepo.getOrders()).thenAnswer(
      (_) async => const Success([
        OutwardOrder(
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
                  qty: 12.15,
                ),
              ],
            ),
          ],
        ),
      ]),
    );

    when(() => outwardRepo.getOpenCustomerIds())
        .thenAnswer((_) async => const Success([1]));

    when(() => catalogRepo.getPlatingProcesses())
        .thenAnswer((_) async => const Success(kDefaultPlatingProcesses));

    when(() => catalogRepo.getItems()).thenAnswer(
      (_) async => const Success([
        CatalogItem(
          id: 1,
          name: 'LED Housing',
          weight: 0.231,
          description: 'Body casting',
        ),
      ]),
    );

    when(() => customerRepo.getCustomers()).thenAnswer(
      (_) async => const Success([
        Customer(
          id: 1,
          name: 'Apex Lighting',
          phone: '+91 98250 11220',
          email: 'orders@apex.com',
          items: [
            CatalogItem(
              id: 1,
              name: 'LED Housing',
              weight: 0.231,
              description: 'Body casting',
            ),
          ],
        ),
      ]),
    );

    when(() => userRepo.getUsers()).thenAnswer((_) async => const Success([]));
    when(
      () => piRepo.getPurchases(
        search: any(named: 'search'),
        from: any(named: 'from'),
        to: any(named: 'to'),
        supplierId: any(named: 'supplierId'),
      ),
    ).thenAnswer((_) async => const Success([]));
    when(
      () => inventoryRepo.getStock(
        type: any(named: 'type'),
        search: any(named: 'search'),
      ),
    ).thenAnswer((_) async => const Success([]));
    when(() => employeesRepo.getEmployees(includeInactive: any(named: 'includeInactive')))
        .thenAnswer((_) async => const Success([]));
    when(() => employeesRepo.getAttendance(any()))
        .thenAnswer((_) async => const Success([]));
    when(() => employeesRepo.getAdvances(employeeId: any(named: 'employeeId')))
        .thenAnswer((_) async => const Success([]));
    when(() => employeesRepo.getSettlements(employeeId: any(named: 'employeeId')))
        .thenAnswer((_) async => const Success([]));
    when(
      () => historyRepo.getHistory(
        search: any(named: 'search'),
        module: any(named: 'module'),
        action: any(named: 'action'),
      ),
    ).thenAnswer((_) async => const Success([]));
  });

  testWidgets('SplashPage renders NMT orbital branding centered on screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const SplashPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.text('New Maruti Techno', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('PLATING PROCESS'), findsOneWidget);
    expect(find.text('Loading New Maruti Techno'), findsOneWidget);

    final screenSize = tester.view.physicalSize / tester.view.devicePixelRatio;
    final logoFinder = find.byType(OrbitalBrandLogo);
    final logoCenter = tester.getCenter(logoFinder);
    expect(tester.getSize(logoFinder).width, SplashPage.logoSize);
    expect(SplashPage.logoSize, 200);
    expect(logoCenter.dx, closeTo(screenSize.width / 2, 1.0));
    expect(logoCenter.dy, lessThan(screenSize.height * 0.55));
    expect(logoCenter.dy, greaterThan(screenSize.height * 0.25));
  });

  testWidgets(
      'AuthEntryStage smoothly morphs OrbitalBrandLogo from Splash to Login',
      (tester) async {
    final authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const AuthState(status: AuthStatus.checking),
    );
    when(() => authBloc.stream).thenAnswer(
      (_) => const Stream<AuthState>.empty(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const AuthEntryStage(isSplash: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final startRect = tester.getRect(find.byType(OrbitalBrandLogo));
    expect(startRect.width, SplashPage.logoSize);

    // Switch from Splash to Login and inspect mid-flight interpolation.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const AuthEntryStage(isSplash: false),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final midFinder = find.byType(OrbitalBrandLogo);
    expect(midFinder, findsOneWidget);
    final midRect = tester.getRect(midFinder);
    expect(midRect.width, lessThan(SplashPage.logoSize));
    expect(midRect.width, greaterThan(LoginPage.logoSize));
    expect(midRect.top, lessThan(startRect.top));

    // Finish transition and verify final LoginPage logo size & handoff.
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 100));

    final endFinder = find.byType(OrbitalBrandLogo);
    expect(endFinder, findsOneWidget);
    expect(tester.getSize(endFinder).width, LoginPage.logoSize);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  test('arrowDown Lottie animation stays visible with 100% opacity', () {
    final jsonMap = jsonDecode(
      File('assets/animations/arrowDown.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final layers = jsonMap['layers'] as List<dynamic>;
    final layer0 = layers.first as Map<String, dynamic>;
    final ks = layer0['ks'] as Map<String, dynamic>;
    final opacity = ks['o'] as Map<String, dynamic>;

    expect(opacity['a'], 0);
    expect(opacity['k'], 100);
  });

  testWidgets('Top notification and alert banners render at top of screen',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElevatedButton(
                    onPressed: () => showWarehouseSuccessBanner(
                      context,
                      title: 'OUT-2026-001 dispatched',
                      subtitle: 'Success',
                    ),
                    child: const Text('Show Success'),
                  ),
                  ElevatedButton(
                    onPressed: () => showWarehouseAlertBanner(
                      context,
                      title: 'Outward Alert',
                      subtitle: 'Insufficient stock',
                    ),
                    child: const Text('Show Alert'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final screenHeight =
        (tester.view.physicalSize / tester.view.devicePixelRatio).height;

    await tester.tap(find.text('Show Success'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('OUT-2026-001 dispatched'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('OUT-2026-001 dispatched')).dy,
      lessThan(screenHeight * 0.25),
    );

    await tester.tap(find.text('Show Alert'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Outward Alert'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Outward Alert')).dy,
      lessThan(screenHeight * 0.25),
    );

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('LoginPage renders Welcome back dome form with Username input',
      (tester) async {
    final authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const AuthState(status: AuthStatus.unauthenticated),
    );
    when(() => authBloc.stream).thenAnswer(
      (_) => const Stream<AuthState>.empty(),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AuthBloc>.value(
          value: authBloc,
          child: const LoginPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Full-screen state views render expected redesigned copy',
      (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WarehouseNetworkErrorView(onRetry: () => retried = true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No internet connection'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(retried, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WarehouseSystemErrorView(onRetry: () {}),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Error code: 500'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: WarehouseSlowLoadingView(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Fetching your latest data'), findsOneWidget);
  });

  testWidgets('WarehouseShellPage navigates across Home, Inward, Outward, Items',
      (tester) async {
    const adminSession = UserSession(
      id: '3',
      username: 'KADMIN',
      fullName: 'KADMIN',
      firstName: 'KADMIN',
      initials: 'KA',
      role: 'admin',
      pageAccess: [
        'dashboard',
        'inward',
        'outward',
        'item',
        'customer',
        'report',
        'users',
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const WarehouseShellPage(session: adminSession),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Daily Activities'), findsOneWidget);
    expect(find.text('Purchase (PI) · 6 Months'), findsOneWidget);
    expect(find.text('Employees Today'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('KADMIN'), findsOneWidget);
    expect(find.text('Remaining stock balance'), findsOneWidget);
    expect(find.text('Stock balance'), findsOneWidget);
    expect(find.text('Recent inwards'), findsOneWidget);

    // Notification bell opens Live Plant Summary panel anchored at top.
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is AppLucideIcon && w.glyph == LucideGlyph.bell,
      ),
    );
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Live Plant Summary'), findsOneWidget);
    await tester.tap(find.text('Dismiss'));
    await tester.pump(const Duration(milliseconds: 350));

    // Tap "+ New" oval button to open floating quick-action pills including RBAC pages.
    await tester.tap(find.text('New'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Dispatch'), findsOneWidget);
    expect(find.text('Receive stock'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Purchase (PI)'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('Employees'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Activity History'), findsOneWidget);
    expect(find.text('Users & RBAC'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.tap(find.byKey(const ValueKey('nav-inward')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Inward receipts'), findsOneWidget);
    expect(find.text('IN-2026-001 · 2026-12-21'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-outward')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Outward dispatch'), findsOneWidget);
    expect(find.text('OUT-2026-001 · 2026-12-21'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-items')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Item catalog'), findsOneWidget);
    expect(find.text('LED Housing'), findsOneWidget);
  });

  testWidgets('WarehouseShellPage hides tabs not in user pageAccess (RBAC)',
      (tester) async {
    const viewerSession = UserSession(
      id: '9',
      username: 'viewer1',
      fullName: 'Viewer One',
      firstName: 'Viewer',
      initials: 'VO',
      role: 'viewer',
      pageAccess: ['dashboard', 'item'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const WarehouseShellPage(session: viewerSession),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey('nav-home')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-items')), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-inward')), findsNothing);
    expect(find.byKey(const ValueKey('nav-outward')), findsNothing);

    // Non-admins must never see Users & Access Control or Users & RBAC.
    const operatorWithUsersKey = UserSession(
      id: '10',
      username: 'op1',
      fullName: 'Operator One',
      firstName: 'Operator',
      initials: 'OO',
      role: 'operator',
      pageAccess: ['dashboard', 'inward', 'outward', 'item', 'customer', 'users'],
    );
    expect(operatorWithUsersKey.hasAccess(PageAccessKey.users), isFalse);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const WarehouseShellPage(session: operatorWithUsersKey),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('New'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Users & RBAC'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byType(Image).first);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Parties & Item Assignments'), findsOneWidget);
    expect(find.text('Users & Access Control'), findsNothing);
  });

  testWidgets(
      'WarehouseShellPage and LoginPage respect bottom SafeArea and floating bar clearance',
      (tester) async {
    const adminSession = UserSession(
      id: '3',
      username: 'KADMIN',
      fullName: 'KADMIN',
      firstName: 'KADMIN',
      initials: 'KA',
      role: 'admin',
      pageAccess: ['dashboard', 'inward', 'outward', 'item'],
    );

    const viewPadding = EdgeInsets.only(top: 28, bottom: 48);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          padding: viewPadding,
          viewPadding: viewPadding,
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const WarehouseShellPage(session: adminSession),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final listRect = tester.getRect(find.byType(ListView).first);
    final navRect = tester.getRect(find.byKey(const ValueKey('nav-home')));
    // Content viewport ends above the floating bar, and floating bar sits above the 48px system nav bar.
    expect(listRect.bottom, lessThanOrEqualTo(navRect.top));
    expect(navRect.bottom, lessThanOrEqualTo(844 - 48));

    final authBloc = MockAuthBloc();
    when(() => authBloc.state).thenReturn(
      const AuthState(status: AuthStatus.unauthenticated),
    );
    when(() => authBloc.stream).thenAnswer(
      (_) => const Stream<AuthState>.empty(),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          padding: viewPadding,
          viewPadding: viewPadding,
        ),
        child: MaterialApp(
          theme: AppTheme.light,
          home: BlocProvider<AuthBloc>.value(
            value: authBloc,
            child: const LoginPage(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final hintRect = tester.getRect(
      find.text('Need access? Contact your warehouse manager.'),
    );
    expect(hintRect.bottom, lessThanOrEqualTo(844 - 48));
  });

  testWidgets('WarehouseDateField opens date picker and formats YYYY-MM-DD',
      (tester) async {
    final controller = TextEditingController(text: '2026-12-22');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: WarehouseDateField(controller: controller),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(WarehouseDateField));
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(controller.text, '2026-12-15');
  });

  testWidgets(
      'Save Inward and Dispatch modal buttons submit events without ProviderNotFoundException',
      (tester) async {
    when(() => inwardRepo.getNextNumber())
        .thenAnswer((_) async => const Success('IN-2026-002'));
    when(
      () => inwardRepo.createReceipt(
        inwardNo: any(named: 'inwardNo'),
        entryDate: any(named: 'entryDate'),
        customerId: any(named: 'customerId'),
        note: any(named: 'note'),
        items: any(named: 'items'),
      ),
    ).thenAnswer(
      (_) async => const Success(
        InwardReceipt(
          id: 2,
          inwardNo: 'IN-2026-002',
          entryDate: '2026-12-22',
          customerId: 1,
          customerName: 'Apex Lighting',
          status: InwardStatus.pending,
          items: [
            InwardLineItem(
              id: 12,
              itemId: 1,
              itemName: 'LED Housing',
              mode: StockMode.pcs,
              qty: 10,
              remainingQty: 10,
              usedQty: 0,
            ),
          ],
        ),
      ),
    );

    when(() => outwardRepo.getNextNumber())
        .thenAnswer((_) async => const Success('OUT-2026-002'));
    when(
      () => outwardRepo.getAvailableStock(
        customerId: any(named: 'customerId'),
        excludeOutwardId: any(named: 'excludeOutwardId'),
      ),
    ).thenAnswer(
      (_) async => const Success([
        AvailableCustomerStock(itemId: 1, pcs: 50, kg: 12.35),
      ]),
    );
    when(
      () => outwardRepo.createOrder(
        outwardNo: any(named: 'outwardNo'),
        entryDate: any(named: 'entryDate'),
        customerId: any(named: 'customerId'),
        note: any(named: 'note'),
        items: any(named: 'items'),
      ),
    ).thenAnswer(
      (_) async => const Success(
        OutwardOrder(
          id: 2,
          outwardNo: 'OUT-2026-002',
          entryDate: '2026-12-22',
          customerId: 1,
          customerName: 'Apex Lighting',
          items: [
            OutwardLineItem(
              id: 22,
              itemId: 1,
              itemName: 'LED Housing',
              mode: StockMode.pcs,
              qty: 5,
            ),
          ],
        ),
      ),
    );

    const adminSession = UserSession(
      id: '3',
      username: 'KADMIN',
      fullName: 'KADMIN',
      firstName: 'KADMIN',
      initials: 'KA',
      role: 'admin',
      pageAccess: ['dashboard', 'inward', 'outward', 'item', 'customer'],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const WarehouseShellPage(session: adminSession),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Daily Activities'), findsOneWidget);
    expect(find.text('Purchase (PI) · 6 Months'), findsOneWidget);
    expect(find.text('Employees Today'), findsOneWidget);

    // 1. Open Inward tab -> tap Receive -> submit Save Inward
    await tester.tap(find.byKey(const ValueKey('nav-inward')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Receive'));
    await tester.pumpAndSettle();

    expect(find.text('Create Inward Entry'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Inward No *'),
      'IN-2026-002',
    );
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apex Lighting (1 items)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('LED Housing (0.231 gm/pc)').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'PCS qty'), '10');
    await tester.ensureVisible(find.text('Save Inward'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Inward'));
    await tester.pumpAndSettle();

    expect(find.text('IN-2026-002 created'), findsOneWidget);

    // 2. Open Outward tab -> tap Dispatch -> submit Dispatch
    await tester.tap(find.byKey(const ValueKey('nav-outward')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Dispatch'));
    await tester.pumpAndSettle();

    expect(find.text('New Outward Dispatch'), findsOneWidget);
    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apex Lighting · Open Stock').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>).last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('LED Housing · 0.231 gm/pc (50p · 12.350kg)').last,
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'PCS qty'), '5');
    final dispatchBtn = find.widgetWithText(PrimaryActionButton, 'Dispatch');
    await tester.ensureVisible(dispatchBtn);
    await tester.pumpAndSettle();
    await tester.tap(dispatchBtn);
    await tester.pumpAndSettle();

    expect(find.text('OUT-2026-002 dispatched'), findsOneWidget);
  });

  testWidgets(
      'Bottom sheets show >=48x48 X button and confirm before discarding unsaved form input',
      (tester) async {
    final nameCtrl = TextEditingController();
    addTearDown(nameCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  showWarehouseBottomSheet<void>(
                    context: context,
                    hasUnsavedChanges: () => nameCtrl.text.isNotEmpty,
                    builder: (sheetCtx) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WarehouseSheetHeader(
                          title: 'Sample Form',
                          onClose: () => Navigator.of(sheetCtx).maybePop(),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: nameCtrl,
                          decoration: const InputDecoration(hintText: 'Name'),
                        ),
                      ],
                    ),
                  );
                },
                child: const Text('Open Form'),
              ),
            ),
          ),
        ),
      ),
    );

    // 1. Clean open & close via top-right X button (no discard prompt).
    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();

    final closeBtn = find.byKey(const ValueKey('sheet-close-btn'));
    expect(closeBtn, findsOneWidget);
    final closeSize = tester.getSize(closeBtn);
    expect(closeSize.width, greaterThanOrEqualTo(48));
    expect(closeSize.height, greaterThanOrEqualTo(48));

    await tester.tap(closeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Sample Form'), findsNothing);

    // 2. Enter unsaved text -> verify X button, outside tap, swipe down, and back all prompt.
    await tester.tap(find.text('Open Form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Unsaved Value');
    await tester.pumpAndSettle();

    // Tap X -> Discard dialog appears -> Keep editing keeps sheet open.
    await tester.tap(closeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Form'), findsOneWidget);

    // Outside tap -> Discard dialog appears -> Keep editing.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Form'), findsOneWidget);

    // Swipe down -> Discard dialog appears -> Keep editing.
    await tester.drag(find.text('Sample Form'), const Offset(0, 180));
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Form'), findsOneWidget);

    // Back / maybePop -> Discard -> closes cleanly.
    final ctx = tester.element(find.text('Sample Form'));
    Navigator.of(ctx).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Sample Form'), findsNothing);
  });

  testWidgets(
      'HomePage fixes header on pull-to-refresh, adapts chart arrows, and sizes Recent inwards full-width cleanly on small and large screens',
      (tester) async {
    const adminSession = UserSession(
      id: '3',
      username: 'KADMIN',
      fullName: 'KADMIN',
      firstName: 'KADMIN',
      initials: 'KA',
      role: 'admin',
      pageAccess: ['dashboard', 'inward', 'outward', 'pi', 'employees'],
    );

    final manyDays = List.generate(
      14,
      (i) => DailyActivityPoint(
        date: '2026-12-${(i + 1).toString().padLeft(2, '0')}',
        label: 'D${i + 1}',
        inwardCount: i + 2,
        outwardCount: i + 1,
      ),
    );
    when(() => dashboardRepo.getDashboard()).thenAnswer(
      (_) async => Success(
        DashboardSummary(
          kpis: const DashboardKpis(
            totalItems: 12,
            totalCustomers: 5,
            totalSuppliers: 2,
            totalInwards: 24,
            pendingInwards: 2,
            partialInwards: 1,
            completedInwards: 10,
            totalOutwards: 18,
          ),
          dailyActivity: manyDays,
          stockBalance: const [
            StockBalanceItem(
              itemId: 1,
              itemName: 'LED Housing',
              remainingPcs: 50,
              remainingKg: 12.35,
            ),
          ],
          recentInwards: const [
            RecentInwardItem(
              id: 1,
              inwardNo: 'IN-2026-099',
              entryDate: '2026-12-27',
              customerName:
                  'Sri Laxmi Narayan Precision Electroplating Industries Pvt Ltd',
              status: 'partial',
            ),
          ],
        ),
      ),
    );

    // Small screen (320x568): 14-day chart overflows -> left/right arrows shown.
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider(
          create: (_) => sl<DashboardBloc>()..add(const DashboardLoaded()),
          child: Scaffold(
            body: HomePage(
              session: adminSession,
              soundService: sl<SoundEffectService>(),
              onNavigatePageKey: (_) {},
              onOpenCustomers: () {},
              onOpenUsers: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byKey(const ValueKey('daily-chart-left-arrow')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('daily-chart-right-arrow')),
      findsOneWidget,
    );

    // Verify fixed header sits above RefreshIndicator cleanly and Recent inwards spans full width.
    final listRect = tester.getRect(find.byType(ListView).first);
    expect(listRect.top, greaterThan(60));
    final dailyRect = tester.getRect(
      find.ancestor(
        of: find.text('Daily Activities'),
        matching: find.byType(WarehouseCard),
      ).first,
    );
    final recentRect = tester.getRect(
      find.ancestor(
        of: find.text('Recent inwards'),
        matching: find.byType(WarehouseCard),
      ).first,
    );
    expect(recentRect.width, closeTo(dailyRect.width, 1.0));

    // Large screen (900x1200) with 2 days -> fits on screen -> arrows hidden cleanly.
    when(() => dashboardRepo.getDashboard()).thenAnswer(
      (_) async => const Success(
        DashboardSummary(
          kpis: DashboardKpis(
            totalItems: 12,
            totalCustomers: 5,
            totalSuppliers: 2,
            totalInwards: 24,
            pendingInwards: 2,
            partialInwards: 1,
            completedInwards: 10,
            totalOutwards: 18,
          ),
          dailyActivity: [
            DailyActivityPoint(
              date: '2026-12-26',
              label: '26 Dec',
              inwardCount: 5,
              outwardCount: 3,
            ),
            DailyActivityPoint(
              date: '2026-12-27',
              label: '27 Dec',
              inwardCount: 7,
              outwardCount: 4,
            ),
          ],
          stockBalance: [],
          recentInwards: [],
        ),
      ),
    );

    await tester.binding.setSurfaceSize(const Size(900, 1200));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider(
          create: (_) => sl<DashboardBloc>()..add(const DashboardLoaded()),
          child: Scaffold(
            body: HomePage(
              session: adminSession,
              soundService: sl<SoundEffectService>(),
              onNavigatePageKey: (_) {},
              onOpenCustomers: () {},
              onOpenUsers: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.byKey(const ValueKey('daily-chart-left-arrow')), findsNothing);
    expect(find.byKey(const ValueKey('daily-chart-right-arrow')), findsNothing);
  });
}
