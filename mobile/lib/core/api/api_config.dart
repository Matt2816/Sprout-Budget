import '../auth/auth_controller.dart';
import '../wallet_capture/wallet_capture_bridge.dart';

/// Resolves the Sprout Finance API base URL from the current auth session.
abstract final class ApiConfig {
  static String get baseUrl {
    final auth = AuthController.instance;
    if (auth.isSelfHost && auth.serverUrl != null && auth.serverUrl!.isNotEmpty) {
      return auth.serverUrl!.replaceAll(RegExp(r'/+$'), '');
    }
    if (auth.isCloud) {
      return WalletCaptureBridge.cloudApiBaseUrl;
    }
    // Local dev fallback when authenticated without explicit server URL.
    return 'http://localhost:8080';
  }
}
