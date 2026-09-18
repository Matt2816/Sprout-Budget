import '../preferences/app_preferences_controller.dart';
import '../../features/recurring/models/recurring_item.dart';
import 'sprout_api_client.dart';

class RecurringRepository {
  RecurringRepository({SproutApiClient? client})
      : _client = client ?? SproutApiClient.instance;

  final SproutApiClient _client;

  Future<RecurringSummary> list({DateTime? month}) async {
    final target = month ?? DateTime.now();
    final monthPart = target.month.toString().padLeft(2, '0');
    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/recurring',
      queryParameters: {'month': '${target.year}-$monthPart'},
    );
    return RecurringSummary.fromJson(response.data ?? const {});
  }

  Future<RecurringItem> get(String id) async {
    final response =
        await _client.get<Map<String, dynamic>>('/api/v1/recurring/$id');
    return RecurringItem.fromJson(response.data!);
  }

  Future<RecurringItem> create({
    required String type,
    required String name,
    required double amount,
    required String frequency,
    required DateTime nextDate,
    required bool active,
    String? categoryId,
    DateTime? backloadFrom,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      '/api/v1/recurring',
      data: {
        'type': type,
        'name': name,
        'amount': amount,
        'currency': AppPreferencesController.instance.currencyCode,
        'frequency': frequency,
        'nextDate': _isoDate(nextDate),
        'active': active,
        if (categoryId != null && categoryId.isNotEmpty)
          'categoryId': categoryId,
        if (backloadFrom != null) 'backloadFrom': _isoDate(backloadFrom),
      },
    );
    return RecurringItem.fromJson(response.data!);
  }

  Future<RecurringItem> update(
    String id, {
    String? type,
    String? name,
    double? amount,
    String? frequency,
    DateTime? nextDate,
    bool? active,
    String? categoryId,
    DateTime? backloadFrom,
  }) async {
    final response = await _client.put<Map<String, dynamic>>(
      '/api/v1/recurring/$id',
      data: {
        if (type != null) 'type': type,
        if (name != null) 'name': name,
        if (amount != null) 'amount': amount,
        if (frequency != null) 'frequency': frequency,
        if (nextDate != null) 'nextDate': _isoDate(nextDate),
        if (active != null) 'active': active,
        if (categoryId != null) 'categoryId': categoryId,
        if (backloadFrom != null) 'backloadFrom': _isoDate(backloadFrom),
      },
    );
    return RecurringItem.fromJson(response.data!);
  }

  Future<RecurringItem> setActive(String id, bool active) async {
    final response = await _client.patch<Map<String, dynamic>>(
      '/api/v1/recurring/$id/active',
      data: {'active': active},
    );
    return RecurringItem.fromJson(response.data!);
  }

  Future<void> delete(String id) async {
    await _client.delete<void>('/api/v1/recurring/$id');
  }

  static String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
