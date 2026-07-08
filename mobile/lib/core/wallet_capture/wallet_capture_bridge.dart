import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';

import '../auth/token_storage.dart';

/// Native iOS wallet capture bridge — App Intent queue, sync, and credentials.
abstract final class WalletCaptureBridge {
  static const _channel = MethodChannel('com.sprout.budget/wallet_capture');

  static const cloudApiBaseUrl = 'https://api.sprout.budget';

  static var _handlerRegistered = false;
  static void Function(WalletCaptureSyncResult result)? onNativeSyncCompleted;

  /// Wallet capture is implemented on iOS only (Shortcuts / App Intents).
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static void ensureHandlerRegistered() {
    if (_handlerRegistered || !isSupported) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onTokensRefreshed':
          await _applyNativeTokens(call.arguments);
        case 'onSyncCompleted':
          final args = call.arguments;
          if (args is Map<Object?, Object?>) {
            onNativeSyncCompleted?.call(WalletCaptureSyncResult.fromMap(args));
          }
      }
    });
  }

  static Future<void> configure({
    required String baseUrl,
    String? authToken,
    String? refreshToken,
  }) async {
    if (!isSupported) return;
    ensureHandlerRegistered();
    await _channel.invokeMethod<void>('configure', {
      'baseUrl': baseUrl,
      'authToken': authToken,
      'refreshToken': refreshToken,
    });
  }

  static Future<void> clearCredentials() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('clearCredentials');
  }

  /// Adopt tokens rotated by native wallet capture so Dart does not reuse a revoked refresh token.
  static Future<bool> reconcileNativeSessionTokens() async {
    if (!isSupported) return false;
    ensureHandlerRegistered();
    final result =
        await _channel.invokeMethod<Map<Object?, Object?>>('getSessionTokens');
    if (result == null) return false;
    return _applyNativeTokens(result);
  }

  static Future<int> getPendingCount() async {
    if (!isSupported) return 0;
    final count = await _channel.invokeMethod<int>('getPendingCount');
    return count ?? 0;
  }

  static Future<WalletCaptureSyncResult> syncNow() async {
    if (!isSupported) {
      return const WalletCaptureSyncResult(status: WalletCaptureSyncStatus.notConfigured);
    }
    final result =
        await _channel.invokeMethod<Map<Object?, Object?>>('syncNow');
    if (result == null) {
      return const WalletCaptureSyncResult(status: WalletCaptureSyncStatus.failed);
    }
    return WalletCaptureSyncResult.fromMap(result);
  }

  static Future<bool> isConfigured() async {
    if (!isSupported) return false;
    final configured = await _channel.invokeMethod<bool>('isConfigured');
    return configured ?? false;
  }

  static Future<void> openShortcutsApp() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('openShortcutsApp');
  }

  /// Lets native queue drain run only after Dart has adopted the current session tokens.
  static Future<void> markFlutterSessionReady() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('markFlutterSessionReady');
  }

  static Future<bool> _applyNativeTokens(Object? arguments) async {
    if (arguments is! Map) return false;

    final access = arguments['accessToken'] as String?;
    final refresh = arguments['refreshToken'] as String?;
    if (access == null ||
        refresh == null ||
        access.isEmpty ||
        refresh.isEmpty) {
      return false;
    }

    final currentAccess = await TokenStorage.instance.accessToken;
    final currentRefresh = await TokenStorage.instance.refreshToken;
    if (currentAccess == access && currentRefresh == refresh) {
      return false;
    }

    await TokenStorage.instance.saveTokens(
      accessToken: access,
      refreshToken: refresh,
    );
    return true;
  }
}

enum WalletCaptureSyncStatus {
  nothingToSync,
  synced,
  failed,
  offline,
  notConfigured,
}

class WalletCaptureSyncResult {
  const WalletCaptureSyncResult({
    required this.status,
    this.created = 0,
    this.duplicates = 0,
    this.skipped = 0,
    this.message,
  });

  factory WalletCaptureSyncResult.fromMap(Map<Object?, Object?> map) {
    final statusRaw = map['status'] as String? ?? 'failed';
    final status = switch (statusRaw) {
      'nothing_to_sync' => WalletCaptureSyncStatus.nothingToSync,
      'synced' => WalletCaptureSyncStatus.synced,
      'offline' => WalletCaptureSyncStatus.offline,
      'not_configured' => WalletCaptureSyncStatus.notConfigured,
      _ => WalletCaptureSyncStatus.failed,
    };
    return WalletCaptureSyncResult(
      status: status,
      created: map['created'] as int? ?? 0,
      duplicates: map['duplicates'] as int? ?? 0,
      skipped: map['skipped'] as int? ?? 0,
      message: map['message'] as String?,
    );
  }

  final WalletCaptureSyncStatus status;
  final int created;
  final int duplicates;
  final int skipped;
  final String? message;
}

/// Keeps native wallet capture credentials aligned with the Flutter session.
Future<void> syncWalletCaptureCredentials({
  required bool isAuthenticated,
  required bool isSelfHost,
  String? serverUrl,
  String? authToken,
  String? refreshToken,
}) async {
  if (!WalletCaptureBridge.isSupported) return;

  if (!isAuthenticated) {
    await WalletCaptureBridge.clearCredentials();
    return;
  }

  final baseUrl = isSelfHost ? serverUrl : WalletCaptureBridge.cloudApiBaseUrl;
  if (baseUrl == null || baseUrl.trim().isEmpty) {
    return;
  }

  final access = authToken ?? await TokenStorage.instance.accessToken;
  final refresh = refreshToken ?? await TokenStorage.instance.refreshToken;

  await WalletCaptureBridge.configure(
    baseUrl: baseUrl,
    authToken: access,
    refreshToken: refresh,
  );
}

/// Push credentials to native, then drain the offline queue when authenticated.
Future<WalletCaptureSyncResult?> drainWalletCaptureQueue({
  required bool isAuthenticated,
}) async {
  if (!WalletCaptureBridge.isSupported || !isAuthenticated) return null;
  return WalletCaptureBridge.syncNow();
}
