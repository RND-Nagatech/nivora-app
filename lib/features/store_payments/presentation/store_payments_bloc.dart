import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../shared/errors/app_failure.dart';
import '../domain/store_payment.dart';
import 'store_payments_event.dart';
import 'store_payments_state.dart';

class StorePaymentsBloc extends Bloc<StorePaymentsEvent, StorePaymentsState> {
  final StorePaymentsRepository repository;
  StorePaymentInput? _pending;
  String? _key;
  int _revision = 0;
  StorePaymentsBloc(this.repository) : super(const StorePaymentsState()) {
    on<StorePaymentsListRequested>((event, emit) async {
      final revision = ++_revision;
      emit(const StorePaymentsState(status: StorePaymentsStatus.loading));
      try {
        final list = await repository.list(
          month: event.month,
          status: event.status,
          page: event.page,
        );
        if (revision == _revision) {
          emit(
            StorePaymentsState(status: StorePaymentsStatus.ready, list: list),
          );
        }
      } catch (e) {
        if (revision == _revision) {
          emit(
            StorePaymentsState(
              status: StorePaymentsStatus.failure,
              error: _message(e),
            ),
          );
        }
      }
    });
    on<StorePaymentDetailRequested>((event, emit) async {
      if (state.locked || state.status == StorePaymentsStatus.saving) return;
      final revision = ++_revision;
      emit(const StorePaymentsState(status: StorePaymentsStatus.loading));
      try {
        final detail = await repository.detail(event.id);
        if (revision == _revision) {
          emit(
            StorePaymentsState(
              status: StorePaymentsStatus.ready,
              detail: detail,
            ),
          );
        }
      } catch (e) {
        if (revision == _revision) {
          emit(
            StorePaymentsState(
              status: StorePaymentsStatus.failure,
              error: _message(e),
            ),
          );
        }
      }
    });
    on<StorePaymentSubmitted>((event, emit) async {
      if (state.status == StorePaymentsStatus.saving || state.detail == null) {
        return;
      }
      if (_pending == null) {
        _pending = event.input;
        _key =
            'payment-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 30)}';
      }
      final detail = state.detail;
      emit(
        StorePaymentsState(
          status: StorePaymentsStatus.saving,
          detail: detail,
          locked: true,
        ),
      );
      try {
        await repository.record(_pending!, _key!);
        _pending = null;
        _key = null;
        emit(
          StorePaymentsState(
            status: StorePaymentsStatus.success,
            detail: detail,
          ),
        );
      } catch (e) {
        final code = e is AppFailure ? e.code : '';
        final definitive = {
          'VALIDATION_ERROR',
          'CONFLICT',
          'NOT_FOUND',
          'PAYMENT_EXCEEDS_BALANCE',
          'SETTLEMENT_CHANGED',
          'IDEMPOTENCY_CONFLICT',
          'UNAUTHENTICATED',
          'SESSION_CHANGED',
          'SUBSCRIPTION_REQUIRED',
          'STORE_PAYMENT_INDEXES_REQUIRED',
        }.contains(code);
        if (definitive) {
          _pending = null;
          _key = null;
        }
        emit(
          StorePaymentsState(
            status: StorePaymentsStatus.failure,
            detail: detail,
            error: _message(e),
            locked: !definitive,
          ),
        );
      }
    });
  }
  String _message(Object e) =>
      e is AppFailure ? e.message : 'Pembayaran belum dapat diproses.';
}
