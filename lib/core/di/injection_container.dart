import 'package:get_it/get_it.dart';
import 'package:flutter_application_1/core/sound/sound_effect_service.dart';
import 'package:flutter_application_1/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:flutter_application_1/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_application_1/features/auth/domain/repositories/auth_repository.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/check_session.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/login_user.dart';
import 'package:flutter_application_1/features/auth/domain/usecases/logout_user.dart';
import 'package:flutter_application_1/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_application_1/features/catalog/data/datasources/catalog_local_data_source.dart';
import 'package:flutter_application_1/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:flutter_application_1/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:flutter_application_1/features/catalog/domain/usecases/manage_catalog_items.dart';
import 'package:flutter_application_1/features/catalog/presentation/bloc/catalog_bloc.dart';
import 'package:flutter_application_1/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:flutter_application_1/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:flutter_application_1/features/inward/data/datasources/inward_local_data_source.dart';
import 'package:flutter_application_1/features/inward/data/repositories/inward_repository_impl.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/get_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/domain/usecases/manage_inward_receipts.dart';
import 'package:flutter_application_1/features/inward/presentation/bloc/inward_bloc.dart';
import 'package:flutter_application_1/features/outward/data/datasources/outward_local_data_source.dart';
import 'package:flutter_application_1/features/outward/data/repositories/outward_repository_impl.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';
import 'package:flutter_application_1/features/outward/domain/usecases/manage_outward_orders.dart';
import 'package:flutter_application_1/features/outward/presentation/bloc/outward_bloc.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // Core services
  sl.registerLazySingleton<SoundEffectService>(
    () => AudioplayersSoundEffectService(),
  );

  // DataSources
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<InwardLocalDataSource>(
    () => InwardLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<OutwardLocalDataSource>(
    () => OutwardLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<CatalogLocalDataSource>(
    () => CatalogLocalDataSourceImpl(),
  );

  // Repositories
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
  sl.registerLazySingleton<InwardRepository>(() => InwardRepositoryImpl(sl()));
  sl.registerLazySingleton<OutwardRepository>(() => OutwardRepositoryImpl(sl()));
  sl.registerLazySingleton<CatalogRepository>(() => CatalogRepositoryImpl(sl()));

  // UseCases
  sl.registerLazySingleton(() => CheckSession(sl()));
  sl.registerLazySingleton(() => LoginUser(sl()));
  sl.registerLazySingleton(() => LogoutUser(sl()));

  sl.registerLazySingleton(() => GetInwardReceipts(sl()));
  sl.registerLazySingleton(() => VerifyInwardQc(sl()));
  sl.registerLazySingleton(() => CreateInwardReceipt(sl()));

  sl.registerLazySingleton(() => GetOutwardOrders(sl()));
  sl.registerLazySingleton(() => UpdateOutwardOrderStatus(sl()));
  sl.registerLazySingleton(() => CreateOutwardOrder(sl()));

  sl.registerLazySingleton(() => GetCatalogItems(sl()));
  sl.registerLazySingleton(() => RestockCatalogItem(sl()));
  sl.registerLazySingleton(() => AddCatalogItem(sl()));

  sl.registerLazySingleton(
    () => GetDashboardSummary(
      inwardRepository: sl(),
      outwardRepository: sl(),
      catalogRepository: sl(),
    ),
  );

  // BLoCs: app-wide AuthBloc as singleton, screen-scoped BLoCs as factories.
  sl.registerLazySingleton(
    () => AuthBloc(
      checkSession: sl(),
      loginUser: sl(),
      logoutUser: sl(),
      soundService: sl(),
    ),
  );

  sl.registerFactory(() => DashboardBloc(getDashboardSummary: sl()));
  sl.registerFactory(
    () => InwardBloc(
      getReceipts: sl(),
      verifyQc: sl(),
      createReceipt: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => OutwardBloc(
      getOrders: sl(),
      updateStatus: sl(),
      createOrder: sl(),
      soundService: sl(),
    ),
  );
  sl.registerFactory(
    () => CatalogBloc(
      getItems: sl(),
      restockItem: sl(),
      addItem: sl(),
      soundService: sl(),
    ),
  );
}
