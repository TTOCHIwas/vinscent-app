import Flutter
import UIKit

enum VinscentDeviceCalendarBridgeRegistration {
  static func register(
    with registrar: FlutterPluginRegistrar?,
    registerBridge: (FlutterPluginRegistrar) -> Void = { registrar in
      VinscentDeviceCalendarBridge.register(with: registrar)
    }
  ) {
    guard let registrar else {
      return
    }
    registerBridge(registrar)
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    VinscentWidgetBackgroundTask.register()
    VinscentWidgetMicrophonePermission.synchronize()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    VinscentWidgetMicrophonePermission.synchronize()
    if #available(iOS 18.0, *) {
      Task { @MainActor in
        _ = await VinscentWidgetAudioController.shared.resumePendingUpload()
      }
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "InviteShare") {
      let channel = FlutterMethodChannel(
        name: "com.vinscent.vinscent/invite",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        guard call.method == "share" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let text = call.arguments as? String, !text.isEmpty,
              let presenter = registrar.viewController,
              presenter.viewIfLoaded?.window != nil, presenter.presentedViewController == nil else {
          result(FlutterError(code: "unavailable", message: nil, details: nil))
          return
        }
        let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let popover = sheet.popoverPresentationController {
          let bounds = presenter.view.bounds
          popover.sourceView = presenter.view
          popover.sourceRect = CGRect(x: bounds.midX, y: bounds.maxY - 1, width: 1, height: 1)
          popover.permittedArrowDirections = []
        }
        presenter.present(sheet, animated: true) { result(nil) }
      }
    }
    VinscentDeviceCalendarBridgeRegistration.register(
      with: engineBridge.pluginRegistry.registrar(
        forPlugin: "VinscentDeviceCalendarBridge"
      )
    )
  }
}
