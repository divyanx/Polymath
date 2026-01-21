import Foundation

struct FocusLiveActivityState {
    let sessionName: String
    let endDate: Date
    let remainingSeconds: Int
    let totalSeconds: Int
    let isPaused: Bool
    let taskTitle: String?
    let focusedMinutes: Int
    let expectedMinutes: Int?
}

#if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit

@available(iOS 16.2, *)
struct FocusLiveActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var sessionName: String
        var endDate: Date
        var remainingSeconds: Int
        var totalSeconds: Int
        var isPaused: Bool
        var taskTitle: String?
        var focusedMinutes: Int
        var expectedMinutes: Int?
    }

    var appName: String
}
#endif
