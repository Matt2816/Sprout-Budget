import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/utils/money_amount.dart';

void main() {
  group('parseMoneyAmount', () {
    test('parses num and string amounts', () {
      expect(parseMoneyAmount(12.5), 12.5);
      expect(parseMoneyAmount(3), 3);
      expect(parseMoneyAmount('19.99'), 19.99);
      expect(parseMoneyAmount('-4.50'), -4.5);
    });

    test('treats null and blank as zero', () {
      expect(parseMoneyAmount(null), 0);
      expect(parseMoneyAmount(''), 0);
      expect(parseMoneyAmount('  '), 0);
      expect(parseMoneyAmount('nope'), 0);
    });
  });

  test('formatMoneyAmountForApi emits fixed decimal strings', () {
    expect(formatMoneyAmountForApi(12.5), '12.50');
    expect(formatMoneyAmountForApi(-4), '-4.00');
  });
}
