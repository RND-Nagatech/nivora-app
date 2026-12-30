import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/splashscreen_content.dart';
import '../../domain/repositories/splashscreen_repository.dart';
import 'splashscreen_event.dart';
import 'splashscreen_state.dart';

class SplashscreenBloc extends Bloc<SplashscreenEvent, SplashscreenState> {
  SplashscreenBloc(
    SplashscreenRepository repository, {
    required SplashscreenStep step,
  }) : super(SplashscreenState(content: repository.contentFor(step))) {
    on<SplashscreenContinueRequested>((event, emit) {
      if (state.navigationPending) return;
      emit(
        SplashscreenState(
          content: state.content,
          navigation: SplashscreenNavigation.next,
        ),
      );
    });
    on<SplashscreenSkipRequested>((event, emit) {
      if (state.navigationPending || state.content.skipLabel == null) return;
      emit(
        SplashscreenState(
          content: state.content,
          navigation: SplashscreenNavigation.skip,
        ),
      );
    });
    on<SplashscreenContinueAcknowledged>((event, emit) {
      if (!state.navigationPending) return;
      emit(SplashscreenState(content: state.content));
    });
  }
}
