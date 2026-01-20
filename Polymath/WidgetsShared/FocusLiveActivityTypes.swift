import Foundation

struct FocusLiveActivityState {
    let sessionName: String
    let endDate: Date
    let remainingSeconds: Int
    let isPaused: Bool
}

#if canImport(ActivityKit) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit

@available(iOS 16.2, *)
struct FocusLiveActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var sessionName: String
        var endDate: Date
        var remainingSeconds: Int
        var isPaused: Bool
    }

    var appName: String
}
#endif
