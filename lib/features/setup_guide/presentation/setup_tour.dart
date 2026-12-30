import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../routing/app_routes.dart';
import '../../../utils/color.dart';
import '../domain/setup_guide.dart';

enum SetupTourStage { menu, entry, form, editing, save, success }

class SetupTourState {
  final SetupStep? step;
  final SetupTourStage stage;
  final SetupGuide? guide;
  const SetupTourState({
    this.step,
    this.stage = SetupTourStage.menu,
    this.guide,
  });
}

sealed class SetupTourEvent {
  const SetupTourEvent();
}

class TourStarted extends SetupTourEvent {
  final SetupStep step;
  final SetupGuide guide;
  const TourStarted(this.step, this.guide);
}

class TourMoved extends SetupTourEvent {
  final SetupTourStage stage;
  final SetupGuide? guide;
  const TourMoved(this.stage, [this.guide]);
}

class TourStopped extends SetupTourEvent {
  const TourStopped();
}

class SetupTourBloc extends Bloc<SetupTourEvent, SetupTourState> {
  SetupTourBloc() : super(const SetupTourState()) {
    on<TourStarted>(
      (event, emit) =>
          emit(SetupTourState(step: event.step, guide: event.guide)),
    );
    on<TourMoved>((event, emit) {
      if (state.step != null) {
        emit(
          SetupTourState(
            step: state.step,
            stage: event.stage,
            guide: event.guide ?? state.guide,
          ),
        );
      }
    });
    on<TourStopped>((event, emit) => emit(const SetupTourState()));
  }
}

/// Route-owned anchors avoid keeping global keys on screens after navigation.
class _TourAnchors extends ChangeNotifier {
  final Map<String, Set<BuildContext>> _items = {};
  bool _disposed = false;
  void changed() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) notifyListeners();
    });
  }

  void attach(String id, BuildContext context) {
    _items.putIfAbsent(id, () => {}).add(context);
    changed();
  }

  void detach(String id, BuildContext context) {
    _items[id]?.remove(context);
    changed();
  }

  BuildContext? find(String id) {
    for (final context in _items[id] ?? <BuildContext>{}) {
      if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) {
        continue;
      }
      var offstage = false;
      context.visitAncestorElements((element) {
        if (element.widget case Offstage(offstage: true)) offstage = true;
        return !offstage;
      });
      final box = context.findRenderObject();
      if (!offstage && box is RenderBox && box.attached && box.hasSize) {
        return context;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    _items.clear();
    super.dispose();
  }
}

class _TourScope extends InheritedWidget {
  final _TourAnchors anchors;
  final void Function(SetupStep, SetupGuide) start;
  final bool Function() canAutoStart;
  const _TourScope({
    required this.anchors,
    required this.start,
    required this.canAutoStart,
    required super.child,
  });
  static _TourScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TourScope>();
  @override
  bool updateShouldNotify(_TourScope oldWidget) => anchors != oldWidget.anchors;
}

void startSetupTour(BuildContext context, SetupStep step, SetupGuide guide) {
  _TourScope.maybeOf(context)?.start(step, guide);
}

bool canAutoStartSetupTour(BuildContext context) =>
    _TourScope.maybeOf(context)?.canAutoStart() ?? false;

/// Let dialogs, pickers and sheets receive input while a form is being filled.
class SetupTourOverlayObserver extends NavigatorObserver {
  final ValueNotifier<bool> hasPopup = ValueNotifier(false);
  final Set<Route<dynamic>> _popups = {};
  bool _disposed = false;
  void _update() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) hasPopup.value = _popups.isNotEmpty;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void dispose() {
    _disposed = true;
    hasPopup.dispose();
    _popups.clear();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute<dynamic>) {
      _popups.add(route);
      _update();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_popups.remove(route)) _update();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_popups.remove(route)) _update();
  }
}

class SetupTourAnchor extends StatefulWidget {
  final String id;
  final Widget child;
  const SetupTourAnchor({super.key, required this.id, required this.child});
  @override
  State<SetupTourAnchor> createState() => _SetupTourAnchorState();
}

class _SetupTourAnchorState extends State<SetupTourAnchor> {
  _TourAnchors? _anchors;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final anchors = _TourScope.maybeOf(context)?.anchors;
    if (identical(anchors, _anchors)) return;
    _anchors?.detach(widget.id, context);
    _anchors = anchors;
    _anchors?.attach(widget.id, context);
  }

  @override
  void didUpdateWidget(SetupTourAnchor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _anchors?.detach(oldWidget.id, context);
      _anchors?.attach(widget.id, context);
    }
  }

  @override
  void dispose() {
    _anchors?.detach(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class SetupTourHost extends StatefulWidget {
  final GoRouter router;
  final SetupGuideRepository repository;
  final SetupTourOverlayObserver overlays;
  final Widget child;
  const SetupTourHost({
    super.key,
    required this.router,
    required this.repository,
    required this.overlays,
    required this.child,
  });
  @override
  State<SetupTourHost> createState() => _SetupTourHostState();
}

class _SetupTourHostState extends State<SetupTourHost> {
  final _anchors = _TourAnchors();
  final _bloc = SetupTourBloc();
  StreamSubscription<SetupTourState>? _subscription;
  Rect? _hole;
  String? _revealed;
  bool _scheduled = false;
  bool _scrolling = false;
  bool _busy = false;
  int _generation = 0;
  bool _startedThisSession = false;

  @override
  void initState() {
    super.initState();
    _anchors.addListener(_schedule);
    _subscription = _bloc.stream.listen((_) => _schedule());
    widget.overlays.hasPopup.addListener(_popupChanged);
    widget.router.routerDelegate.addListener(_routeChanged);
  }

  void _popupChanged() {
    if (mounted) setState(() {});
    _schedule();
  }

  void _routeChanged() {
    final path = widget.router.routerDelegate.currentConfiguration.uri.path;
    if (path == '/login' || path == '/register' || path == '/') {
      _stop();
      _startedThisSession = false;
    }
    _schedule();
  }

  String? _anchor(SetupTourState state) {
    final step = state.step;
    if (step == null) return null;
    return switch (state.stage) {
      SetupTourStage.menu => switch (step) {
        SetupStep.workspace || SetupStep.store => 'nav-more',
        SetupStep.product => 'nav-products',
        SetupStep.consignment => 'nav-consignments',
      },
      SetupTourStage.entry => 'entry-${step.name}',
      SetupTourStage.form => 'form-${step.name}',
      SetupTourStage.save => 'save-${step.name}',
      _ => null,
    };
  }

  void _schedule() {
    if (_scheduled || !mounted) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _scheduled = false;
      if (!mounted) return;
      final id = _anchor(_bloc.state);
      final target = id == null ? null : _anchors.find(id);
      if (target != null && _revealed != id && !_scrolling) {
        _revealed = id;
        _scrolling = true;
        try {
          await Scrollable.ensureVisible(
            target,
            duration: const Duration(milliseconds: 220),
            alignment: .25,
          );
        } finally {
          _scrolling = false;
          _schedule();
        }
        return;
      }
      Rect? rect;
      final box = target?.findRenderObject();
      final host = context.findRenderObject();
      if (box is RenderBox &&
          box.attached &&
          box.hasSize &&
          host is RenderBox &&
          host.attached) {
        final origin = host.globalToLocal(box.localToGlobal(Offset.zero));
        rect = (origin & box.size)
            .inflate(6)
            .intersect(Offset.zero & host.size);
        if (rect.isEmpty) rect = null;
      }
      if (_hole != rect) setState(() => _hole = rect);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _move(SetupTourStage stage) {
    _revealed = null;
    if (mounted) setState(() => _hole = null);
    _bloc.add(TourMoved(stage));
    _schedule();
  }

  void _start(SetupStep step, SetupGuide guide) {
    if (!guide.canStart(step) || guide.completed.contains(step)) return;
    _startedThisSession = true;
    _generation++;
    _revealed = null;
    _bloc.add(TourStarted(step, guide));
    if (!guide.seen) {
      unawaited(widget.repository.acknowledge().catchError((Object _) {}));
    }
    widget.router.go('/home');
    _schedule();
  }

  void _stop() {
    if (_bloc.state.step == null) return;
    _generation++;
    _bloc.add(const TourStopped());
    _revealed = null;
    _busy = false;
    if (mounted) setState(() => _hole = null);
  }

  Future<void> _openForm(SetupStep step) async {
    if (_busy) return;
    _busy = true;
    final generation = _generation;
    _move(SetupTourStage.form);
    try {
      final form = widget.router.push<Object?>(switch (step) {
        SetupStep.workspace => '/more/getting-started/workspace',
        SetupStep.product => AppRoutes.productForm,
        SetupStep.store => '/more/stores/new',
        SetupStep.consignment => AppRoutes.consignmentForm,
      });
      _busy = false;
      await form;
      if (!mounted || generation != _generation) return;
      final guide = await widget.repository.current();
      if (!mounted || generation != _generation) return;
      _busy = false;
      if (guide.completed.contains(step)) {
        _bloc.add(TourMoved(SetupTourStage.success, guide));
      } else {
        _move(SetupTourStage.entry);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        _busy = false;
        _move(SetupTourStage.entry);
      }
    }
  }

  void _next() {
    final state = _bloc.state;
    final step = state.step;
    if (step == null || _busy) return;
    switch (state.stage) {
      case SetupTourStage.menu:
        if (step == SetupStep.workspace || step == SetupStep.store) {
          _move(SetupTourStage.entry);
          widget.router.go('/home?section=more');
        } else {
          _move(SetupTourStage.entry);
          widget.router.go(
            '/home?section=${step == SetupStep.product ? 'products' : 'consignments'}',
          );
        }
      case SetupTourStage.entry:
        unawaited(_openForm(step));
      case SetupTourStage.form:
        _move(SetupTourStage.editing);
      case SetupTourStage.editing:
        FocusManager.instance.primaryFocus?.unfocus();
        _move(SetupTourStage.save);
      case SetupTourStage.save:
        _move(SetupTourStage.editing);
      case SetupTourStage.success:
        final guide = state.guide!;
        for (final candidate in SetupStep.values) {
          if (!guide.completed.contains(candidate) &&
              guide.canStart(candidate)) {
            _start(candidate, guide);
            return;
          }
        }
        _stop();
        widget.router.go('/home');
    }
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_routeChanged);
    widget.overlays.hasPopup.removeListener(_popupChanged);
    _subscription?.cancel();
    _anchors.removeListener(_schedule);
    _anchors.dispose();
    unawaited(_bloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _TourScope(
    anchors: _anchors,
    start: _start,
    canAutoStart: () => !_startedThisSession && _bloc.state.step == null,
    child: BlocBuilder<SetupTourBloc, SetupTourState>(
      bloc: _bloc,
      builder: (context, state) {
        final step = state.step;
        final guided = step != null && !widget.overlays.hasPopup.value;
        final editing = state.stage == SetupTourStage.editing;
        final saving = state.stage == SetupTourStage.save;
        return NotificationListener<ScrollNotification>(
          onNotification: (_) {
            if (guided) _schedule();
            return false;
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              if (guided) ...[
                if (!editing) ...[
                  IgnorePointer(
                    child: CustomPaint(painter: _SpotlightPainter(_hole)),
                  ),
                  if (_hole != null) ...[
                    ..._outsideBlocks(_hole!, MediaQuery.sizeOf(context)),
                    if (!saving)
                      Positioned.fromRect(
                        rect: _hole!,
                        child: state.stage == SetupTourStage.form
                            ? Listener(
                                behavior: HitTestBehavior.translucent,
                                onPointerDown: (_) => _next(),
                              )
                            : GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _next,
                              ),
                      ),
                  ] else
                    const ModalBarrier(
                      dismissible: false,
                      color: Colors.transparent,
                    ),
                ],
                if (!(editing && MediaQuery.viewInsetsOf(context).bottom > 0))
                  Align(
                    alignment:
                        _hole != null &&
                            _hole!.center.dy >
                                MediaQuery.sizeOf(context).height / 2
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: _CoachCard(
                          step: step,
                          stage: state.stage,
                          onNext: _next,
                          onSkip: _stop,
                          complete: state.guide?.remaining == 0,
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );

  List<Widget> _outsideBlocks(Rect hole, Size size) {
    final r = hole.intersect(Offset.zero & size);
    Widget block(Rect rect) => Positioned.fromRect(
      rect: rect,
      child: const ModalBarrier(dismissible: false, color: Colors.transparent),
    );
    return [
      block(Rect.fromLTRB(0, 0, size.width, math.max(0, r.top))),
      block(Rect.fromLTRB(0, r.bottom, size.width, size.height)),
      block(Rect.fromLTRB(0, r.top, math.max(0, r.left), r.bottom)),
      block(Rect.fromLTRB(r.right, r.top, size.width, r.bottom)),
    ];
  }
}

class _SpotlightPainter extends CustomPainter {
  final Rect? hole;
  const _SpotlightPainter(this.hole);
  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    if (hole == null) {
      canvas.drawPath(full, Paint()..color = const Color(0x66000000));
      return;
    }
    final cut = Path()
      ..addRRect(RRect.fromRectAndRadius(hole!, const Radius.circular(14)));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, cut),
      Paint()..color = const Color(0x77000000),
    );
    canvas.drawPath(
      cut,
      Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) => oldDelegate.hole != hole;
}

class _CoachCard extends StatelessWidget {
  final SetupStep step;
  final SetupTourStage stage;
  final VoidCallback onNext, onSkip;
  final bool complete;
  const _CoachCard({
    required this.step,
    required this.stage,
    required this.onNext,
    required this.onSkip,
    required this.complete,
  });
  String get _name => switch (step) {
    SetupStep.workspace => 'profil usaha',
    SetupStep.product => 'produk',
    SetupStep.store => 'mitra toko',
    SetupStep.consignment => 'penitipan',
  };
  @override
  Widget build(BuildContext context) {
    if (stage == SetupTourStage.editing) {
      return Material(
        color: Colors.white,
        elevation: 8,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: onNext,
              child: const Text('Tunjukkan tombol simpan'),
            ),
            _StopTourButton(onPressed: onSkip),
          ],
        ),
      );
    }
    final message = switch (stage) {
      SetupTourStage.menu =>
        'Buka bagian ${step == SetupStep.workspace || step == SetupStep.store
            ? 'Lainnya'
            : step == SetupStep.product
            ? 'Produk'
            : 'Penitipan'} untuk menyiapkan $_name.',
      SetupTourStage.entry =>
        step == SetupStep.workspace
            ? 'Pilih kartu usaha untuk membuat profil usaha.'
            : 'Pilih tombol tambah untuk membuat $_name pertama.',
      SetupTourStage.form => switch (step) {
        SetupStep.workspace => 'Isi nama usaha pada kolom yang ditandai.',
        SetupStep.product =>
          'Isi nama, satuan, tanggal produksi dan kedaluwarsa, serta stok awal.',
        SetupStep.store =>
          'Isi nama toko dan lengkapi kontak serta alamat bila tersedia.',
        SetupStep.consignment =>
          'Pilih mitra toko dan produk, lalu isi jumlah serta harga titip.',
      },
      SetupTourStage.save =>
        'Periksa isian, lalu tekan tombol yang ditandai untuk menyimpan.',
      SetupTourStage.success =>
        complete
            ? 'Semua persiapan awal sudah selesai.'
            : 'Data $_name sudah tersimpan. Lanjutkan ke langkah berikutnya.',
      _ => '',
    };
    final title = switch (stage) {
      SetupTourStage.menu => 'Temukan menu $_name',
      SetupTourStage.entry =>
        step == SetupStep.workspace ? 'Profil usaha' : 'Tambah $_name',
      SetupTourStage.form => 'Isi data $_name',
      SetupTourStage.save => 'Simpan $_name',
      SetupTourStage.success => 'Langkah selesai',
      _ => '',
    };
    return Material(
      color: Colors.white,
      elevation: 10,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _StopTourButton(onPressed: onSkip),
              ],
            ),
            Text(
              message,
              style: const TextStyle(height: 1.4, color: AppColors.muted),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onNext,
                child: Text(
                  stage == SetupTourStage.save
                      ? 'Kembali mengisi'
                      : stage == SetupTourStage.success && complete
                      ? 'Selesai'
                      : 'Lanjut',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The coach is above the router's Navigator. Tooltips need a Navigator
// Overlay, so provide the accessible label through semantics instead.
class _StopTourButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _StopTourButton({required this.onPressed});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Hentikan panduan',
    child: IconButton(
      onPressed: onPressed,
      icon: const Icon(Icons.close_rounded, size: 20),
    ),
  );
}
