/// Parses monetary amounts from API JSON (`num` or decimal `String`).
double parseMoneyAmount(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return 0;
    return double.tryParse(trimmed) ?? 0;
  }
  return 0;
}

/// Serializes a monetary amount for create/update API payloads.
String formatMoneyAmountForApi(double amount) => amount.toStringAsFixed(2);
