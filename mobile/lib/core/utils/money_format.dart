import 'package:intl/intl.dart';

import '../preferences/app_preferences_controller.dart';

String _currencySymbol() => AppPreferencesController.instance.currency.symbol;

NumberFormat _digitsFormatter({int decimalDigits = 2}) {
  if (decimalDigits == 0) {
    return NumberFormat('#,##0', 'en_US');
  }
  return NumberFormat('#,##0.00', 'en_US');
}

String _formatAbsAmount(double amount, {int decimalDigits = 2}) {
  return '${_currencySymbol()}${_digitsFormatter(decimalDigits: decimalDigits).format(amount.abs())}';
}

/// Formats a signed amount with a leading `+` / minus-sign (`−`, U+2212).
String formatSignedAmount(double amount) {
  final sign = amount < 0 ? '\u2212' : '+';
  return '$sign${_formatAbsAmount(amount)}';
}

/// Compact signed amount without decimals — dashboard summary pills.
String formatSignedAmountCompact(double amount) {
  final sign = amount < 0 ? '\u2212' : '+';
  return '$sign${_formatAbsAmount(amount, decimalDigits: 0)}';
}

/// Plain currency amount using the app currency setting.
String formatCurrency(double amount) {
  if (amount < 0) {
    return '\u2212${_formatAbsAmount(amount)}';
  }
  return _formatAbsAmount(amount);
}

/// Budget progress line using the app currency setting.
String formatBudgetProgress(double spent, double limit) {
  return '${_formatAbsAmount(spent, decimalDigits: 0)} / ${_formatAbsAmount(limit, decimalDigits: 0)}';
}

/// Whole-number currency for compact labels.
String formatCurrencyCompact(double amount) {
  if (amount < 0) {
    return '\u2212${_formatAbsAmount(amount, decimalDigits: 0)}';
  }
  return _formatAbsAmount(amount, decimalDigits: 0);
}

/// Over-budget callout, e.g. `$150 over budget`.
String formatOverBudget(double amount) {
  return '${formatCurrencyCompact(amount)} over budget';
}

/// Zero placeholder for amount inputs, e.g. `$0.00` or `€0.00`.
String currencyInputHint() {
  return _formatAbsAmount(0);
}
