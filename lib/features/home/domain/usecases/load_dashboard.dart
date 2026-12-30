import '../entities/dashboard.dart';
import '../repositories/dashboard_repository.dart';

class LoadDashboard {
  final DashboardRepository repository;
  const LoadDashboard(this.repository);
  Future<Dashboard> call(String month) => repository.load(month);
}
