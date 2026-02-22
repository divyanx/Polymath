import Foundation

/// UserDefaults key constants for app-level settings.
/// Related namespaces: `NotificationSettingKeys`, `FocusDurationDefaults`.
enum AppSettingKeys {
    /// True after the first launch. Used to gate onboarding presentation.
    static let hasLaunchedBefore = "hasLaunchedBefore"
    /// True once the user has completed the onboarding flow.
    static let hasCompletedOnboarding = "hasCompletedOnboarding"

    /// Theme override: 0 = system, 1 = light, 2 = dark.
    static let appTheme = "appTheme"
    /// User-chosen nickname shown in the profile section.
    static let profileNickname = "profileNickname"

    /// Whether haptic feedback is enabled.
    static let hapticsEnabled = "hapticsEnabled"
    /// Whether sound effects are enabled.
    static let soundEnabled = "soundEnabled"

    /// Tab selected when the app was last backgrounded (raw string from `AppTab`).
    static let selectedTab = "selectedTab"
    /// Whether notification permissions have been requested this install.
    static let didRequestNotificationPermissions = "didRequestNotificationPermissions"
}
