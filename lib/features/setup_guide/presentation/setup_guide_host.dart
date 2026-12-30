import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/color.dart';
import '../data/setup_tour_install_store.dart';
import '../domain/setup_guide.dart';
import 'setup_guide_bloc.dart';
import 'setup_tour.dart';

class SetupGuideHost extends StatefulWidget {
  final Widget child;
  final String userId;
  const SetupGuideHost({super.key, required this.userId, required this.child});
  @override
  State<SetupGuideHost> createState() => _SetupGuideHostState();
}

class _SetupGuideHostState extends State<SetupGuideHost>
    with WidgetsBindingObserver {
  RouteInformationProvider? _routes;
  String? _lastPath;
  bool _offered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routes = GoRouter.of(context).routeInformationProvider;
    if (!identical(routes, _routes)) {
      _routes?.removeListener(_routeChanged);
      _routes = routes;
      _lastPath = routes.value.uri.path;
      routes.addListener(_routeChanged);
    }
  }

  void _routeChanged() {
    final path = _routes?.value.uri.path;
    if (path == _lastPath) return;
    _lastPath = path;
    if (path == '/home') _refresh();
  }

  void _refresh() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SetupGuideBloc>().add(const SetupGuideRequested());
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _offer(SetupGuide guide) {
    if (_offered || guide.remaining == 0) return;
    _offered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
        _offered = false;
        return;
      }
      if (!canAutoStartSetupTour(context)) return;
      const store = SetupTourInstallStore();
      final shouldStart = await store.shouldStart(
        widget.userId,
        serverSeen: guide.seen,
      );
      if (!mounted) return;
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
        _offered = false;
        return;
      }
      if (!shouldStart || !canAutoStartSetupTour(context)) return;
      for (final step in SetupStep.values) {
        if (!guide.completed.contains(step) && guide.canStart(step)) {
          startSetupTour(context, step, guide);
          unawaited(store.markStarted(widget.userId));
          break;
        }
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _routes?.removeListener(_routeChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<SetupGuideBloc, SetupGuideState>(
        listener: (_, state) {
          if (!state.loading && state.guide != null) _offer(state.guide!);
        },
        child: widget.child,
      );
}

class SetupGuideBanner extends StatelessWidget {
  const SetupGuideBanner({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<SetupGuideBloc, SetupGuideState>(
        builder: (context, state) {
          final guide = state.guide;
          if (guide == null || guide.remaining == 0) {
            return const SizedBox.shrink();
          }
          final count = SetupStep.values.length - guide.remaining;
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Material(
              color: const Color(0xFFEAF6ED),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => context.push('/more/getting-started'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.route_outlined,
                        color: AppColors.primary,
                        size: 27,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Panduan awal',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$count dari 4 langkah selesai',
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
