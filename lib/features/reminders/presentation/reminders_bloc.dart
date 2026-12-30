import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/reminder.dart';
import 'reminders_event.dart';
import 'reminders_state.dart';

class RemindersBloc extends Bloc<RemindersEvent, RemindersState> {
  final RemindersRepository repository;
  RemindersBloc(this.repository) : super(const RemindersState()) {
    on<RemindersRequested>((event, emit) async {
      emit(state.copyWith(status: RemindersStatus.loading));
      try {
        emit(
          state.copyWith(
            status: RemindersStatus.ready,
            items: await repository.list(),
          ),
        );
      } catch (error) {
        emit(
          state.copyWith(
            status: RemindersStatus.failure,
            error: error.toString(),
          ),
        );
      }
    });
    on<RemindersTypeChanged>(
      (event, emit) => emit(state.copyWith(type: event.type)),
    );
  }
}
