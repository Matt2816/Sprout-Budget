import 'transaction_item.dart';

/// Paginated response from `GET /api/v1/transactions?needsReview=true`.
class TransactionReviewPage {
  const TransactionReviewPage({
    required this.items,
    required this.nextCursor,
    required this.totalCount,
  });

  final List<TransactionItem> items;
  final String? nextCursor;
  final int totalCount;

  factory TransactionReviewPage.fromJson(
    Map<String, dynamic> json, {
    Map<String, String>? categoryNames,
  }) {
    final items = (json['items'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .map((item) => TransactionItem.fromJson(item, categoryNames: categoryNames))
        .toList();
    final rawCursor = json['nextCursor'] as String?;
    final nextCursor =
        rawCursor == null || rawCursor.isEmpty ? null : rawCursor;
    final totalCount = (json['totalCount'] as num?)?.toInt() ?? items.length;
    return TransactionReviewPage(
      items: items,
      nextCursor: nextCursor,
      totalCount: totalCount,
    );
  }
}
