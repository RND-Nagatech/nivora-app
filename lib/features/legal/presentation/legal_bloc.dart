import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/legal_document.dart';

sealed class LegalEvent {
  const LegalEvent();
}

final class LegalStarted extends LegalEvent {
  const LegalStarted();
}

final class LegalEmailRequested extends LegalEvent {
  const LegalEmailRequested();
}

class LegalState {
  final LegalContent? content;
  final String? error;
  const LegalState({this.content, this.error});
}

class LegalBloc extends Bloc<LegalEvent, LegalState> {
  final LegalRepository repository;
  LegalBloc(this.repository) : super(const LegalState()) {
    on<LegalStarted>((event, emit) async {
      try {
        emit(LegalState(content: await repository.load()));
      } catch (_) {
        emit(const LegalState(error: 'Dokumen belum dapat dimuat.'));
      }
    });
    on<LegalEmailRequested>((event, emit) async {
      final content = state.content;
      if (content == null) return;
      bool opened = false;
      try {
        opened = await repository.openEmail(content.email);
      } catch (_) {
        /* Report below. */
      }
      emit(
        LegalState(
          content: content,
          error: opened
              ? null
              : 'Aplikasi email tidak tersedia. Hubungi alamat dukungan yang tercantum.',
        ),
      );
    });
  }
}
