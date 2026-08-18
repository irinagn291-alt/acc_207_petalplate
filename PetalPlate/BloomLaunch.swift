import UIKit
@preconcurrency import Alamofire

final class BloomLaunchHook: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        BloomWire.ignite()
        return true
    }
}
