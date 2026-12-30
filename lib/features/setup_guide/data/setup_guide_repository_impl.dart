import '../../../shared/network/api_client.dart';
import '../domain/setup_guide.dart';

class SetupGuideRepositoryImpl implements SetupGuideRepository {
  final ApiClient api;
  const SetupGuideRepositoryImpl(this.api);

  @override
  Future<SetupGuide> current() async {
    final response = await api.get('/setup-guide');
    if (response is! Map || response['steps'] is! Map) {
      throw const FormatException('Format panduan tidak sesuai.');
    }
    final steps = response['steps'] as Map;
    return SetupGuide(
      seen: response['seen'] == true,
      completed: SetupStep.values
          .where((step) => steps[step.name] == true)
          .toSet(),
    );
  }

  @override
  Future<void> acknowledge() async {
    await api.patch('/setup-guide/seen');
  }

  @override
  Future<void> createWorkspace(String name) async {
    await api.post('/workspaces', data: {'businessName': name});
  }
}
