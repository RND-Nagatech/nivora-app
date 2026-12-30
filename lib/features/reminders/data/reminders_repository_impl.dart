import '../../../shared/network/api_client.dart';
import '../../../utils/constants.dart';
import '../domain/reminder.dart';

class RemindersRepositoryImpl implements RemindersRepository {
  final ApiClient api;
  const RemindersRepositoryImpl(this.api);
  @override
  Future<List<Reminder>> list() async {
    final response = Map<String, dynamic>.from(
      await api.get(ApiConstants.reminders) as Map,
    );
    return (response['items'] as List).map((value) {
      final row = Map<String, dynamic>.from(value as Map);
      return Reminder(
        id: row['id'] as String,
        type: row['type'] as String,
        storeId: row['storeId'] as String?,
        storeName: row['storeName'] as String,
        productName: row['productName'] as String?,
        quantity: (row['quantity'] as num?)?.toInt(),
        scheduledAt: DateTime.parse(row['scheduledAt'] as String),
      );
    }).toList();
  }
}
