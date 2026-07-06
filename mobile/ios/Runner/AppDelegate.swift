import AppIntents
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    WalletCaptureSyncService.shared.start()
    SproutBudgetShortcuts.updateAppShortcutParameters()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    WalletCaptureBridgePlugin.register(
      with: engineBridge.pluginRegistry.registrar(forPlugin: "WalletCaptureBridgePlugin")!
    )
  }
}
