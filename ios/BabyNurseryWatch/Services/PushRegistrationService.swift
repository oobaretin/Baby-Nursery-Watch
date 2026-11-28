import Foundation
import UIKit

extension Notification.Name {
    static let didRegisterDeviceToken = Notification.Name("bnw.deviceToken")
}

final class PushRegistrationService: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        NotificationCenter.default.post(name: .didRegisterDeviceToken, object: token)
    }
}