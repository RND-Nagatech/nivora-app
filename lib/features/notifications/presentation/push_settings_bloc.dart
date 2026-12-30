import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/push_service.dart';
import 'push_settings_event.dart';
import 'push_settings_state.dart';

class PushSettingsBloc extends Bloc<PushSettingsEvent, PushSettingsState> {
  final PushService service;
  PushSettingsBloc(this.service) : super(const PushSettingsState()) {
    on<PushSettingsLoaded>((event, emit) async {
      try {
        emit(
          PushSettingsState(
            enabled: await service.preference(),
            available: service.available,
            busy: false,
          ),
        );
      } catch (_) {
        emit(
          PushSettingsState(
            available: service.available,
            busy: false,
            error: 'Preferensi notifikasi belum dapat dibaca.',
          ),
        );
      }
    });
    on<PushSettingsChanged>((event, emit) async {
      if (state.busy || !service.available) return;
      final previous = state.enabled;
      emit(PushSettingsState(enabled: previous, available: true));
      try {
        await service.setEnabled(event.enabled);
        emit(
          PushSettingsState(
            enabled: event.enabled,
            available: true,
            busy: false,
          ),
        );
      } on StateError catch (error) {
        emit(
          PushSettingsState(
            enabled: previous,
            available: true,
            busy: false,
            error: error.message.toString(),
          ),
        );
      } catch (_) {
        emit(
          PushSettingsState(
            enabled: previous,
            available: true,
            busy: false,
            error:
                'Notifikasi belum dapat disetel. Periksa koneksi dan coba lagi.',
          ),
        );
      }
    });
  }
}
