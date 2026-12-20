import UIKit

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = UIColor(red: 1.0, green: 0.973, blue: 0.965, alpha: 1.0)
        window.rootViewController = SweepViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}
