import '../entities/dashboard.dart';

abstract interface class DashboardRepository {
  Future<Dashboard> load(String month);
}
