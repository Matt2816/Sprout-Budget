import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';

/// Native iOS wallet capture bridge — App Intent queue, sync, and credentials.
abstract final class WalletCaptureBridge {
  static const _channel = MethodChannel('com.sprout.budget/wallet_capture');

  static const cloudApiBaseUrl = 'https://api.sprout.budget';

  /// Wallet capture is implemented on iOS only (Shortcuts / App Intents).
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static Future<void> configure({
    required String baseUrl,
    String? authToken,
  }) async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('configure', {
      'baseUrl': baseUrl,
      'authToken': authToken,
    });
  }

  static Future<void> clearCredentials() async {
    if (!isSupported) return;
    await _channel.invokeMethod<void>('clearCredentials');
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

  await WalletCaptureBridge.configure(
    baseUrl: baseUrl,
    authToken: authToken,
  );
}
