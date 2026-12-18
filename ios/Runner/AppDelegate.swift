import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var apnsToken: String?

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        setupApnsTokenChannel(messenger: engineBridge.applicationRegistrar.messenger())
    }

    private func setupApnsTokenChannel(messenger: FlutterBinaryMessenger) {
        let tokenChannel = FlutterMethodChannel(name: "apns_token_channel", binaryMessenger: messenger)

        tokenChannel.setMethodCallHandler { [weak self] (call, result) in
            if call.method == "getApnsToken" {
                result(self?.apnsToken)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }

    override func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        apnsToken = tokenParts.joined()
        print("APNs token: \(apnsToken ?? "")")
    }

    override func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("Failed to register for remote notifications: \(error)")
    }
}
