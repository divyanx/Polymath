import Foundation
#if os(iOS)
import UIKit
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
        let defaults = UserDefaults.standard
        if force == false && defaults.bool(forKey: requestKey) {
            return
        }
        defaults.set(true, forKey: requestKey)
        UIApplication.shared.registerForRemoteNotifications()
        #endif
    }
    
    static var isRegistered: Bool {
        UserDefaults.standard.bool(forKey: statusKey)
    }
}
