import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/preferences/app_preferences_controller.dart';
import 'package:sprout_mobile/core/utils/money_format.dart';

void main() {
  setUp(() async {
    await AppPreferencesController.instance.setCurrencyCode('CAD');
  });

  test('formatCurrency uses symbol not ISO code', () {
    expect(formatCurrency(5739.49), r'$5,739.49');
  });

  test('formatSignedAmount prefixes sign before symbol', () {
    expect(formatSignedAmount(333), r'+$333.00');
    expect(formatSignedAmount(-123.45), r'−$123.45');
  });

  test('formatSignedAmountCompact omits decimals', () {
    expect(formatSignedAmountCompact(4399), r'+$4,399');
  });

  test('formatBudgetProgress uses symbols for both values', () {
    expect(formatBudgetProgress(74, 198), r'$74 / $198');
  });

  test('currencyInputHint shows symbol zero placeholder', () {
    expect(currencyInputHint(), r'$0.00');
  });

  test('formatCurrency does not prefix ISO code', () {
    expect(formatCurrency(100), isNot(contains('CAD')));
    expect(formatCurrency(100), r'$100.00');
  });

  test('SupportedCurrency exposes display symbol', () {
    expect(
      AppPreferencesController.instance.currency.symbol,
      r'$',
    );
  });
}
