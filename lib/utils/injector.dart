import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import '../features/printer/domain/printer_repository.dart';
import '../features/printer/data/bluetooth_printer_repository.dart';
import '../features/printer/presentation/printer_bloc.dart';
import '../features/setup_guide/domain/setup_guide.dart';
import '../features/setup_guide/data/setup_guide_repository_impl.dart';
import '../features/setup_guide/presentation/setup_guide_bloc.dart';
import '../features/subscriptions/data/subscription_feature_access.dart';
import '../features/reports/data/services/subscription_report_files.dart';
import '../features/penitipan/data/services/subscription_receipt_files.dart';
import '../features/inspections/domain/inspection.dart';
import '../features/inspections/domain/repositories/inspection_receipt_files.dart';
import '../features/inspections/data/inspections_repository_impl.dart';
import '../features/inspections/data/services/pdf_inspection_receipt_files.dart';
import '../features/inspections/data/services/subscription_inspection_receipt_files.dart';
import '../features/inspections/presentation/inspections_bloc.dart';
import '../features/inspections/presentation/inspection_form_bloc.dart';
import '../features/notifications/data/push_service.dart';
import '../features/reports/data/datasources/reports_remote_source.dart';
import '../features/account_deletion/domain/account_deletion_repository.dart';
import '../features/account_deletion/data/account_deletion_repository_impl.dart';
import '../features/account_deletion/presentation/account_deletion_bloc.dart';
import '../features/stores/domain/store.dart';
import '../features/stores/data/stores_repository_impl.dart';
import '../features/stores/presentation/stores_bloc.dart';
import '../features/business/domain/business_profile.dart';
import '../features/business/data/business_repository_impl.dart';
import '../features/business/presentation/business_bloc.dart';
import '../features/change_password/domain/change_password_repository.dart';
import '../features/change_password/data/change_password_repository_impl.dart';
import '../features/change_password/presentation/change_password_bloc.dart';
import '../features/reminders/domain/reminder.dart';
import '../features/reminders/data/reminders_repository_impl.dart';
import '../features/reminders/presentation/reminders_bloc.dart';
import '../features/subscriptions/domain/subscription_snapshot.dart';
import '../features/subscriptions/data/subscriptions_repository_impl.dart';
import '../features/subscriptions/presentation/subscriptions_bloc.dart';
import '../features/reports/data/repositories/reports_repository_impl.dart';
import '../features/reports/data/services/local_report_files.dart';
import '../features/reports/domain/repositories/reports_repository.dart';
import '../features/reports/domain/repositories/report_files.dart';
import '../features/reports/domain/usecases/load_report.dart';
import '../features/reports/presentation/bloc/reports_bloc.dart';
import '../features/forgot_password/domain/forgot_repository.dart';
import '../features/forgot_password/data/forgot_repository_impl.dart';
import '../features/forgot_password/presentation/forgot_bloc.dart';
import '../features/register/data/datasources/register_remote_source.dart';
import '../features/register/data/repositories/register_repository_impl.dart';
import '../features/register/domain/repositories/register_repository.dart';
import '../features/register/domain/usecases/submit_registration.dart';
import '../features/register/presentation/bloc/register_bloc.dart';
import '../features/legal/domain/legal_document.dart';
import '../features/legal/data/legal_repository_impl.dart';
import '../features/legal/presentation/legal_bloc.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import '../shared/network/api_client.dart';
import '../shared/network/api_config.dart';
import '../shared/network/token_store.dart';
import '../shared/network/debug_network_logging.dart';
import '../features/system_health/data/datasources/system_health_remote_source.dart';
import '../features/system_health/data/repositories/system_health_repository_impl.dart';
import '../features/system_health/domain/repositories/system_health_repository.dart';
import '../features/system_health/domain/usecases/check_system_health.dart';
import '../features/system_health/presentation/bloc/system_health_bloc.dart';
import '../features/splashscreen/data/datasources/splashscreen_local_source.dart';
import '../features/splashscreen/data/datasources/splashscreen_progress_local_source.dart';
import '../features/splashscreen/data/repositories/splashscreen_repository_impl.dart';
import '../features/splashscreen/domain/repositories/splashscreen_repository.dart';
import '../features/splashscreen/domain/entities/splashscreen_content.dart';
import '../features/splashscreen/presentation/bloc/splashscreen_bloc.dart';
import 'constants.dart';
import '../features/login/data/datasources/installation_id_source.dart';
import '../features/login/data/datasources/login_local_source.dart';
import '../features/login/data/datasources/login_remote_source.dart';
import '../features/login/data/repositories/login_repository_impl.dart';
import '../features/login/domain/repositories/login_repository.dart';
import '../features/login/domain/usecases/submit_login.dart';
import '../features/login/presentation/bloc/login_bloc.dart';
import '../features/home/data/datasources/dashboard_remote_source.dart';
import '../features/home/data/repositories/dashboard_repository_impl.dart';
import '../features/home/domain/repositories/dashboard_repository.dart';
import '../features/home/domain/usecases/load_dashboard.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/products/data/datasources/products_remote_source.dart';
import '../features/products/data/repositories/products_repository_impl.dart';
import '../features/products/domain/repositories/products_repository.dart';
import '../features/products/presentation/bloc/products_bloc.dart';
import '../features/penitipan/data/datasources/consignments_remote_source.dart';
import '../features/penitipan/data/repositories/consignments_repository_impl.dart';
import '../features/penitipan/domain/repositories/consignments_repository.dart';
import '../features/penitipan/domain/repositories/consignment_receipt_files.dart';
import '../features/penitipan/data/services/pdf_consignment_receipt_files.dart';
import '../features/penitipan/presentation/bloc/consignments_bloc.dart';

final getIt = GetIt.instance;
void configureDependencies() {
  getIt.registerLazySingleton<SetupGuideRepository>(
    () => SetupGuideRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(() => SetupGuideBloc(getIt<SetupGuideRepository>()));
  getIt.registerLazySingleton<InspectionsRepository>(
    () => InspectionsRepositoryImpl(
      getIt<ApiClient>(),
      access: getIt<SubscriptionFeatureAccess>(),
    ),
  );
  getIt.registerFactory(() => InspectionsBloc(getIt<InspectionsRepository>()));
  getIt.registerFactory(
    () => InspectionFormBloc(getIt<InspectionsRepository>()),
  );
  getIt.registerLazySingleton(
    () => PushService(getIt<ApiClient>(), const FlutterSecureStorage()),
  );
  getIt.registerLazySingleton<ChangePasswordRepository>(
    () => ChangePasswordRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(
    () => ChangePasswordBloc(getIt<ChangePasswordRepository>()),
  );
  getIt.registerLazySingleton<BusinessRepository>(
    () => BusinessRepositoryImpl(
      getIt<ApiClient>(),
      access: getIt<SubscriptionFeatureAccess>(),
    ),
  );
  getIt.registerFactory(() => BusinessBloc(getIt<BusinessRepository>()));
  getIt.registerLazySingleton<StoresRepository>(
    () => StoresRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(() => StoresBloc(getIt<StoresRepository>()));
  getIt.registerLazySingleton<RemindersRepository>(
    () => RemindersRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(() => RemindersBloc(getIt<RemindersRepository>()));
  getIt.registerLazySingleton<SubscriptionsRepository>(
    () => SubscriptionsRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(
    () => SubscriptionsBloc(getIt<SubscriptionsRepository>()),
  );
  getIt.registerLazySingleton<AccountDeletionRepository>(
    () => AccountDeletionRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(
    () => AccountDeletionBloc(getIt<AccountDeletionRepository>()),
  );
  getIt.registerLazySingleton(() => ReportsRemoteSource(getIt<ApiClient>()));
  getIt.registerLazySingleton<ReportsRepository>(
    () => ReportsRepositoryImpl(getIt<ReportsRemoteSource>()),
  );
  getIt.registerLazySingleton(
    () => SubscriptionFeatureAccess(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ReportFiles>(
    () => SubscriptionReportFiles(
      getIt<SubscriptionFeatureAccess>(),
      LocalReportFiles(logoLoader: () => getIt<BusinessRepository>().logo()),
    ),
  );
  getIt.registerLazySingleton(() => LoadReport(getIt<ReportsRepository>()));
  getIt.registerFactory(
    () => ReportsBloc(
      getIt<LoadReport>(),
      getIt<ReportsRepository>(),
      getIt<ReportFiles>(),
    ),
  );
  getIt.registerLazySingleton<PrinterRepository>(
    () => BluetoothPrinterRepository(
      FlutterReactiveBle(),
      const FlutterSecureStorage(),
    ),
  );
  getIt.registerFactory(() => PrinterBloc(getIt<PrinterRepository>()));
  getIt.registerLazySingleton<ConsignmentReceiptFiles>(
    () => SubscriptionReceiptFiles(
      getIt<SubscriptionFeatureAccess>(),
      PdfConsignmentReceiptFiles(getIt<PrinterRepository>()),
    ),
  );
  getIt.registerLazySingleton<InspectionReceiptFiles>(
    () => SubscriptionInspectionReceiptFiles(
      getIt<SubscriptionFeatureAccess>(),
      PdfInspectionReceiptFiles(getIt<PrinterRepository>()),
    ),
  );
  getIt.registerLazySingleton(() => ProductsRemoteSource(getIt<ApiClient>()));
  getIt.registerLazySingleton<ProductsRepository>(
    () => ProductsRepositoryImpl(getIt<ProductsRemoteSource>()),
  );
  getIt.registerFactory(() => ProductsBloc(getIt<ProductsRepository>()));
  getIt.registerLazySingleton(() => DashboardRemoteSource(getIt<ApiClient>()));
  getIt.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(getIt<DashboardRemoteSource>()),
  );
  getIt.registerLazySingleton(
    () => LoadDashboard(getIt<DashboardRepository>()),
  );
  getIt.registerFactory(() => HomeBloc(getIt<LoadDashboard>()));
  getIt.registerLazySingleton<ForgotRepository>(
    () => ForgotRepositoryImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory(() => ForgotBloc(getIt<ForgotRepository>()));
  getIt.registerLazySingleton(() => RegisterRemoteSource(getIt<ApiClient>()));
  getIt.registerLazySingleton<RegisterRepository>(
    () => RegisterRepositoryImpl(getIt<RegisterRemoteSource>()),
  );
  getIt.registerLazySingleton(
    () => SubmitRegistration(getIt<RegisterRepository>()),
  );
  getIt.registerFactory(() => RegisterBloc(getIt<SubmitRegistration>()));
  getIt.registerLazySingleton<LegalRepository>(
    () => const LegalRepositoryImpl(),
  );
  getIt.registerFactory(() => LegalBloc(getIt<LegalRepository>()));
  getIt.registerLazySingleton(() => const SplashscreenLocalSource());
  getIt.registerLazySingleton(() => const SplashscreenProgressLocalSource());
  getIt.registerLazySingleton<SplashscreenRepository>(
    () => SplashscreenRepositoryImpl(
      getIt<SplashscreenLocalSource>(),
      getIt<SplashscreenProgressLocalSource>(),
    ),
  );
  getIt.registerFactoryParam<SplashscreenBloc, SplashscreenStep, void>(
    (step, _) => SplashscreenBloc(getIt<SplashscreenRepository>(), step: step),
  );
  getIt.registerLazySingleton(
    () => const ApiConfig(
      rawBaseUrl: ApiConstants.configuredBaseUrl,
      releaseMode: kReleaseMode,
    ),
  );
  getIt.registerLazySingleton(() {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
    attachDebugNetworkLogging(dio);
    return dio;
  }, dispose: (dio) => dio.close(force: true));
  getIt.registerLazySingleton<TokenStore>(
    () => SecureTokenStore(const FlutterSecureStorage()),
  );
  getIt.registerLazySingleton(
    () => ApiClient(getIt<Dio>(), getIt<ApiConfig>(), getIt<TokenStore>()),
  );
  getIt.registerLazySingleton(
    () => SystemHealthRemoteSource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<SystemHealthRepository>(
    () => SystemHealthRepositoryImpl(getIt<SystemHealthRemoteSource>()),
  );
  getIt.registerLazySingleton(
    () => CheckSystemHealth(getIt<SystemHealthRepository>()),
  );
  getIt.registerFactory(() => SystemHealthBloc(getIt<CheckSystemHealth>()));
  getIt.registerLazySingleton(
    () => LoginLocalSource(const FlutterSecureStorage()),
  );
  getIt.registerLazySingleton(
    () => InstallationIdSource(const FlutterSecureStorage()),
  );
  getIt.registerLazySingleton(() => LoginRemoteSource(getIt<ApiClient>()));
  getIt.registerLazySingleton<LoginRepository>(
    () => LoginRepositoryImpl(
      getIt<LoginRemoteSource>(),
      getIt<LoginLocalSource>(),
      getIt<TokenStore>(),
      getIt<InstallationIdSource>(),
    ),
  );
  getIt.registerLazySingleton(() => SubmitLogin(getIt<LoginRepository>()));
  getIt.registerLazySingleton(
    () => LoginBloc(getIt<LoginRepository>(), getIt<SubmitLogin>()),
  );
  getIt.registerLazySingleton(
    () => ConsignmentsRemoteSource(getIt<ApiClient>()),
  );
  getIt.registerLazySingleton<ConsignmentsRepository>(
    () => ConsignmentsRepositoryImpl(
      getIt<ConsignmentsRemoteSource>(),
      access: getIt<SubscriptionFeatureAccess>(),
    ),
  );
  getIt.registerFactory(
    () => ConsignmentsBloc(getIt<ConsignmentsRepository>()),
  );
}
