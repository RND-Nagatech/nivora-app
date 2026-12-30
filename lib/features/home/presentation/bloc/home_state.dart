import '../../domain/entities/dashboard.dart';

enum HomeStatus { initial, loading, ready, failure }

class HomeState {
  final HomeStatus status;
  final String month;
  final Dashboard? dashboard;
  final String? error;
  final String? errorCode;
  final bool salesAmountVisible;
  const HomeState({
    this.status = HomeStatus.initial,
    required this.month,
    this.dashboard,
    this.error,
    this.errorCode,
    this.salesAmountVisible = false,
  });
}
