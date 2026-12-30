import 'package:flutter/material.dart';
import 'features/setup_guide/presentation/setup_tour.dart';
import 'features/setup_guide/domain/setup_guide.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'routing/app_router.dart';
import 'utils/app_theme.dart';
import 'dart:async';
import 'features/notifications/data/push_service.dart';
import 'features/login/presentation/bloc/login_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'features/login/presentation/bloc/login_bloc.dart';
import 'routing/router_refresh.dart';
import 'utils/injector.dart';

class NivoraApp extends StatefulWidget {
  final bool introCompleted;
  const NivoraApp({super.key, required this.introCompleted});
  @override
  State<NivoraApp> createState() => _NivoraAppState();
}

class _NivoraAppState extends State<NivoraApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<dynamic>? _messages;
  StreamSubscription<void>? _notificationOpens;
  @override
  void initState() {
    super.initState();
    _notificationOpens = getIt<PushService>().notificationOpens.listen((_) {
      if (_auth.state.status == LoginStatus.ready) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _auth.state.status == LoginStatus.ready) {
            _router.push('/more/notifications');
          }
        });
      }
    });
    _messages = getIt<PushService>().foregroundMessages.listen((message) {
      if (_auth.state.status != LoginStatus.ready) return;
      final notification = message.notification;
      if (notification != null) {
        _messenger.currentState?.showSnackBar(
          SnackBar(
            content: Text(
              [
                notification.title,
                notification.body,
              ].whereType<String>().join(' • '),
            ),
            action: SnackBarAction(
              label: 'Lihat',
              onPressed: () {
                if (_auth.state.status == LoginStatus.ready) {
                  _router.push('/more/notifications');
                }
              },
            ),
          ),
        );
      }
    });
  }

  late final _auth = getIt<LoginBloc>();
  late final _refresh = RouterRefresh(_auth.stream);
  final _tourOverlays = SetupTourOverlayObserver();
  late final _router = createAppRouter(
    _auth,
    _refresh,
    introCompleted: widget.introCompleted,
    observers: [_tourOverlays],
  );
  @override
  void dispose() {
    unawaited(_messages?.cancel());
    unawaited(_notificationOpens?.cancel());
    unawaited(getIt<PushService>().stop());
    _router.dispose();
    _tourOverlays.dispose();
    _refresh.dispose();
    unawaited(_auth.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _auth,
    child: BlocListener<LoginBloc, LoginState>(
      listenWhen: (previous, current) =>
          (previous.status == LoginStatus.ready) !=
          (current.status == LoginStatus.ready),
      listener: (_, state) {
        // Session revocation on the server prevents delivery after logout.
        unawaited(
          getIt<PushService>()
              .setSignedIn(state.status == LoginStatus.ready)
              .catchError((Object _) {}),
        );
      },
      child: MaterialApp.router(
        scaffoldMessengerKey: _messenger,
        title: 'NIVORA',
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
          router: _router,
          repository: getIt<SetupGuideRepository>(),
          overlays: _tourOverlays,
          child: child ?? const SizedBox.shrink(),
        ),
        routerConfig: _router,
      ),
    ),
  );
}
