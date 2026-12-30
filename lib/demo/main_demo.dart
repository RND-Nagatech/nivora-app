import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../features/login/domain/entities/login_entry.dart';
import '../features/login/domain/repositories/login_repository.dart';
import '../features/login/domain/value_objects/login_input.dart';
import '../features/login/presentation/bloc/login_bloc.dart';
import '../features/login/presentation/bloc/login_event.dart';
import '../features/login/presentation/bloc/login_state.dart';
import '../features/printer/domain/printer_repository.dart';
import '../features/setup_guide/presentation/setup_tour.dart';
import '../routing/app_router.dart';
import '../routing/router_refresh.dart';
import '../shared/network/api_client.dart';
import '../utils/app_theme.dart';
import '../utils/injector.dart';
import 'demo_api_client.dart';
import 'demo_printer_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  getIt.unregister<ApiClient>();
  getIt.registerLazySingleton<ApiClient>(DemoApiClient.new);
  getIt.unregister<PrinterRepository>();
  getIt.registerLazySingleton<PrinterRepository>(DemoPrinterRepository.new);
  getIt.unregister<LoginRepository>();
  getIt.registerLazySingleton<LoginRepository>(_DemoLoginRepository.new);
  final auth = getIt<LoginBloc>()
    ..add(
      const LoginSubmitted(identifier: 'demo@nivora.id', password: 'demo12345'),
    );
  await auth.stream.firstWhere((state) => state.status == LoginStatus.ready);
  runApp(_ShowcaseApp(auth: auth));
}

class _ShowcaseApp extends StatefulWidget {
  final LoginBloc auth;
  const _ShowcaseApp({required this.auth});
  @override
  State<_ShowcaseApp> createState() => _ShowcaseAppState();
}

class _ShowcaseAppState extends State<_ShowcaseApp> {
  late final RouterRefresh refresh = RouterRefresh(widget.auth.stream);
  final overlays = SetupTourOverlayObserver();
  late final router = createAppRouter(
    widget.auth,
    refresh,
    introCompleted: true,
    observers: [overlays],
  );

  @override
  void dispose() {
    router.dispose();
    refresh.dispose();
    overlays.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: widget.auth,
    child: MaterialApp.router(
      title: 'NIVORA Demo',
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      builder: (context, child) => SetupTourHost(
        router: router,
        repository: getIt(),
        overlays: overlays,
        child: child ?? const SizedBox.shrink(),
      ),
      routerConfig: router,
    ),
  );
}

class _DemoLoginRepository implements LoginRepository {
  static const entry = LoginEntry(
    user: LoginUser(id: 'USR-DEMO', name: 'Rani', email: 'demo@nivora.id'),
  );
  @override
  Future<LoginEntry> login(LoginInput input) async => entry;
  @override
  Future<LoginEntry?> restore() async => entry;
  @override
  Future<void> prepareForLogin() async {}
  @override
  Future<void> logout() async {}
  @override
  Future<void> clearDeletedAccount() async {}
  @override
  Future<RememberedLogin?> readRememberedLogin() async => null;
  @override
  Future<void> forgetRememberedLogin() async {}
  @override
  Future<void> forgetRememberedPassword() async {}
}
