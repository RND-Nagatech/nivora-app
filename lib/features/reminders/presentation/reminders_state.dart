import '../domain/reminder.dart';

enum RemindersStatus { initial, loading, ready, failure }

class RemindersState {
  final RemindersStatus status;
  final String type;
  final List<Reminder> items;
  final String? error;
  const RemindersState({
    this.status = RemindersStatus.initial,
    this.type = 'visit',
    this.items = const [],
    this.error,
  });
  RemindersState copyWith({
    RemindersStatus? status,
    String? type,
    List<Reminder>? items,
    String? error,
  }) => RemindersState(
    status: status ?? this.status,
    type: type ?? this.type,
    items: items ?? this.items,
    error: error,
  );
}
