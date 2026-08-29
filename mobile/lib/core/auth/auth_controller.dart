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
  WalletCaptureSyncResult? _pendingWalletSyncAnnouncement;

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

  WalletCaptureSyncResult? get pendingWalletSyncAnnouncement =>
      _pendingWalletSyncAnnouncement;

  void clearWalletSyncAnnouncement() {
    if (_pendingWalletSyncAnnouncement == null) return;
    _pendingWalletSyncAnnouncement = null;
    notifyListeners();
  }

  /// Bootstrap: load stored session, refresh tokens if possible.
  Future<void> initialize() async {
    if (_initialized) return;
    WalletCaptureBridge.ensureHandlerRegistered();
    WalletCaptureBridge.onNativeSyncCompleted = _stageWalletSyncAnnouncement;
    await _restorePersistedSession();
    await WalletCaptureBridge.reconcileNativeSessionTokens();

    final refresh = await TokenStorage.instance.refreshToken;

    if (refresh != null && refresh.isNotEmpty) {
      try {
        final tokens = await _authRepository.refresh(refresh);
        await _authRepository.persistTokens(tokens);
        _isAuthenticated = true;
        _email = tokens.email;
        _displayName = tokens.displayName ?? tokens.email?.split('@').first;
        _syncApiBaseUrls();
        await _finishWalletCaptureBootstrap(
          authToken: tokens.accessToken,
          refreshToken: tokens.refreshToken,
        );
      } catch (_) {
        await TokenStorage.instance.clear();
        _isAuthenticated = false;
        _deploymentMode = null;
        _serverUrl = null;
      }
    }

    _initialized = true;
    notifyListeners();
  }

  /// Call before cloud auth API requests so [ApiConfig] targets Sprout Cloud.
  void prepareForCloudAuth() {
    _deploymentMode = DeploymentMode.cloud;
    _serverUrl = null;
    _syncApiBaseUrls();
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
    _syncApiBaseUrls();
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
    await TokenStorage.instance.saveSession(
      deploymentMode: mode.name,
      serverUrl: mode == DeploymentMode.selfHost ? _serverUrl : null,
    );
    _deploymentMode = mode;
    _email = tokens.email;
    _displayName = tokens.displayName ?? tokens.email?.split('@').first;
    _isAuthenticated = true;
    _showSetupBanner = false;
    _syncApiBaseUrls();
    await _finishWalletCaptureBootstrap(
      authToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    notifyListeners();
  }

  Future<void> _restorePersistedSession() async {
    final storedUrl = await TokenStorage.instance.serverUrl;
    final storedMode = await TokenStorage.instance.deploymentMode;
    if (storedUrl != null && storedUrl.isNotEmpty) {
      _serverUrl = storedUrl;
    }
    switch (storedMode) {
      case 'cloud':
        _deploymentMode = DeploymentMode.cloud;
      case 'selfHost':
        _deploymentMode = DeploymentMode.selfHost;
      default:
        break;
    }
    _syncApiBaseUrls();
  }

  void _syncApiBaseUrls() {
    _authRepository.refreshBaseUrl();
    SproutApiClient.instance.refreshBaseUrl();
  }

  Future<void> _applyWalletCaptureCredentials({
    String? authToken,
    String? refreshToken,
  }) async {
    try {
      final token = authToken ?? await TokenStorage.instance.accessToken;
      final refresh = refreshToken ?? await TokenStorage.instance.refreshToken;
      await syncWalletCaptureCredentials(
        isAuthenticated: _isAuthenticated,
        isSelfHost: isSelfHost,
        serverUrl: _serverUrl,
        authToken: token,
        refreshToken: refresh,
      );
    } catch (_) {
      // Wallet capture is iOS-only; auth must not fail if the bridge is unavailable.
    }
  }

  Future<void> _finishWalletCaptureBootstrap({
    String? authToken,
    String? refreshToken,
  }) async {
    await _applyWalletCaptureCredentials(
      authToken: authToken,
      refreshToken: refreshToken,
    );
    if (!_isAuthenticated) return;

    await WalletCaptureBridge.markFlutterSessionReady();
    final result = await drainWalletCaptureQueue(isAuthenticated: true);
    _stageWalletSyncAnnouncement(result);
  }

  void _stageWalletSyncAnnouncement(WalletCaptureSyncResult? result) {
    if (result == null || result.status != WalletCaptureSyncStatus.synced) {
      return;
    }
    final uploaded = result.created + result.duplicates;
    if (uploaded == 0) return;
    _pendingWalletSyncAnnouncement = result;
    notifyListeners();
  }

  /// Pull native-rotated tokens into Dart, refresh the session, and drain captures.
  Future<void> reconcileWalletCaptureSession() async {
    await WalletCaptureBridge.reconcileNativeSessionTokens();
    if (_isAuthenticated) {
      await _refreshSessionSilently();
    }
    await _applyWalletCaptureCredentials();
    if (!_isAuthenticated) return;
    final result = await drainWalletCaptureQueue(isAuthenticated: true);
    _stageWalletSyncAnnouncement(result);
  }

  Future<void> _refreshSessionSilently() async {
    final refresh = await TokenStorage.instance.refreshToken;
    if (refresh == null || refresh.isEmpty) return;
    try {
      final tokens = await _authRepository.refresh(refresh);
      await _authRepository.persistTokens(tokens);
      _email = tokens.email ?? _email;
      _displayName =
          tokens.displayName ?? tokens.email?.split('@').first ?? _displayName;
      await _applyWalletCaptureCredentials(
        authToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
    } catch (_) {
      await signOut();
    }
  }

  /// Push the latest session tokens to native wallet capture (Shortcuts / App Intents).
  Future<void> syncWalletCaptureSession() => _applyWalletCaptureCredentials();
}
