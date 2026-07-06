import 'dart:async';

import 'package:flutter/material.dart';

import '../wallet_capture/wallet_capture_bridge.dart';

/// How the user chose to run Sprout — cloud-hosted or self-hosted server.
enum DeploymentMode { cloud, selfHost }

/// Mock session state until the auth API is wired (Phase 1 sprint 1.4).
///
/// [GoRouter] listens via [refreshListenable] and redirects unauthenticated
/// users to [welcomePath].
class AuthController extends ChangeNotifier {
  AuthController._();

  static final AuthController instance = AuthController._();

  static const welcomePath = '/welcome';

  bool _isAuthenticated = false;
  DeploymentMode? _deploymentMode;
  String? _email;
  String? _displayName;
  String? _serverUrl;

  bool get isAuthenticated => _isAuthenticated;

  DeploymentMode? get deploymentMode => _deploymentMode;

  String? get email => _email;

  String? get displayName => _displayName;

  String? get serverUrl => _serverUrl;

  bool get isCloud => _deploymentMode == DeploymentMode.cloud;

  bool get isSelfHost => _deploymentMode == DeploymentMode.selfHost;

  /// Completes cloud signup — mock always succeeds with valid-looking input.
  Future<bool> signUpCloud({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (email.trim().isEmpty || password.length < 8) return false;

    await Future<void>.delayed(const Duration(milliseconds: 400));

    _deploymentMode = DeploymentMode.cloud;
    _email = email.trim();
    _displayName = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : _email!.split('@').first;
    _serverUrl = null;
    _isAuthenticated = true;
    await _applyWalletCaptureCredentials();
    notifyListeners();
    return true;
  }

  /// Completes cloud sign-in — mock accepts any non-empty credentials.
  Future<bool> signInCloud({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) return false;

    await Future<void>.delayed(const Duration(milliseconds: 400));

    _deploymentMode = DeploymentMode.cloud;
    _email = email.trim();
    _displayName = _email!.split('@').first;
    _serverUrl = null;
    _isAuthenticated = true;
    await _applyWalletCaptureCredentials();
    notifyListeners();
    return true;
  }

  /// Tests and stores a self-host server URL — mock succeeds for any https URL.
  Future<bool> testSelfHostConnection(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;

    await Future<void>.delayed(const Duration(milliseconds: 500));
    _serverUrl = trimmed.startsWith('http') ? trimmed : 'https://$trimmed';
    notifyListeners();
    return true;
  }

  /// Registers or signs in against the configured self-host server.
  Future<bool> authenticateSelfHost({
    required String email,
    required String password,
  }) async {
    if (_serverUrl == null || email.trim().isEmpty || password.isEmpty) {
      return false;
    }

    await Future<void>.delayed(const Duration(milliseconds: 400));

    _deploymentMode = DeploymentMode.selfHost;
    _email = email.trim();
    _displayName = _email!.split('@').first;
    _isAuthenticated = true;
    await _applyWalletCaptureCredentials();
    notifyListeners();
    return true;
  }

  void signOut() {
    _isAuthenticated = false;
    _deploymentMode = null;
    _email = null;
    _displayName = null;
    _serverUrl = null;
    unawaited(_applyWalletCaptureCredentials());
    notifyListeners();
  }

  Future<void> _applyWalletCaptureCredentials() async {
    await syncWalletCaptureCredentials(
      isAuthenticated: _isAuthenticated,
      isSelfHost: isSelfHost,
      serverUrl: _serverUrl,
    );
  }
}
