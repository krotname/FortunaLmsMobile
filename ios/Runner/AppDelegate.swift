import Flutter
import UIKit
import WebKit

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

    let channel = FlutterMethodChannel(
      name: "ru.schoolfortuna.lms/cookies",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      let store = WKWebsiteDataStore.default().httpCookieStore
      switch call.method {
      case "readCookies":
        store.getAllCookies { cookies in
          let header = cookies.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
          DispatchQueue.main.async { result(header) }
        }
      case "writeCookies":
        guard let args = call.arguments as? [String: Any],
              let origin = args["origin"] as? String,
              let header = args["header"] as? String,
              let host = URL(string: origin)?.host else {
          result(FlutterError(code: "BAD_ARGS", message: "origin and header are required", details: nil))
          return
        }
        let pairs = header.split(separator: ";").map { String($0).trimmingCharacters(in: .whitespaces) }
        if pairs.isEmpty {
          result(nil)
          return
        }
        func setNext(_ index: Int) {
          if index >= pairs.count {
            DispatchQueue.main.async { result(nil) }
            return
          }
          let pair = pairs[index]
          guard let eq = pair.firstIndex(of: "=") else {
            setNext(index + 1)
            return
          }
          let name = String(pair[..<eq]).trimmingCharacters(in: .whitespaces)
          let value = String(pair[pair.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
          if name.isEmpty {
            setNext(index + 1)
            return
          }
          let props: [HTTPCookiePropertyKey: Any] = [
            .domain: host,
            .path: "/",
            .name: name,
            .value: value,
            .secure: "TRUE"
          ]
          if let cookie = HTTPCookie(properties: props) {
            store.setCookie(cookie) { _ in setNext(index + 1) }
          } else {
            setNext(index + 1)
          }
        }
        setNext(0)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
