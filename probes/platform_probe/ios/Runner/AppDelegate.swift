import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CuidarBemPlatformProbe") else { return }
    let channel = FlutterMethodChannel(name: "local.cuidarbem/platform_probe", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "capabilities":
        result(["timeZone": TimeZone.current.identifier, "fullScreen": false])
      case "requestCall":
        guard let args = call.arguments as? [String: Any],
              let number = args["number"] as? String,
              number.range(of: "^\\+?[0-9]{8,15}$", options: .regularExpression) != nil,
              let url = URL(string: "tel:\(number)") else {
          result(FlutterError(code: "invalid_number", message: "Informe um número de teste válido.", details: nil))
          return
        }
        // O iOS sempre conserva a confirmação do sistema.
        guard UIApplication.shared.canOpenURL(url) else {
          result(FlutterError(code: "unavailable", message: "Telefonia indisponível neste aparelho.", details: nil))
          return
        }
        UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
