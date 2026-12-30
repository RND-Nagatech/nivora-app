import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/setup_guide.dart';
import 'setup_guide_event.dart';
import 'setup_guide_state.dart';
export 'setup_guide_event.dart';
export 'setup_guide_state.dart';

class SetupGuideBloc extends Bloc<SetupGuideEvent, SetupGuideState> {
  final SetupGuideRepository repository;
  SetupGuideBloc(this.repository) : super(const SetupGuideState()) {
    on<SetupGuideRequested>((event, emit) async {
      emit(SetupGuideState(guide: state.guide, loading: true));
      try {
        final guide = await repository.current();
        if (!emit.isDone) emit(SetupGuideState(guide: guide));
      } on AppFailure catch (e) {
        if (!emit.isDone) {
          emit(SetupGuideState(guide: state.guide, error: e.message));
        }
      } catch (_) {
        if (!emit.isDone) {
          emit(
            SetupGuideState(
              guide: state.guide,
              error: 'Panduan belum dapat dimuat.',
            ),
          );
        }
      }
    });
    on<SetupWorkspaceSubmitted>((event, emit) async {
      if (state.saving) return;
      emit(const SetupGuideState(saving: true));
      try {
        await repository.createWorkspace(event.name);
        if (!emit.isDone) emit(const SetupGuideState(workspaceCreated: true));
      } on AppFailure catch (e) {
        if (!emit.isDone) emit(SetupGuideState(error: e.message));
      } catch (_) {
        if (!emit.isDone) {
          emit(const SetupGuideState(error: 'Usaha belum dapat dibuat.'));
        }
      }
    });
  }
}
