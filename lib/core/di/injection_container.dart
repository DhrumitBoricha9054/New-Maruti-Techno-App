import 'package:get_it/get_it.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/pdf_download_service.dart';
import 'package:flutter_application_1/core/network/sync_version_service.dart';
import 'package:flutter_application_1/core/network/token_storage.dart';
import 'package:flutter_application_1/core/security/pin_lock_service.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:flutter_application_1/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/check_session.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/login_user.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/logout_user.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_event.dart';
import 'package:flutter_application_1/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:flutter_application_1/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/customers/data/datasources/customer_remote_data_source.dart';
import 'package:flutter_application_1/features/customers/data/repositories/customer_repository_impl.dart';
import 'package:flutter_application_1/features/customers/domain/repositories/customer_repository.dart';
import 'package:flutter_application_1/features/customers/domain/usecases/manage_customers.dart';
import 'package:flutter_application_1/features/customers/presentation/bloc/customer_bloc.dart';
import 'package:flutter_application_1/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:flutter_application_1/features/dashboard/data/repositories/dashboard_repository_impl.dart';
import 'package:flutter_application_1/features/dashboard/domain/repositories/dashboard_repository.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/employees/data/datasources/employees_remote_data_source.dart';
import 'package:flutter_application_1/features/employees/data/repositories/employees_repository_impl.dart';
import 'package:flutter_application_1/features/employees/domain/repositories/employees_repository.dart';
import 'package:flutter_application_1/features/employees/presentation/bloc/employees_bloc.dart';
import 'package:flutter_application_1/features/history/data/history_repository.dart';
import 'package:flutter_application_1/features/history/presentation/bloc/history_bloc.dart';
import 'package:flutter_application_1/features/inventory/data/datasources/inventory_remote_data_source.dart';
import 'package:flutter_application_1/features/inventory/data/repositories/inventory_repository_impl.dart';
import 'package:flutter_application_1/features/inventory/domain/repositories/inventory_repository.dart';
import 'package:flutter_application_1/features/inventory/domain/usecases/manage_inventory.dart';
import 'package:flutter_application_1/features/inventory/presentation/bloc/inventory_bloc.dart';
import 'package:flutter_application_1/features/inward/data/datasources/inward_remote_data_source.dart';
import 'package:flutter_application_1/features/inward/data/repositories/inward_repository_impl.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_remote_data_source.dart';
import 'package:flutter_application_1/features/outward/data/repositories/outward_repository_impl.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';
import 'package:flutter_application_1/features/pi/data/datasources/pi_remote_data_source.dart';
import 'package:flutter_application_1/features/pi/data/repositories/pi_repository_impl.dart';
import 'package:flutter_application_1/features/pi/domain/repositories/pi_repository.dart';
import 'package:flutter_application_1/features/pi/domain/usecases/manage_purchase_orders.dart';
import 'package:flutter_application_1/features/pi/presentation/bloc/pi_bloc.dart';
import 'package:flutter_application_1/features/reports/data/reports_repository.dart';
import 'package:flutter_application_1/features/reports/presentation/bloc/reports_bloc.dart';
import 'package:flutter_application_1/features/users/data/datasources/user_remote_data_source.dart';
import 'package:flutter_application_1/features/users/data/repositories/user_repository_impl.dart';
import 'package:flutter_application_1/features/users/domain/repositories/user_repository.dart';
import 'package:flutter_application_1/features/users/domain/usecases/manage_users.dart';
import 'package:flutter_application_1/features/users/presentation/bloc/users_bloc.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // Core services & network
  sl.registerLazySingleton<TokenStorage>(() => SecureTokenStorage());
  sl.registerLazySingleton<ApiClient>(() => ApiClient(tokenStorage: sl()));
  sl.registerLazySingleton<PinLockService>(
    () => RemotePinLockService(apiClient: sl()),
  );
  sl.registerLazySingleton<PdfDownloadService>(() => PdfDownloadService(sl()));
  sl.registerLazySingleton<SyncVersionService>(() => SyncVersionService(sl()));
  sl.registerLazySingleton<SoundEffectService>(
    () => AudioplayersSoundEffectService(),
  );

  // Remote DataSources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(apiClient: sl(), tokenStorage: sl()),
  );
  sl.registerLazySingleton<DashboardRemoteDataSource>(
    () => DashboardRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<CatalogRemoteDataSource>(
    () => CatalogRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<CustomerRemoteDataSource>(
    () => CustomerRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<InwardRemoteDataSource>(
    () => InwardRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<OutwardRemoteDataSource>(
    () => OutwardRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<UserRemoteDataSource>(
    () => UserRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<InventoryRemoteDataSource>(
    () => InventoryRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<PiRemoteDataSource>(
    () => PiRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<EmployeesRemoteDataSource>(
    () => EmployeesRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ReportsRemoteDataSource>(
    () => ReportsRemoteDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<HistoryRemoteDataSource>(
    () => HistoryRemoteDataSourceImpl(sl()),
  );

  // Repositories
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CatalogRepository>(
    () => CatalogRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<CustomerRepository>(
    () => CustomerRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<InwardRepository>(() => InwardRepositoryImpl(sl()));
  sl.registerLazySingleton<OutwardRepository>(
    () => OutwardRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<UserRepository>(() => UserRepositoryImpl(sl()));
  sl.registerLazySingleton<InventoryRepository>(
    () => InventoryRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<PiRepository>(() => PiRepositoryImpl(sl()));
  sl.registerLazySingleton<EmployeesRepository>(
    () => EmployeesRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ReportsRepository>(
    () => ReportsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<HistoryRepository>(
    () => HistoryRepositoryImpl(sl()),
  );

  // UseCases
  sl.registerLazySingleton(() => CheckSession(sl()));
  sl.registerLazySingleton(() => LoginUser(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));

  sl.registerLazySingleton(() => GetDashboardSummary(sl()));
  sl.registerLazySingleton(() => GetDashboardItemDrilldown(sl()));
  sl.registerLazySingleton(() => GetDashboardCustomerOpenDetails(sl()));

  sl.registerLazySingleton(() => GetCatalogItems(sl()));
  sl.registerLazySingleton(() => GetPlatingProcesses(sl()));
  sl.registerLazySingleton(() => CreateCatalogItem(sl()));
  sl.registerLazySingleton(() => UpdateCatalogItem(sl()));
  sl.registerLazySingleton(() => DeleteCatalogItem(sl()));

  sl.registerLazySingleton(() => GetCustomers(sl()));
  sl.registerLazySingleton(() => CreateCustomer(sl()));
  sl.registerLazySingleton(() => UpdateCustomer(sl()));
  sl.registerLazySingleton(() => DeleteCustomer(sl()));

  sl.registerLazySingleton(() => GetInwardReceipts(sl()));
  sl.registerLazySingleton(() => CreateInwardReceipt(sl()));
  sl.registerLazySingleton(() => UpdateInwardReceipt(sl()));
  sl.registerLazySingleton(() => DeleteInwardReceipt(sl()));

  sl.registerLazySingleton(() => GetOutwardOrders(sl()));
  sl.registerLazySingleton(() => GetNextOutwardNumber(sl()));
  sl.registerLazySingleton(() => GetOpenOutwardCustomerIds(sl()));
  sl.registerLazySingleton(() => GetAvailableOutwardStock(sl()));
  sl.registerLazySingleton(() => CreateOutwardOrder(sl()));
  sl.registerLazySingleton(() => UpdateOutwardOrder(sl()));
  sl.registerLazySingleton(() => DeleteOutwardOrder(sl()));

  sl.registerLazySingleton(() => GetUsers(sl()));
  sl.registerLazySingleton(() => CreateUser(sl()));
  sl.registerLazySingleton(() => UpdateUser(sl()));
  sl.registerLazySingleton(() => ToggleUserStatus(sl()));
  sl.registerLazySingleton(() => ResetUserPassword(sl()));
  sl.registerLazySingleton(() => DeleteUser(sl()));

  sl.registerLazySingleton(() => GetInventoryStock(sl()));
  sl.registerLazySingleton(() => AdjustInventoryStock(sl()));
  sl.registerLazySingleton(() => GetInventoryHistoryDetail(sl()));

  sl.registerLazySingleton(() => GetPurchaseOrders(sl()));
  sl.registerLazySingleton(() => GetPurchaseOrderDetail(sl()));
  sl.registerLazySingleton(() => CreatePurchaseOrder(sl()));
  sl.registerLazySingleton(() => UpdatePurchaseOrder(sl()));
  sl.registerLazySingleton(() => DeletePurchaseOrder(sl()));

  // BLoCs
  sl.registerLazySingleton(
    () => AuthBloc(
      checkSession: sl(),
      loginUser: sl(),
      logoutUser: sl(),
      soundService: sl(),
    ),
  );

  // Wire 401 session expiration handler to AuthBloc
  sl<ApiClient>().onUnauthorized = () {
    sl<AuthBloc>().add(const AuthSessionExpired());
  };

  sl.registerFactory(() => DashboardBloc(getDashboardSummary: sl()));
  sl.registerFactory(
    () => CatalogBloc(
      getItems: sl(),
      createItem: sl(),
      updateItem: sl(),
      deleteItem: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => CustomerBloc(
      getCustomers: sl(),
      createCustomer: sl(),
      updateCustomer: sl(),
      deleteCustomer: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => InwardBloc(
      getReceipts: sl(),
      createReceipt: sl(),
      updateReceipt: sl(),
      deleteReceipt: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => OutwardBloc(
      getOrders: sl(),
      createOrder: sl(),
      updateOrder: sl(),
      deleteOrder: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => UsersBloc(
      getUsers: sl(),
      createUser: sl(),
      updateUser: sl(),
      toggleStatus: sl(),
      resetPassword: sl(),
      deleteUser: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => InventoryBloc(
      getStock: sl(),
      adjustStock: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => PiBloc(
      getPurchases: sl(),
      createPurchase: sl(),
      updatePurchase: sl(),
      deletePurchase: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => EmployeesBloc(
      repo: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(() => ReportsBloc(sl()));
  sl.registerFactory(() => HistoryBloc(sl()));
}
