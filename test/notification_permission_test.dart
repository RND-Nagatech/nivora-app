import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nivora/features/notifications/data/push_service.dart';
import 'package:nivora/features/notifications/presentation/notification_permission_bloc.dart';

class PushStub implements PushService {
  bool prompted = false;
  bool enabled = false;
  @override
  bool get available => true;
  @override
  Future<bool> wasPrompted() async => prompted;
  @override
  Future<bool> preference() async => enabled;
  @override
  Future<void> rememberPrompt() async {
    prompted = true;
  }

  @override
  Future<AuthorizationStatus?> permissionStatus() async =>
      AuthorizationStatus.authorized;
  @override
  Future<void> setEnabled(bool value) async {
    enabled = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('OS permission alone still offers the app opt-in', () async {
    final push = PushStub();
    final bloc = NotificationPermissionBloc(push);
    final offered = bloc.stream.firstWhere(
      (state) => state.phase == NotificationPromptPhase.offer,
    );
    bloc.add(const NotificationPermissionChecked());
    await offered;
    final hidden = bloc.stream.firstWhere(
      (state) => state.phase == NotificationPromptPhase.hidden,
    );
    bloc.add(const NotificationPermissionAccepted());
    await hidden;
    expect(push.enabled, true);
    expect(push.prompted, true);
    await bloc.close();
  });

  test(
    'an existing app preference prevents a redundant permission prompt',
    () async {
      final push = PushStub()..enabled = true;
      final bloc = NotificationPermissionBloc(push);
      final phases = <NotificationPromptPhase>[];
      final subscription = bloc.stream.listen(
        (state) => phases.add(state.phase),
      );
      bloc.add(const NotificationPermissionChecked());
      await bloc.close();
      expect(push.prompted, true);
      expect(phases, isEmpty);
      await subscription.cancel();
    },
  );
}
