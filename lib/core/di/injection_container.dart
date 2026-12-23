import 'package:get_it/get_it.dart';
import 'package:flutter_application_1/core/network/api_client.dart';
import 'package:flutter_application_1/core/network/token_storage.dart';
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

  // UseCases
  sl.registerLazySingleton(() => CheckSession(sl()));
  sl.registerLazySingleton(() => LoginUser(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));

  sl.registerLazySingleton(() => GetDashboardSummary(sl()));

  sl.registerLazySingleton(() => GetCatalogItems(sl()));
  sl.registerLazySingleton(() => CreateCatalogItem(sl()));
  sl.registerLazySingleton(() => UpdateCatalogItem(sl()));
  sl.registerLazySingleton(() => DeleteCatalogItem(sl()));

  sl.registerLazySingleton(() => GetCustomers(sl()));
  sl.registerLazySingleton(() => CreateCustomer(sl()));
  sl.registerLazySingleton(() => UpdateCustomer(sl()));
  sl.registerLazySingleton(() => DeleteCustomer(sl()));

  sl.registerLazySingleton(() => GetInwardReceipts(sl()));
  sl.registerLazySingleton(() => GetNextInwardNumber(sl()));
  sl.registerLazySingleton(() => CreateInwardReceipt(sl()));
  sl.registerLazySingleton(() => UpdateInwardReceipt(sl()));
  sl.registerLazySingleton(() => DeleteInwardReceipt(sl()));

  sl.registerLazySingleton(() => GetOutwardOrders(sl()));
  sl.registerLazySingleton(() => GetNextOutwardNumber(sl()));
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
}
