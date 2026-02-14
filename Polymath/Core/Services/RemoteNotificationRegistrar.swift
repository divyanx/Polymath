import Foundation
#if os(iOS)
import UIKit
import UserNotifications
#endif

@MainActor
enum RemoteNotificationRegistrar {
    static let requestKey = "remoteNotificationsRequested"
    static let statusKey = "remoteNotificationsRegistered"
    
    static func registerIfNeeded() {
        register(force: false)
    }
    
    static func register(force: Bool) {
        #if os(iOS)
#if targetEnvironment(simulator)
        return
#else
        if force == false && UserDefaults.standard.bool(forKey: requestKey) {
            return
        }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
                return
            }
            DispatchQueue.main.async {
                UIApplication.shared.registerForRemoteNotifications()
                UserDefaults.standard.set(true, forKey: requestKey)
            }
        }
#endif
        #endif
    }
    
    static var isRegistered: Bool {
        UserDefaults.standard.bool(forKey: statusKey)
    }
}
