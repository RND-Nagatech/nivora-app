import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/inspection.dart';
import 'inspection_form_event.dart';
import 'inspection_form_state.dart';

class InspectionFormBloc
    extends Bloc<InspectionFormEvent, InspectionFormState> {
  final InspectionsRepository repository;
  InspectionSubmission? _pending;
  int _revision = 0;
  InspectionFormBloc(this.repository) : super(const InspectionFormState()) {
    on<InspectionFormOpened>((event, emit) async {
      if (state.locked || state.status == InspectionFormStatus.saving) return;
      final revision = ++_revision;
      _pending = null;
      emit(const InspectionFormState());
      try {
        final batch = await repository.batch(event.id);
        if (revision == _revision) {
          emit(
            InspectionFormState(
              status: InspectionFormStatus.ready,
              batch: batch,
            ),
          );
        }
      } catch (error) {
        if (revision == _revision) {
          emit(
            InspectionFormState(
              status: InspectionFormStatus.failure,
              error: _message(error),
            ),
          );
        }
      }
    });
    on<InspectionAllocationChanged>((event, emit) {
      if (state.locked || state.status == InspectionFormStatus.saving) return;
      final batch = state.batch;
      final allocation = event.allocation;
      if (batch == null ||
          allocation.remaining(batch) < 0 ||
          [
            allocation.sold,
            allocation.returned,
            allocation.destroyed,
            allocation.variance,
          ].any((value) => value < 0)) {
        return;
      }
      _pending = null;
      emit(
        state.copyWith(
          status: InspectionFormStatus.ready,
          allocation: event.allocation,
        ),
      );
    });
    on<InspectionConfirmed>((event, emit) async {
      if (state.status == InspectionFormStatus.saving || state.batch == null) {
        return;
      }
      final validation = state.allocation.validate(state.batch!);
      if (validation != null) {
        emit(state.copyWith(error: validation));
        return;
      }
      _pending ??= InspectionSubmission(
        state.batch!,
        state.allocation,
        'check-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}',
      );
      emit(state.copyWith(status: InspectionFormStatus.saving));
      try {
        final id = await repository.submit(_pending!);
        emit(
          state.copyWith(
            status: InspectionFormStatus.success,
            savedId: id,
            locked: false,
          ),
        );
      } catch (error) {
        final code = error is AppFailure ? error.code : '';
        final definitive = {
          'BATCH_CHANGED',
          'INVALID_ALLOCATION',
          'DESTRUCTION_REASON_REQUIRED',
          'VARIANCE_REASON_REQUIRED',
          'AMOUNT_OVERFLOW',
          'INVALID_BATCH',
          'INSPECTION_INDEXES_REQUIRED',
          'STORE_NOT_FOUND',
          'WORKSPACE_REQUIRED',
          'UNAUTHENTICATED',
          'SESSION_CHANGED',
          'VALIDATION_ERROR',
          'FORBIDDEN',
          'NOT_FOUND',
          'PAYLOAD_TOO_LARGE',
          'RATE_LIMITED',
        };
        emit(
          state.copyWith(
            status: InspectionFormStatus.failure,
            locked: !definitive.contains(code),
            error: _message(error),
          ),
        );
      }
    });
  }
  String _message(Object error) => error is AppFailure
      ? error.message
      : 'Pengecekan belum dapat disimpan. Silakan coba lagi.';
}
