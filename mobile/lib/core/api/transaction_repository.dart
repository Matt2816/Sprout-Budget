import 'sprout_api_client.dart';
import '../preferences/app_preferences_controller.dart';
import '../../features/transactions/models/transaction_item.dart';
import '../../features/transactions/models/transaction_review_page.dart';
import 'category_repository.dart';

class TransactionRepository {
  TransactionRepository({
    SproutApiClient? client,
    CategoryRepository? categories,
  })  : _client = client ?? SproutApiClient.instance,
        _categories = categories ?? CategoryRepository();

  final SproutApiClient _client;
  final CategoryRepository _categories;

  Future<List<TransactionItem>> list({
    int limit = 100,
    bool allPages = false,
  }) async {
    final categoryNames = await _categories.nameLookup();
    if (!allPages) {
      final page = await _fetchPageResult(categoryNames, limit: limit);
      return page.items;
    }

    final items = <TransactionItem>[];
    String? cursor;
    var pages = 0;
    do {
      final page = await _fetchPageResult(categoryNames, limit: limit, cursor: cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      pages += 1;
    } while (cursor != null && cursor.isNotEmpty && pages < 50);
    return items;
  }

  Future<({List<TransactionItem> items, String? nextCursor})> _fetchPageResult(
    Map<String, String> categoryNames, {
    required int limit,
    String? cursor,
  }) async {
    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/transactions',
      queryParameters: {
        'limit': limit,
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      },
    );
    final data = response.data ?? const <String, dynamic>{};
    final items = (data['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map((json) => TransactionItem.fromJson(json, categoryNames: categoryNames))
        .toList();
    final next = data['nextCursor'] as String?;
    return (
      items: items,
      nextCursor: (next == null || next.isEmpty) ? null : next,
    );
  }

  Future<TransactionReviewPage> listNeedsReview({
    String? cursor,
    int limit = 50,
  }) async {
    final categoryNames = await _categories.nameLookup();
    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/transactions',
      queryParameters: {
        'needsReview': true,
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
      },
    );
    return TransactionReviewPage.fromJson(
      response.data!,
      categoryNames: categoryNames,
    );
  }

  Future<TransactionItem> get(String id) async {
    final categoryNames = await _categories.nameLookup();
    final response =
        await _client.get<Map<String, dynamic>>('/api/v1/transactions/$id');
    return TransactionItem.fromJson(response.data!, categoryNames: categoryNames);
  }

  Future<TransactionItem> create({
    required String merchant,
    required double amount,
    required DateTime transactionDate,
    String? categoryId,
  }) async {
    final categoryNames = await _categories.nameLookup();
    final response = await _client.post<Map<String, dynamic>>(
      '/api/v1/transactions',
      data: {
        'merchant': merchant,
        'amount': amount,
        'currency': AppPreferencesController.instance.currencyCode,
        'transactionDate':
            transactionDate.toIso8601String().split('T').first,
        'source': 'MANUAL',
        if (categoryId != null) 'categoryId': categoryId,
      },
    );
    final tx = response.data?['transaction'] as Map<String, dynamic>?;
    if (tx == null) {
      throw StateError('Transaction was not created');
    }
    return TransactionItem.fromJson(tx, categoryNames: categoryNames);
  }

  Future<TransactionItem> update(
    String id, {
    String? merchant,
    double? amount,
    DateTime? transactionDate,
    String? categoryId,
    bool recategorize = false,
  }) async {
    final categoryNames = await _categories.nameLookup();
    final response = await _client.put<Map<String, dynamic>>(
      '/api/v1/transactions/$id',
      data: {
        if (merchant != null) 'merchant': merchant,
        if (amount != null) 'amount': amount,
        if (transactionDate != null)
          'transactionDate':
              transactionDate.toIso8601String().split('T').first,
        if (categoryId != null) 'categoryId': categoryId,
        'recategorize': recategorize,
      },
    );
    return TransactionItem.fromJson(response.data!, categoryNames: categoryNames);
  }

  Future<TransactionItem> updateCategory(String id, String categoryId) async {
    final categoryNames = await _categories.nameLookup();
    final response = await _client.patch<Map<String, dynamic>>(
      '/api/v1/transactions/$id/category',
      data: {'categoryId': categoryId},
    );
    return TransactionItem.fromJson(response.data!, categoryNames: categoryNames);
  }

  Future<void> delete(String id) async {
    await _client.delete<void>('/api/v1/transactions/$id');
  }
}
