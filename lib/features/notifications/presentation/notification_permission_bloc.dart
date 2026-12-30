import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/push_service.dart';

sealed class NotificationPermissionEvent {
  const NotificationPermissionEvent();
}

final class NotificationPermissionChecked extends NotificationPermissionEvent {
  const NotificationPermissionChecked();
}

final class NotificationPermissionAccepted extends NotificationPermissionEvent {
  const NotificationPermissionAccepted();
}

final class NotificationPermissionDeferred extends NotificationPermissionEvent {
  const NotificationPermissionDeferred();
}

enum NotificationPromptPhase { hidden, offer, requesting }

class NotificationPermissionState {
  final NotificationPromptPhase phase;
  final String? error;
  const NotificationPermissionState(this.phase, {this.error});
}

class NotificationPermissionBloc
    extends Bloc<NotificationPermissionEvent, NotificationPermissionState> {
  final PushService push;

  NotificationPermissionBloc(this.push)
    : super(const NotificationPermissionState(NotificationPromptPhase.hidden)) {
    on<NotificationPermissionChecked>((event, emit) async {
      if (!push.available) return;
      try {
        if (await push.wasPrompted()) return;
        final status = await push.permissionStatus();
        if ((status == AuthorizationStatus.authorized ||
                status == AuthorizationStatus.provisional) &&
            await push.preference()) {
          await push.rememberPrompt();
          return;
        }
        emit(const NotificationPermissionState(NotificationPromptPhase.offer));
      } catch (_) {
        // A failed permission check must never block login.
      }
    });
    on<NotificationPermissionAccepted>((event, emit) async {
      if (state.phase != NotificationPromptPhase.offer) return;
      emit(
        const NotificationPermissionState(NotificationPromptPhase.requesting),
      );
      try {
        await push.setEnabled(true);
        await push.rememberPrompt();
        emit(const NotificationPermissionState(NotificationPromptPhase.hidden));
      } on StateError catch (error) {
        try {
          await push.rememberPrompt();
        } catch (_) {
          // A storage failure must not keep the permission dialog open.
        }
        emit(
          NotificationPermissionState(
            NotificationPromptPhase.hidden,
            error: error.message.toString(),
          ),
        );
      } catch (_) {
        emit(
          const NotificationPermissionState(
            NotificationPromptPhase.offer,
            error: 'Izin belum dapat diatur. Silakan coba lagi.',
          ),
        );
      }
    });
    on<NotificationPermissionDeferred>((event, emit) async {
      if (state.phase == NotificationPromptPhase.requesting) return;
      try {
        await push.rememberPrompt();
      } catch (_) {
        // Keep the current screen usable if secure storage is unavailable.
      }
      emit(const NotificationPermissionState(NotificationPromptPhase.hidden));
    });
  }
}
