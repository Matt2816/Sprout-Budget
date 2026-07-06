import 'package:intl/intl.dart';

/// Formats a signed dollar amount the way the Sprout design system does:
/// a leading `+` / minus-sign (`−`, U+2212 — not a hyphen) and two decimal
/// places, e.g. `+$3,200.00` / `−$1,450.00`.
String formatSignedAmount(double amount) {
  final formatter = NumberFormat('#,##0.00', 'en_US');
  final sign = amount < 0 ? '\u2212' : '+';
  return '$sign\$${formatter.format(amount.abs())}';
}

/// Compact signed amount without decimals — dashboard summary pills.
String formatSignedAmountCompact(double amount) {
  final formatter = NumberFormat('#,##0', 'en_US');
  final sign = amount < 0 ? '\u2212' : '+';
  return '$sign\$${formatter.format(amount.abs())}';
}

/// Plain currency, e.g. `$4,812.36`.
String formatCurrency(double amount) {
  final formatter = NumberFormat('#,##0.00', 'en_US');
  return '\$${formatter.format(amount)}';
}

/// Budget progress line, e.g. `$1,450 / $1,500`.
String formatBudgetProgress(double spent, double limit) {
  final formatter = NumberFormat('#,##0', 'en_US');
  return '\$${formatter.format(spent)} / \$${formatter.format(limit)}';
}
