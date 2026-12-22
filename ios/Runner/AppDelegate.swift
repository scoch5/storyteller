import Flutter
import UIKit

/// Un solo motore Flutter condiviso fra la finestra del telefono e CarPlay:
/// CarPlay può avviare l'app senza aprirla sul telefono, e i due schermi
/// devono vedere le stesse storie e lo stesso player.
let flutterEngine = FlutterEngine(
  name: "SharedEngine", project: nil, allowHeadlessExecution: true)

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    flutterEngine.run()
    GeneratedPluginRegistrant.register(with: flutterEngine)
    if let registrar = flutterEngine.registrar(forPlugin: "KioskPlugin") {
      KioskPlugin.register(with: registrar)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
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
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
