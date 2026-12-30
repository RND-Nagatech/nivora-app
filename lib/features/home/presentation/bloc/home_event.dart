sealed class HomeEvent {
  const HomeEvent();
}

final class HomeRequested extends HomeEvent {
  final String month;
  const HomeRequested(this.month);
}

final class SalesAmountVisibilityToggled extends HomeEvent {
  const SalesAmountVisibilityToggled();
}
