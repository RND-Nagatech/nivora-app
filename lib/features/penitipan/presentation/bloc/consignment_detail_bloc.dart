import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/consignments_repository.dart';
import 'consignment_detail_event.dart';
import 'consignment_detail_state.dart';

class ConsignmentDetailBloc
    extends Bloc<ConsignmentDetailEvent, ConsignmentDetailState> {
  final ConsignmentsRepository repository;
  ConsignmentDetailBloc(this.repository)
    : super(const ConsignmentDetailState()) {
    on<ConsignmentDetailRequested>((event, emit) async {
      emit(state.copyWith(loading: true));
      try {
        final detail = await repository.get(event.id);
        if (!emit.isDone) emit(state.copyWith(loading: false, detail: detail));
      } catch (error) {
        if (!emit.isDone) {
          emit(state.copyWith(loading: false, error: _message(error)));
        }
      }
    });
    on<ConsignmentVoidRequested>((event, emit) async {
      if (state.busy) return;
      emit(state.copyWith(busy: true, clearReceipt: true));
      try {
        final detail = await repository.voidConsignment(
          event.id,
          event.reason,
          event.notes,
        );
        if (!emit.isDone) {
          emit(state.copyWith(busy: false, detail: detail, voided: true));
        }
      } catch (error) {
        if (!emit.isDone) {
          emit(state.copyWith(busy: false, error: _message(error)));
        }
      }
    });
    on<ConsignmentReceiptRequested>((event, emit) async {
      if (state.busy) return;
      emit(state.copyWith(busy: true, clearReceipt: true));
      try {
        final receipt = await repository.receipt(event.id);
        if (!emit.isDone) emit(state.copyWith(busy: false, receipt: receipt));
      } catch (error) {
        if (!emit.isDone) {
          emit(state.copyWith(busy: false, error: _message(error)));
        }
      }
    });
  }

  static String _message(Object error) =>
      error.toString().replaceFirst('Exception: ', '');
}
