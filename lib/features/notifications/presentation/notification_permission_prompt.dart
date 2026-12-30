import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../utils/app_assets.dart';
import '../../../utils/color.dart';
import '../data/push_service.dart';
import 'notification_permission_bloc.dart';

class NotificationPermissionPrompt extends StatelessWidget {
  final PushService push;
  final Widget child;
  const NotificationPermissionPrompt({
    super.key,
    required this.push,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        NotificationPermissionBloc(push)
          ..add(const NotificationPermissionChecked()),
    child: _PermissionListener(child: child),
  );
}

class _PermissionListener extends StatefulWidget {
  final Widget child;
  const _PermissionListener({required this.child});

  @override
  State<_PermissionListener> createState() => _PermissionListenerState();
}

class _PermissionListenerState extends State<_PermissionListener> {
  bool _showing = false;

  void _offer(BuildContext context) {
    if (_showing) return;
    final bloc = context.read<NotificationPermissionBloc>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _showing ||
          ModalRoute.of(this.context)?.isCurrent != true ||
          bloc.state.phase != NotificationPromptPhase.offer) {
        return;
      }
      _showing = true;
      unawaited(
        showDialog<void>(
          context: this.context,
          barrierDismissible: false,
          builder: (_) =>
              BlocProvider.value(value: bloc, child: const _PermissionDialog()),
        ).whenComplete(() {
          _showing = false;
        }),
      );
    });
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<NotificationPermissionBloc, NotificationPermissionState>(
        listener: (context, state) {
          if (state.phase == NotificationPromptPhase.offer) _offer(context);
        },
        child: widget.child,
      );
}

class _PermissionDialog extends StatelessWidget {
  const _PermissionDialog();

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<NotificationPermissionBloc, NotificationPermissionState>(
    listener: (context, state) {
      if (state.phase == NotificationPromptPhase.hidden) {
        Navigator.of(context).pop();
      }
    },
    builder: (context, state) {
      final busy = state.phase == NotificationPromptPhase.requesting;
      return PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.softGreen,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Image.asset(AppAssets.logo, fit: BoxFit.contain),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Aktifkan notifikasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Dapatkan pengingat kunjungan toko dan produk yang mendekati kedaluwarsa.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Perangkat akan meminta izin setelah kamu melanjutkan.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      state.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.danger),
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => context.read<NotificationPermissionBloc>().add(
                            const NotificationPermissionAccepted(),
                          ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: busy
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Aktifkan notifikasi'),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.read<NotificationPermissionBloc>().add(
                            const NotificationPermissionDeferred(),
                          ),
                    child: const Text('Nanti saja'),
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
