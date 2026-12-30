import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../domain/subscription_snapshot.dart';
import 'subscriptions_event.dart';
import 'subscriptions_state.dart';

class SubscriptionsBloc extends Bloc<SubscriptionsEvent, SubscriptionsState> {
  final SubscriptionsRepository repository;
  final _keys = <String, String>{};
  SubscriptionsBloc(this.repository) : super(const SubscriptionsState()) {
    on<SubscriptionRequested>((event, emit) async {
      if (state.busy) return;
      final previous = state.snapshot;
      emit(
        SubscriptionsState(
          status: previous == null
              ? SubscriptionsStatus.loading
              : SubscriptionsStatus.ready,
          snapshot: previous,
          busy: true,
        ),
      );
      try {
        final snapshot = event.sync
            ? await repository.sync()
            : await repository.current();
        if (!emit.isDone) {
          emit(
            SubscriptionsState(
              status: SubscriptionsStatus.ready,
              snapshot: snapshot,
            ),
          );
        }
      } catch (error) {
        if (!emit.isDone) {
          emit(
            SubscriptionsState(
              status: previous == null
                  ? SubscriptionsStatus.failure
                  : SubscriptionsStatus.ready,
              snapshot: previous,
              error: error.toString(),
            ),
          );
        }
      }
    });
    on<SubscriptionCheckoutRequested>((event, emit) async {
      if (state.busy || state.snapshot == null) return;
      final previous = state.snapshot!;
      final key = _keys.putIfAbsent('${event.plan}:${event.cycle}', () {
        final random = Random.secure();
        return List.generate(
          24,
          (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
        ).join();
      });
      emit(
        SubscriptionsState(
          status: SubscriptionsStatus.ready,
          snapshot: previous,
          busy: true,
        ),
      );
      try {
        final invoice = await repository.checkout(event.plan, event.cycle, key);
        _keys.remove('${event.plan}:${event.cycle}');
        final snapshot = await repository.current();
        if (!emit.isDone) {
          emit(
            SubscriptionsState(
              status: SubscriptionsStatus.ready,
              snapshot: snapshot,
              createdInvoice: invoice,
            ),
          );
        }
      } catch (error) {
        if (!emit.isDone) {
          emit(
            SubscriptionsState(
              status: SubscriptionsStatus.ready,
              snapshot: previous,
              error: error.toString(),
            ),
          );
        }
      }
    });
  }
}
