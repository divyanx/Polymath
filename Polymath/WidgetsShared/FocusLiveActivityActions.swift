#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit
import AppIntents
import Foundation

enum FocusLiveActivityAction: String, Codable {
    case pause
    case resume
    case end
}

struct FocusLiveActivityActionRequest: Codable {
    let action: FocusLiveActivityAction
    let timestamp: Date
}

enum FocusLiveActivityStore {
    private static let appGroupID = "group.com.divyanx.Polymath"
    private static let actionKey = "focus.liveActivity.action"
    private static let stateKey = "focus.liveActivity.state"

    static func saveState(_ state: FocusLiveActivityAttributes.ContentState) {
        let defaults = userDefaults()
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: stateKey)
    }

    static func clearState() {
        userDefaults().removeObject(forKey: stateKey)
    }

    static func loadState() -> FocusLiveActivityAttributes.ContentState? {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: stateKey) else { return nil }
        return try? JSONDecoder().decode(FocusLiveActivityAttributes.ContentState.self, from: data)
    }

    static func setAction(_ action: FocusLiveActivityAction) {
        let request = FocusLiveActivityActionRequest(action: action, timestamp: Date())
        guard let data = try? JSONEncoder().encode(request) else { return }
        userDefaults().set(data, forKey: actionKey)
    }

    static func consumeAction() -> FocusLiveActivityAction? {
        let defaults = userDefaults()
        guard let data = defaults.data(forKey: actionKey),
              let request = try? JSONDecoder().decode(FocusLiveActivityActionRequest.self, from: data) else {
            return nil
        }
        defaults.removeObject(forKey: actionKey)
        return request.action
    }

    private static func userDefaults() -> UserDefaults {
        guard appGroupContainerURL() != nil else {
            return .standard
        }
        return UserDefaults(suiteName: appGroupID) ?? .standard
    }

    private static func appGroupContainerURL() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID)
    }
}

@available(iOS 17.0, *)
struct FocusPauseIntent: AppIntent {
    static var title: LocalizedStringResource = "Pause Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.perform(action: .pause, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
struct FocusResumeIntent: AppIntent {
    static var title: LocalizedStringResource = "Resume Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.perform(action: .resume, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
struct FocusEndIntent: AppIntent {
    static var title: LocalizedStringResource = "End Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.perform(action: .end, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
enum FocusLiveActivityIntentHandler {
    static func perform(action: FocusLiveActivityAction, activityID: String) async {
        FocusLiveActivityStore.setAction(action)
        let activities = Activity<FocusLiveActivityAttributes>.activities
        guard activities.isEmpty == false else { return }
        let primary = activities.first(where: { $0.id == activityID }) ?? activities.first

        switch action {
        case .pause:
            let current = FocusLiveActivityStore.loadState() ?? primary?.content.state
            guard let current else { return }
            let remaining = max(0, Int(current.endDate.timeIntervalSinceNow))
            let updated = FocusLiveActivityAttributes.ContentState(
                sessionName: current.sessionName,
                endDate: Date(),
                remainingSeconds: remaining,
                totalSeconds: current.totalSeconds,
                isPaused: true,
                taskTitle: current.taskTitle,
                focusedMinutes: current.focusedMinutes,
                expectedMinutes: current.expectedMinutes
            )
            for activity in activities {
                await activity.update(ActivityContent(state: updated, staleDate: nil))
            }
            FocusLiveActivityStore.saveState(updated)
        case .resume:
            let current = FocusLiveActivityStore.loadState() ?? primary?.content.state
            guard let current else { return }
            let remaining = max(0, current.remainingSeconds)
            let updated = FocusLiveActivityAttributes.ContentState(
                sessionName: current.sessionName,
                endDate: Date().addingTimeInterval(TimeInterval(remaining)),
                remainingSeconds: remaining,
                totalSeconds: current.totalSeconds,
                isPaused: false,
                taskTitle: current.taskTitle,
                focusedMinutes: current.focusedMinutes,
                expectedMinutes: current.expectedMinutes
            )
            for activity in activities {
                await activity.update(ActivityContent(state: updated, staleDate: nil))
            }
            FocusLiveActivityStore.saveState(updated)
        case .end:
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            FocusLiveActivityStore.clearState()
        }
    }
}
#endif
