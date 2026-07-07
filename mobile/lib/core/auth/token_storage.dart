import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists auth tokens and session metadata in platform secure storage.
class TokenStorage {
  TokenStorage._();

  static final TokenStorage instance = TokenStorage._();

  static const _storage = FlutterSecureStorage();
  static const _accessKey = 'sprout_access_token';
  static const _refreshKey = 'sprout_refresh_token';
  static const _serverUrlKey = 'sprout_server_url';
  static const _deploymentModeKey = 'sprout_deployment_mode';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  Future<void> saveSession({
    required String deploymentMode,
    String? serverUrl,
  }) async {
    await _storage.write(key: _deploymentModeKey, value: deploymentMode);
    if (deploymentMode == 'selfHost' && serverUrl != null && serverUrl.isNotEmpty) {
      await _storage.write(key: _serverUrlKey, value: serverUrl);
    } else {
      await _storage.delete(key: _serverUrlKey);
    }
  }

  Future<String?> get accessToken => _storage.read(key: _accessKey);

  Future<String?> get refreshToken => _storage.read(key: _refreshKey);

  Future<String?> get serverUrl => _storage.read(key: _serverUrlKey);

  Future<String?> get deploymentMode => _storage.read(key: _deploymentModeKey);

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _serverUrlKey);
    await _storage.delete(key: _deploymentModeKey);
  }
}
