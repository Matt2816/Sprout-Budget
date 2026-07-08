import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists non-auth app preferences in platform secure storage.
class PreferencesStorage {
  PreferencesStorage._();

  static final PreferencesStorage instance = PreferencesStorage._();

  static const _storage = FlutterSecureStorage();
  static const _currencyKey = 'sprout_currency_code';

  Future<String?> readCurrencyCode() => _storage.read(key: _currencyKey);

  Future<void> writeCurrencyCode(String code) =>
      _storage.write(key: _currencyKey, value: code);
}
