import 'package:flutter/foundation.dart' show kIsWeb;

import '../auth/auth_controller.dart';
import '../wallet_capture/wallet_capture_bridge.dart';

/// Resolves the Sprout Finance API base URL from the current auth session.
abstract final class ApiConfig {
  /// Safe default for Dio construction — does not touch [AuthController].
  static const defaultBaseUrl = 'http://localhost:8080';

  static String get baseUrl {
    final auth = AuthController.instance;
    if (auth.isSelfHost && auth.serverUrl != null && auth.serverUrl!.isNotEmpty) {
      return _normalize(auth.serverUrl!);
    }
    if (auth.isCloud) {
      return WalletCaptureBridge.cloudApiBaseUrl;
    }
    return defaultBaseUrl;
  }

  static String _normalize(String url) {
    final trimmed = url.replaceAll(RegExp(r'/+$'), '');
    if (!kIsWeb) {
      return trimmed;
    }
    // Same-origin reverse proxy (production): web app and /api share one hostname.
    final pageOrigin = Uri.base.origin;
    if (trimmed == pageOrigin) {
      return pageOrigin;
    }
    try {
      final server = Uri.parse(trimmed);
      final page = Uri.parse(pageOrigin);
      if (server.scheme == page.scheme && server.host == page.host && server.port == page.port) {
        return pageOrigin;
      }
    } catch (_) {}
    return trimmed;
  }
}
