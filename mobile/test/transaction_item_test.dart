import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/features/transactions/models/transaction_item.dart';

void main() {
  group('TransactionItem.displayName', () {
    test('prefers normalizedMerchant over messy description', () {
      expect(
        TransactionItem.displayName(
          normalizedMerchant: 'CHIPOTLE',
          rawMerchant: 'CHIPOTLE 3861           TORONTO',
          description: 'CHIPOTLE 3861           TORONTO',
        ),
        'Chipotle',
      );
    });

    test('title-cases multi-word normalized merchants', () {
      expect(
        TransactionItem.displayName(normalizedMerchant: 'TIM HORTONS'),
        'Tim Hortons',
      );
      expect(
        TransactionItem.displayName(normalizedMerchant: 'freedom mobile'),
        'Freedom Mobile',
      );
    });

    test('falls back to rawMerchant then description', () {
      expect(
        TransactionItem.displayName(
          rawMerchant: 'Local Cafe',
          description: 'ignored when raw present',
        ),
        'Local Cafe',
      );
      expect(
        TransactionItem.displayName(description: 'Manual note'),
        'Manual note',
      );
    });

    test('preserves mixed-case raw names', () {
      expect(
        TransactionItem.displayName(rawMerchant: 'Condo Insurance'),
        'Condo Insurance',
      );
    });
  });

  group('TransactionItem.fromJson', () {
    test('uses normalizedMerchant for list name', () {
      final item = TransactionItem.fromJson({
        'id': 'tx-1',
        'amount': '-14.58',
        'currency': 'CAD',
        'description': 'CHIPOTLE 3861           TORONTO',
        'rawMerchant': 'CHIPOTLE 3861           TORONTO',
        'normalizedMerchant': 'CHIPOTLE',
        'transactionDate': '2026-08-29',
        'source': 'IMPORT',
        'needsCategoryRule': false,
        'categoryId': 'cat-1',
      });

      expect(item.name, 'Chipotle');
    });
  });
}
