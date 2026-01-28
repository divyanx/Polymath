import Foundation

struct FocusLiveActivityState {
    let phase: FocusLiveActivityPhase
    let sessionName: String
    let endDate: Date
    let remainingSeconds: Int
    let totalSeconds: Int
    let isPaused: Bool
    let isCancellable: Bool
    let taskTitle: String?
    let focusedMinutes: Int
    let expectedMinutes: Int?
    let lastUpdatedAt: Date
}

enum FocusLiveActivityPhase: String, Codable, Hashable {
    case running
    case paused
    case ended
}

#if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit

    @available(iOS 16.2, *)
    struct FocusLiveActivityAttributes: ActivityAttributes {
        struct ContentState: Codable, Hashable {
            var phase: FocusLiveActivityPhase = .running
            var sessionName: String
            var endDate: Date
            var remainingSeconds: Int
            var totalSeconds: Int
            var isPaused: Bool
            var isCancellable: Bool = true
            var taskTitle: String?
            var focusedMinutes: Int
            var expectedMinutes: Int?
            var lastUpdatedAt: Date = .distantPast
        }

    var appName: String
}
#endif
