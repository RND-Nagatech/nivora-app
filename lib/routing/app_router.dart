import '../features/printer/presentation/printer_bloc.dart';
import '../features/setup_guide/presentation/setup_guide_bloc.dart';
import '../features/setup_guide/presentation/setup_guide_host.dart';
import '../features/setup_guide/presentation/setup_guide_page.dart';
import '../features/inspections/domain/inspection.dart';
import '../features/inspections/domain/repositories/inspection_receipt_files.dart';
import '../features/inspections/presentation/inspections_page.dart';
import '../features/inspections/presentation/inspections_bloc.dart';
import '../features/inspections/presentation/inspection_form_page.dart';
import '../features/inspections/presentation/inspection_form_bloc.dart';
import '../features/inspections/presentation/inspection_form_event.dart';
import '../features/notifications/presentation/notification_permission_prompt.dart';
import '../features/notifications/data/push_service.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/reports/domain/entities/report.dart';
import '../features/reports/presentation/bloc/reports_bloc.dart';
import '../features/reports/presentation/bloc/reports_event.dart';
import '../features/reports/presentation/pages/reports_page.dart';
import '../features/forgot_password/presentation/forgot_bloc.dart';
import '../features/forgot_password/presentation/forgot_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../features/system_health/presentation/bloc/system_health_bloc.dart';
import '../features/system_health/presentation/pages/foundation_page.dart';
import '../features/splashscreen/presentation/bloc/splashscreen_bloc.dart';
import '../features/splashscreen/presentation/pages/splashscreen_page.dart';
import '../features/splashscreen/presentation/pages/splashscreen_details_page.dart';
import '../features/splashscreen/domain/entities/splashscreen_content.dart';
import '../features/splashscreen/domain/repositories/splashscreen_repository.dart';
import '../features/login/presentation/pages/login_page.dart';
import '../features/login/domain/repositories/login_repository.dart';
import '../utils/injector.dart';
import 'app_routes.dart';
import 'package:flutter/material.dart';
import '../features/login/presentation/bloc/login_bloc.dart';
import '../features/login/presentation/bloc/login_event.dart';
import '../features/login/presentation/bloc/login_state.dart';
import '../features/home/presentation/pages/home_page.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/home/presentation/bloc/home_event.dart';
import '../features/products/domain/entities/product.dart';
import '../features/products/domain/repositories/products_repository.dart';
import '../features/products/presentation/bloc/products_bloc.dart';
import '../features/products/presentation/pages/product_form_page.dart';
import '../features/penitipan/presentation/bloc/consignments_bloc.dart';
import '../features/penitipan/domain/repositories/consignments_repository.dart';
import '../features/penitipan/domain/repositories/consignment_receipt_files.dart';
import '../features/penitipan/presentation/pages/consignment_form_page.dart';
import '../features/penitipan/presentation/pages/consignment_detail_page.dart';
import '../features/penitipan/presentation/bloc/consignment_detail_bloc.dart';
import '../features/penitipan/domain/entities/consignment.dart';
import '../features/register/presentation/pages/register_page.dart';
import '../features/register/presentation/bloc/register_bloc.dart';
import '../features/more/presentation/pages/more_page.dart';
import '../features/more/presentation/pages/printer_page.dart';
import '../features/more/presentation/pages/app_preferences_page.dart';
import '../features/business/domain/business_profile.dart';
import '../features/business/presentation/business_bloc.dart';
import '../features/business/presentation/business_page.dart';
import '../features/business/presentation/receipt_settings_page.dart';
import '../features/change_password/presentation/change_password_bloc.dart';
import '../features/change_password/presentation/change_password_page.dart';
import '../features/account_deletion/presentation/account_deletion_page.dart';
import '../features/account_deletion/presentation/account_deletion_bloc.dart';
import '../features/stores/domain/store.dart';
import '../features/stores/presentation/stores_page.dart';
import '../features/stores/presentation/stores_bloc.dart';
import '../features/subscriptions/data/subscription_feature_access.dart';
import '../features/reminders/presentation/reminders_bloc.dart';
import '../features/reminders/presentation/reminders_event.dart';
import '../features/reminders/presentation/reminders_page.dart';
import '../features/subscriptions/presentation/subscriptions_bloc.dart';
import '../features/subscriptions/presentation/subscriptions_event.dart';
import '../features/subscriptions/presentation/subscriptions_page.dart';
import '../features/legal/presentation/legal_page.dart';

/// Observer rute global agar halaman dapat memuat ulang data saat kembali
/// dari halaman lain (RouteAware.didPopNext).
final routeObserver = RouteObserver<ModalRoute<void>>();

GoRouter createAppRouter(
  LoginBloc auth,
  Listenable refresh, {
  required bool introCompleted,
  List<NavigatorObserver> observers = const [],
}) => GoRouter(
  observers: [...observers, routeObserver],
  initialLocation: introCompleted ? AppRoutes.login : AppRoutes.splashWelcome,
  refreshListenable: refresh,
  redirect: (context, state) {
    final path = state.uri.path;
    if ((path == AppRoutes.home ||
            path == '/inspections' ||
            path.startsWith('/inspections/') ||
            path == AppRoutes.productForm ||
            path == AppRoutes.consignmentForm ||
            path.startsWith('/consignments/') ||
            path.startsWith('/reports/') ||
            path.startsWith('/more/')) &&
        !auth.state.authenticated) {
      return AppRoutes.login;
    }
    if ((path == AppRoutes.login || path == AppRoutes.register) &&
        auth.state.authenticated) {
      return AppRoutes.home;
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/inspections',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<InspectionsBloc>(),
        child: InspectionsPage(
          productsRepository: getIt<ProductsRepository>(),
          repository: getIt<InspectionsRepository>(),
          receiptFiles: getIt<InspectionReceiptFiles>(),
          storesRepository: getIt<StoresRepository>(),
          mode: state.uri.queryParameters['mode'] == 'withdrawal'
              ? InspectionMode.withdrawal
              : InspectionMode.sales,
          storeId: state.uri.queryParameters['storeId'],
          storeName: state.uri.queryParameters['storeName'],
        ),
      ),
    ),
    GoRoute(
      path: '/inspections/batches/:id',
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<InspectionFormBloc>()
              ..add(InspectionFormOpened(state.pathParameters['id']!)),
        child: InspectionFormPage(
          batchId: state.pathParameters['id']!,
          mode: state.uri.queryParameters['mode'] == 'withdrawal'
              ? InspectionMode.withdrawal
              : InspectionMode.sales,
          repository: getIt<InspectionsRepository>(),
          receiptFiles: getIt<InspectionReceiptFiles>(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.splashWelcome,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SplashscreenBloc>(param1: SplashscreenStep.welcome),
        child: SplashscreenPage(
          onContinue: () async {
            await context.push<void>(AppRoutes.splashProducts);
          },
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.splashProducts,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SplashscreenBloc>(param1: SplashscreenStep.products),
        child: SplashscreenDetailsPage(
          onContinue: () async {
            await context.push<void>(AppRoutes.splashOverview);
          },
          onSkip: () async {
            await getIt<SplashscreenRepository>().completeIntro();
            if (context.mounted) context.go(AppRoutes.login);
          },
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.splashOverview,
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SplashscreenBloc>(param1: SplashscreenStep.overview),
        child: SplashscreenDetailsPage(
          onContinue: () async {
            await getIt<SplashscreenRepository>().completeIntro();
            if (context.mounted) context.go(AppRoutes.login);
          },
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => NotificationPermissionPrompt(
        push: getIt<PushService>(),
        child: LoginPage(
          repository: getIt<LoginRepository>(),
          onRegister: () async {
            final created = await context.push<bool>(AppRoutes.register);
            if (created == true && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Akun berhasil dibuat. Silakan masuk.'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 3),
                ),
              );
            }
          },
          onForgotPassword: () => context.push<bool>(AppRoutes.forgotPassword),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.forgotPassword,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ForgotBloc>(),
        child: ForgotPage(
          onBackToLogin: () {
            if (context.canPop()) {
              context.pop(false);
            } else {
              context.go(AppRoutes.login);
            }
          },
          onCompleted: () async {
            var rememberedPasswordCleared = true;
            try {
              await getIt<LoginRepository>().forgetRememberedPassword();
            } catch (_) {
              rememberedPasswordCleared = false;
            }
            if (!context.mounted) return;
            final messenger = ScaffoldMessenger.of(context);
            if (context.canPop()) {
              context.pop(true);
            } else {
              context.go(AppRoutes.login);
            }
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  rememberedPasswordCleared
                      ? 'Password berhasil diperbarui. Silakan masuk.'
                      : 'Password diperbarui, tetapi password tersimpan belum terhapus. Matikan Ingat saya untuk menghapusnya.',
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.register,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<RegisterBloc>(),
        child: RegisterPage(
          onBackToLogin: (created) {
            if (context.canPop()) {
              context.pop(created);
            } else {
              context.go(AppRoutes.login);
              if (created) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Akun berhasil dibuat. Silakan masuk.'),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            }
          },
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.home,
      builder: (context, routeState) => BlocBuilder<LoginBloc, LoginState>(
        builder: (context, state) {
          final entry = state.entry;
          if (entry == null) return const SizedBox.shrink();
          return BlocProvider(
            create: (_) => getIt<HomeBloc>()
              ..add(
                HomeRequested(DateTime.now().toIso8601String().substring(0, 7)),
              ),
            child: BlocProvider(
              create: (_) =>
                  getIt<SetupGuideBloc>()..add(const SetupGuideRequested()),
              child: SetupGuideHost(
                userId: entry.user.id,
                child: HomePage(
                  key: ValueKey(routeState.uri.toString()),
                  initialSection: routeState.uri.queryParameters['section'],
                  openConsignments:
                      routeState.uri.queryParameters['section'] ==
                      'consignments',
                  productsRepository: getIt<ProductsRepository>(),
                  businessRepository: getIt<BusinessRepository>(),
                  userName: entry.user.name,
                  email: entry.user.email,
                  notice: state.error ?? entry.preferenceNotice,
                  busy: state.status == LoginStatus.signingOut,
                  onLogout: () => auth.add(const LoginLogoutRequested()),
                ),
              ),
            ),
          );
        },
      ),
    ),
    GoRoute(
      path: '/more/getting-started',
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SetupGuideBloc>()..add(const SetupGuideRequested()),
        child: const SetupGuidePage(),
      ),
    ),
    GoRoute(
      path: '/more/getting-started/workspace',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SetupGuideBloc>(),
        child: const SetupWorkspacePage(),
      ),
    ),
    GoRoute(
      path: '/more/settings',
      builder: (context, state) => MoreSettingsPage(
        userName: auth.state.entry?.user.name ?? '',
        email: auth.state.entry?.user.email ?? '',
        businessName: state.extra is String ? state.extra as String : null,
        onLogout: () => auth.add(const LoginLogoutRequested()),
        busy: auth.state.status == LoginStatus.signingOut,
      ),
    ),
    GoRoute(
      path: '/more/profile',
      builder: (context, state) => MoreProfilePage(
        userName: auth.state.entry?.user.name ?? '',
        email: auth.state.entry?.user.email ?? '',
      ),
    ),
    GoRoute(
      path: '/more/about',
      builder: (context, state) => const MoreAboutPage(),
    ),
    GoRoute(
      path: '/more/business',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<BusinessBloc>()..add(const BusinessRequested()),
        child: BusinessPage(
          repository: getIt<BusinessRepository>(),
          access: getIt<SubscriptionFeatureAccess>(),
        ),
      ),
    ),
    GoRoute(
      path: '/more/change-password',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ChangePasswordBloc>(),
        child: const ChangePasswordPage(),
      ),
    ),
    GoRoute(
      path: '/more/receipt',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<BusinessBloc>()..add(const BusinessRequested()),
        child: const ReceiptSettingsPage(),
      ),
    ),
    GoRoute(
      path: '/more/notifications',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<RemindersBloc>()..add(const RemindersRequested()),
        child: const NotificationsPage(),
      ),
    ),
    GoRoute(
      path: '/more/notification-settings',
      builder: (context, state) => const NotificationSettingsPage(),
    ),
    GoRoute(
      path: '/more/language',
      builder: (context, state) => const LanguageSettingsPage(),
    ),
    GoRoute(
      path: '/more/terms',
      builder: (context, state) =>
          const LegalPage(slug: 'syarat-dan-ketentuan'),
    ),
    GoRoute(
      path: '/more/privacy',
      builder: (context, state) => const LegalPage(slug: 'kebijakan-privasi'),
    ),
    GoRoute(
      path: '/more/support',
      builder: (context, state) => const LegalPage(slug: 'support'),
    ),
    GoRoute(
      path: '/more/faq',
      builder: (context, state) => const LegalPage(slug: 'faq'),
    ),
    GoRoute(
      path: '/more/deletion-info',
      builder: (context, state) => const LegalPage(slug: 'hapus-akun'),
    ),
    GoRoute(
      path: '/more/delete-account',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<AccountDeletionBloc>(),
        child: const AccountDeletionPage(),
      ),
    ),
    GoRoute(
      path: '/more/stores/new',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<StoresBloc>()..add(const StoresRequested()),
        child: const StoreFormPage(),
      ),
    ),
    GoRoute(
      path: '/more/stores',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<StoresBloc>()..add(const StoresRequested()),
        child: const StoresPage(),
      ),
    ),
    GoRoute(
      path: '/more/reminders',
      builder: (context, state) => BlocProvider(
        create: (_) {
          final bloc = getIt<RemindersBloc>();
          final type = state.uri.queryParameters['type'];
          if (type == 'visit' || type == 'expiry') {
            bloc.add(RemindersTypeChanged(type!));
          }
          return bloc..add(const RemindersRequested());
        },
        child: RemindersPage(initialType: state.uri.queryParameters['type']),
      ),
    ),
    GoRoute(
      path: '/more/subscription',
      builder: (context, state) => BlocProvider(
        create: (_) =>
            getIt<SubscriptionsBloc>()..add(const SubscriptionRequested()),
        child: const SubscriptionsPage(),
      ),
    ),
    GoRoute(
      path: '/more/printer',
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<PrinterBloc>()
          ..add(
            PrinterOpened(
              reconnectSaved:
                  state.uri.queryParameters['returnToReceipt'] == '1',
            ),
          ),
        child: PrinterPage(
          returnToReceipt: state.uri.queryParameters['returnToReceipt'] == '1',
        ),
      ),
    ),
    GoRoute(
      path: '/reports/:kind',
      builder: (context, state) {
        final key = state.pathParameters['kind'];
        final kinds = ReportKind.values.where(
          (k) => k.key == key && k != ReportKind.receivables,
        );
        final month = state.uri.queryParameters['month'] ?? '';
        if (kinds.isEmpty ||
            !RegExp(
              r'^(20[0-9]{2}|21[0-9]{2})-(0[1-9]|1[0-2])$',
            ).hasMatch(month)) {
          return const Scaffold(
            body: Center(child: Text('Laporan tidak ditemukan.')),
          );
        }
        final kind = kinds.first;
        return BlocProvider(
          create: (_) => getIt<ReportsBloc>()..add(ReportOpened(kind, month)),
          child: ReportDetailPage(kind: kind),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.productForm,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ProductsBloc>(),
        child: ProductFormPage(
          product: state.extra is Product ? state.extra as Product : null,
          repository: getIt<ProductsRepository>(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.consignmentForm,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<ConsignmentsBloc>(),
        child: ConsignmentFormPage(
          repository: getIt<ConsignmentsRepository>(),
          draft: state.extra is ConsignmentDetail
              ? state.extra as ConsignmentDetail
              : null,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.consignmentDetail,
      builder: (context, state) => BlocProvider(
        create: (_) => ConsignmentDetailBloc(getIt<ConsignmentsRepository>()),
        child: ConsignmentDetailPage(
          id: state.pathParameters['id']!,
          repository: getIt<ConsignmentsRepository>(),
          receiptFiles: getIt<ConsignmentReceiptFiles>(),
          storesRepository: getIt<StoresRepository>(),
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.foundation,
      builder: (context, state) => BlocProvider(
        create: (_) => getIt<SystemHealthBloc>(),
        child: const FoundationPage(),
      ),
    ),
  ],
);
