import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/features/transactions/models/transaction_review_page.dart';

void main() {
  group('TransactionReviewPage', () {
    test('fromJson parses items, cursor, and totalCount', () {
      final page = TransactionReviewPage.fromJson({
        'items': [
          {
            'id': 'tx-1',
            'amount': -6.6,
            'currency': 'CAD',
            'rawMerchant': 'Tim Hortons',
            'transactionDate': '2026-06-12',
            'source': 'IMPORT',
            'needsCategoryRule': true,
          },
        ],
        'nextCursor': '2026-06-12|tx-1',
        'totalCount': 20,
      });

      expect(page.items, hasLength(1));
      expect(page.items.first.name, 'Tim Hortons');
      expect(page.items.first.needsReview, isTrue);
      expect(page.nextCursor, '2026-06-12|tx-1');
      expect(page.totalCount, 20);
    });

    test('fromJson treats empty nextCursor as null', () {
      final page = TransactionReviewPage.fromJson({
        'items': [],
        'nextCursor': '',
        'totalCount': 0,
      });

      expect(page.nextCursor, isNull);
      expect(page.totalCount, 0);
    });

    test('fromJson falls back totalCount to item length', () {
      final page = TransactionReviewPage.fromJson({
        'items': [
          {
            'id': 'tx-2',
            'amount': -2,
            'currency': 'CAD',
            'rawMerchant': 'City Bus',
            'transactionDate': '2026-06-10',
            'source': 'IMPORT',
            'needsCategoryRule': true,
          },
        ],
        'nextCursor': '',
      });

      expect(page.totalCount, 1);
    });
  });
}
