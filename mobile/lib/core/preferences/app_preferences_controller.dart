import 'package:flutter/foundation.dart';

import 'preferences_storage.dart';
import 'supported_currencies.dart';

/// App-wide user preferences — currency, etc.
class AppPreferencesController extends ChangeNotifier {
  AppPreferencesController._();

  static final AppPreferencesController instance = AppPreferencesController._();

  static const defaultCurrencyCode = SupportedCurrencies.defaultCode;

  var _initialized = false;
  String _currencyCode = defaultCurrencyCode;

  bool get isInitialized => _initialized;

  String get currencyCode => _currencyCode;

  SupportedCurrency get currency =>
      SupportedCurrencies.find(_currencyCode) ??
      SupportedCurrencies.find(defaultCurrencyCode)!;

  String get currencyLabel => currency.label;

  String get currencySymbol => currency.symbol;

  Future<void> initialize() async {
    if (_initialized) return;
    final stored = await PreferencesStorage.instance.readCurrencyCode();
    if (stored != null &&
        stored.isNotEmpty &&
        SupportedCurrencies.isSupported(stored)) {
      _currencyCode = stored.trim().toUpperCase();
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> setCurrencyCode(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty ||
        !SupportedCurrencies.isSupported(normalized) ||
        normalized == _currencyCode) {
      return;
    }
    _currencyCode = normalized;
    await PreferencesStorage.instance.writeCurrencyCode(normalized);
    notifyListeners();
  }
}
