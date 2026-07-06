import Flutter
import UIKit

public final class WalletCaptureBridgePlugin: NSObject, FlutterPlugin {
    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "com.sprout.budget/wallet_capture",
            binaryMessenger: registrar.messenger()
        )
        let instance = WalletCaptureBridgePlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "configure":
            guard let args = call.arguments as? [String: Any],
                  let baseUrl = args["baseUrl"] as? String else {
                result(FlutterError(code: "invalid_args", message: "baseUrl is required", details: nil))
                return
            }
            let authToken = args["authToken"] as? String
            WalletCaptureConfig.configure(baseUrl: baseUrl, authToken: authToken)
            Task {
                _ = await WalletCaptureSyncService.shared.syncPending()
            }
            result(nil)

        case "clearCredentials":
            WalletCaptureConfig.clearCredentials()
            result(nil)

        case "getPendingCount":
            result(WalletCaptureQueueStore.shared.pendingCount())

        case "syncNow":
            Task {
                let syncResult = await WalletCaptureSyncService.shared.syncPending()
                result(Self.encodeSyncResult(syncResult))
            }

        case "isConfigured":
            result(WalletCaptureConfig.isConfigured)

        case "openShortcutsApp":
            if let url = URL(string: "shortcuts://") {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private static func encodeSyncResult(_ syncResult: WalletCaptureSyncResult) -> [String: Any] {
        switch syncResult {
        case .nothingToSync:
            return ["status": "nothing_to_sync"]
        case .synced(let created, let duplicates, let skipped):
            return [
                "status": "synced",
                "created": created,
                "duplicates": duplicates,
                "skipped": skipped,
            ]
        case .failed(let message):
            return ["status": "failed", "message": message]
        case .offline:
            return ["status": "offline"]
        case .notConfigured:
            return ["status": "not_configured"]
        }
    }
}
