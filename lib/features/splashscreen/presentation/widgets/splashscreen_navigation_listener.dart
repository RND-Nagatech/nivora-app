import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/splashscreen_bloc.dart';
import '../bloc/splashscreen_event.dart';
import '../bloc/splashscreen_state.dart';

class SplashscreenNavigationListener extends StatelessWidget {
  final Future<void> Function() onContinue;
  final Future<void> Function()? onSkip;
  final Widget child;

  const SplashscreenNavigationListener({
    super.key,
    required this.onContinue,
    required this.child,
    this.onSkip,
  });

  Future<void> _navigate(BuildContext context, SplashscreenState state) async {
    final bloc = context.read<SplashscreenBloc>();
    try {
      final navigate = state.navigation == SplashscreenNavigation.skip
          ? onSkip
          : onContinue;
      if (navigate != null) await navigate();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text('Halaman belum dapat dibuka. Silakan coba lagi.'),
          ),
        );
      }
    } finally {
      if (!bloc.isClosed) bloc.add(const SplashscreenContinueAcknowledged());
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SplashscreenBloc, SplashscreenState>(
        listenWhen: (previous, current) =>
            !previous.navigationPending && current.navigationPending,
        listener: (context, state) => unawaited(_navigate(context, state)),
        child: child,
      );
}
