import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KioskPlugin") {
      KioskPlugin.register(with: registrar)
    }
  }
}

/// Canale "storyteller/kiosk": stato dell'Accesso Guidato.
/// requestGuidedAccessSession funziona solo su dispositivi supervisionati
/// (Apple Configurator o MDM); altrimenti restituisce false e il genitore
/// avvia l'Accesso Guidato con il triplo clic.
final class KioskPlugin: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "storyteller/kiosk", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(KioskPlugin(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isLocked":
      result(UIAccessibility.isGuidedAccessEnabled)
    case "lock", "unlock":
      UIAccessibility.requestGuidedAccessSession(enabled: call.method == "lock") { ok in
        DispatchQueue.main.async { result(ok) }
      }
    case "keepAwake", "letSleep":
      UIApplication.shared.isIdleTimerDisabled = call.method == "keepAwake"
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
