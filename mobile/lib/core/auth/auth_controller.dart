import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../api/sprout_api_client.dart';
import '../wallet_capture/wallet_capture_bridge.dart';
import 'auth_config.dart';
import 'auth_repository.dart';
import 'token_storage.dart';

/// How the user chose to run Sprout — cloud-hosted or self-hosted server.
enum DeploymentMode { cloud, selfHost }

/// Session state backed by the real auth API.
class AuthController extends ChangeNotifier {
  AuthController._();

  static final AuthController instance = AuthController._();

  static const welcomePath = '/welcome';

  final AuthRepository _authRepository = AuthRepository();

  bool _isAuthenticated = false;
  bool _initialized = false;
  DeploymentMode? _deploymentMode;
  String? _email;
  String? _displayName;
  String? _serverUrl;
  AuthConfig? _authConfig;
  bool _showSetupBanner = false;

  bool get isAuthenticated => _isAuthenticated;

  bool get isInitialized => _initialized;

  DeploymentMode? get deploymentMode => _deploymentMode;

  String? get email => _email;

  String? get displayName => _displayName;

  String? get serverUrl => _serverUrl;

  AuthConfig? get authConfig => _authConfig;

  bool get showSetupBanner => _showSetupBanner;

  bool get isCloud => _deploymentMode == DeploymentMode.cloud;

  bool get isSelfHost => _deploymentMode == DeploymentMode.selfHost;

  bool get authEnforced => _authConfig?.enforce ?? false;

  /// Bootstrap: load stored tokens, refresh if possible, fetch auth config.
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final refresh = await TokenStorage.instance.refreshToken;
      if (refresh != null && refresh.isNotEmpty) {
        final tokens = await _authRepository.refresh(refresh);
        await _authRepository.persistTokens(tokens);
        _isAuthenticated = true;
        _email = tokens.email;
        _displayName = tokens.displayName;
      }
    } catch (_) {
      await TokenStorage.instance.clear();
    }
    _initialized = true;
    notifyListeners();
  }

  Future<AuthConfig> loadAuthConfig({String? serverUrl}) async {
    if (serverUrl != null) {
      _serverUrl = serverUrl;
    }
    _authConfig = await _authRepository.fetchConfig();
    _showSetupBanner = _authConfig!.available
        && !_authConfig!.enforce
        && (_authConfig!.setupRequired || !_isAuthenticated);
    notifyListeners();
    return _authConfig!;
  }

  void dismissSetupBanner() {
    _showSetupBanner = false;
    notifyListeners();
  }

  Future<bool> signUpCloud({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (email.trim().isEmpty || password.length < (_authConfig?.minPasswordLength ?? 10)) {
      return false;
    }
    try {
      final tokens = await _authRepository.register(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _applyTokens(tokens, DeploymentMode.cloud);
      return true;
    } on DioException {
      return false;
    }
  }

  Future<bool> signInCloud({
    required String email,
    required String password,
  }) async {
    return _signIn(email: email, password: password, mode: DeploymentMode.cloud);
  }

  Future<bool> testSelfHostConnection(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;

    _serverUrl = trimmed.startsWith('http') ? trimmed : 'https://$trimmed';
    _deploymentMode = DeploymentMode.selfHost;
    _authRepository.refreshBaseUrl();
    SproutApiClient.instance.refreshBaseUrl();
    try {
      final config = await loadAuthConfig();
      return config.available;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateSelfHost({
    required String email,
    required String password,
    String? setupToken,
  }) async {
    if (_serverUrl == null) return false;
    try {
      final tokens = await _authRepository.register(
        email: email,
        password: password,
        setupToken: setupToken,
      );
      await _applyTokens(tokens, DeploymentMode.selfHost);
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && setupToken == null) {
        return _signIn(email: email, password: password, mode: DeploymentMode.selfHost);
      }
      return false;
    }
  }

  Future<bool> _signIn({
    required String email,
    required String password,
    required DeploymentMode mode,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) return false;
    try {
      final tokens = await _authRepository.login(email: email, password: password);
      await _applyTokens(tokens, mode);
      return true;
    } on DioException {
      return false;
    }
  }

  Future<void> signOut() async {
    final refresh = await TokenStorage.instance.refreshToken;
    try {
      await _authRepository.logout(refresh);
    } catch (_) {}
    await TokenStorage.instance.clear();
    _isAuthenticated = false;
    _deploymentMode = null;
    _email = null;
    _displayName = null;
    _serverUrl = null;
    unawaited(_applyWalletCaptureCredentials());
    notifyListeners();
  }

  Future<String?> getAccessToken() => TokenStorage.instance.accessToken;

  Future<void> _applyTokens(AuthTokenResponse tokens, DeploymentMode mode) async {
    await _authRepository.persistTokens(tokens);
    _deploymentMode = mode;
    _email = tokens.email;
    _displayName = tokens.displayName ?? tokens.email?.split('@').first;
    _isAuthenticated = true;
    _showSetupBanner = false;
    await _applyWalletCaptureCredentials(authToken: tokens.accessToken);
    notifyListeners();
  }

  Future<void> _applyWalletCaptureCredentials({String? authToken}) async {
    try {
      final token = authToken ?? await TokenStorage.instance.accessToken;
      await syncWalletCaptureCredentials(
        isAuthenticated: _isAuthenticated,
        isSelfHost: isSelfHost,
        serverUrl: _serverUrl,
        authToken: token,
      );
    } catch (_) {
      // Wallet capture is iOS-only; auth must not fail if the bridge is unavailable.
    }
  }
}
