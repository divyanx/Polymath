import Foundation
import UserNotifications

// MARK: - Deep Link

extension Notification.Name {
    static let polymathDeepLink = Notification.Name("polymathDeepLink")
}

enum NotificationDeepLink {
    static let tabKey = "tab"

    // Tab raw values matching AppTab enum
    enum Tab {
        static let commandCenter = "Command Center"
        static let today = "Today"
        static let domains = "Domains"
    }
}

// MARK: - Delegate

final class AppNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {

    // Show notifications while app is in the foreground.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    // Handle taps and action button presses.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let identifier = response.notification.request.identifier
        let actionID = response.actionIdentifier
        let tab = deepLinkTab(for: identifier, actionID: actionID)

        if let tab {
            // Write to UserDefaults so @AppStorage in RootView picks it up.
            UserDefaults.standard.set(tab, forKey: AppSettingKeys.selectedTab)
            NotificationCenter.default.post(
                name: .polymathDeepLink,
                object: nil,
                userInfo: [NotificationDeepLink.tabKey: tab]
            )
        }

        completionHandler()
    }

    // MARK: - Routing

    private func deepLinkTab(for identifier: String, actionID: String) -> String? {
        // Action-specific routing takes priority over default tap routing.
        switch actionID {
        case NotificationActionIDs.startFocus:
            return NotificationDeepLink.Tab.commandCenter
        case NotificationActionIDs.openTasks:
            return NotificationDeepLink.Tab.today
        case NotificationActionIDs.openApp:
            return nil // Just open the app to whatever tab it was on.
        default:
            break
        }

        // Default tap: route based on notification type.
        if identifier.hasPrefix(NotificationIdentifiers.taskPrefix) {
            return NotificationDeepLink.Tab.today
        }
        switch identifier {
        case NotificationIdentifiers.focusEnd:
            return NotificationDeepLink.Tab.commandCenter
        case NotificationIdentifiers.habitReminder:
            return NotificationDeepLink.Tab.commandCenter
        case NotificationIdentifiers.tasksAtRisk:
            return NotificationDeepLink.Tab.today
        case NotificationIdentifiers.dailyAgenda,
             NotificationIdentifiers.dailySummary,
             NotificationIdentifiers.weeklySummary:
            return NotificationDeepLink.Tab.commandCenter
        default:
            return nil
        }
    }
}
