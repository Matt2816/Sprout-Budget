/// ISO 4217 currencies available in Settings → Currency.
class SupportedCurrency {
  const SupportedCurrency({
    required this.code,
    required this.name,
    required this.symbol,
  });

  final String code;
  final String name;
  final String symbol;

  String get label => '$symbol $name';
}

abstract final class SupportedCurrencies {
  static const defaultCode = 'CAD';

  static const List<SupportedCurrency> all = [
    SupportedCurrency(code: 'USD', name: 'US Dollar', symbol: r'$'),
    SupportedCurrency(code: 'EUR', name: 'Euro', symbol: '€'),
    SupportedCurrency(code: 'GBP', name: 'British Pound', symbol: '£'),
    SupportedCurrency(code: 'CAD', name: 'Canadian Dollar', symbol: r'$'),
    SupportedCurrency(code: 'AUD', name: 'Australian Dollar', symbol: r'$'),
    SupportedCurrency(code: 'NZD', name: 'New Zealand Dollar', symbol: r'$'),
    SupportedCurrency(code: 'CHF', name: 'Swiss Franc', symbol: 'Fr.'),
    SupportedCurrency(code: 'JPY', name: 'Japanese Yen', symbol: '¥'),
    SupportedCurrency(code: 'CNY', name: 'Chinese Yuan', symbol: '¥'),
    SupportedCurrency(code: 'INR', name: 'Indian Rupee', symbol: '₹'),
    SupportedCurrency(code: 'MXN', name: 'Mexican Peso', symbol: r'$'),
    SupportedCurrency(code: 'BRL', name: 'Brazilian Real', symbol: r'R$'),
    SupportedCurrency(code: 'SEK', name: 'Swedish Krona', symbol: 'kr'),
    SupportedCurrency(code: 'NOK', name: 'Norwegian Krone', symbol: 'kr'),
    SupportedCurrency(code: 'DKK', name: 'Danish Krone', symbol: 'kr'),
    SupportedCurrency(code: 'SGD', name: 'Singapore Dollar', symbol: r'S$'),
    SupportedCurrency(code: 'HKD', name: 'Hong Kong Dollar', symbol: r'HK$'),
    SupportedCurrency(code: 'KRW', name: 'South Korean Won', symbol: '₩'),
    SupportedCurrency(code: 'ZAR', name: 'South African Rand', symbol: 'R'),
    SupportedCurrency(code: 'PLN', name: 'Polish Złoty', symbol: 'zł'),
  ];

  static SupportedCurrency? find(String code) {
    final normalized = code.trim().toUpperCase();
    for (final currency in all) {
      if (currency.code == normalized) return currency;
    }
    return null;
  }

  static bool isSupported(String code) => find(code) != null;
}
