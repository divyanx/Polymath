#if canImport(ActivityKit) && canImport(AppIntents) && os(iOS) && !targetEnvironment(macCatalyst)
import ActivityKit
import AppIntents
import Foundation

enum FocusLiveActivityStore {
    private static let appGroupID = "group.life.polymaths.Polymath"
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
struct FocusPauseIntent: AppIntent, LiveActivityIntent {
    static var title: LocalizedStringResource = "Pause Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.apply(.pause, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
struct FocusResumeIntent: AppIntent, LiveActivityIntent {
    static var title: LocalizedStringResource = "Resume Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.apply(.resume, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
struct FocusEndIntent: AppIntent, LiveActivityIntent {
    static var title: LocalizedStringResource = "End Focus"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Activity ID")
    var activityID: String

    init() {}
    init(activityID: String) {
        self.activityID = activityID
    }

    func perform() async throws -> some IntentResult {
        await FocusLiveActivityIntentHandler.apply(.end, activityID: activityID)
        return .result()
    }
}

@available(iOS 17.0, *)
enum FocusLiveActivityIntentHandler {
    enum Action {
        case pause
        case resume
        case end
    }

    static func apply(_ action: Action, activityID: String) async {
        let activities = Activity<FocusLiveActivityAttributes>.activities
        guard activities.isEmpty == false else { return }
        let target = activities.first(where: { $0.id == activityID }) ?? activities.first
        guard let target else { return }

        let current = FocusLiveActivityStore.loadState() ?? target.content.state
        let now = Date()

        switch action {
        case .pause:
            guard current.phase == .running else { return }
            let remaining = max(0, Int(current.endDate.timeIntervalSinceNow))
            let updated = FocusLiveActivityAttributes.ContentState(
                phase: .paused,
                sessionName: current.sessionName,
                endDate: current.endDate,
                remainingSeconds: remaining,
                totalSeconds: current.totalSeconds,
                isPaused: true,
                isCancellable: current.isCancellable,
                taskTitle: current.taskTitle,
                focusedMinutes: current.focusedMinutes,
                expectedMinutes: current.expectedMinutes,
                lastUpdatedAt: now
            )
            for activity in activities {
                await activity.update(ActivityContent(state: updated, staleDate: nil))
            }
            FocusLiveActivityStore.saveState(updated)
        case .resume:
            guard current.phase == .paused else { return }
            let remaining = max(0, current.remainingSeconds)
            let updated = FocusLiveActivityAttributes.ContentState(
                phase: .running,
                sessionName: current.sessionName,
                endDate: now.addingTimeInterval(TimeInterval(remaining)),
                remainingSeconds: remaining,
                totalSeconds: current.totalSeconds,
                isPaused: false,
                isCancellable: current.isCancellable,
                taskTitle: current.taskTitle,
                focusedMinutes: current.focusedMinutes,
                expectedMinutes: current.expectedMinutes,
                lastUpdatedAt: now
            )
            for activity in activities {
                await activity.update(ActivityContent(state: updated, staleDate: nil))
            }
            FocusLiveActivityStore.saveState(updated)
        case .end:
            guard current.isCancellable else { return }
            let updated = FocusLiveActivityAttributes.ContentState(
                phase: .ended,
                sessionName: current.sessionName,
                endDate: now,
                remainingSeconds: 0,
                totalSeconds: current.totalSeconds,
                isPaused: false,
                isCancellable: current.isCancellable,
                taskTitle: current.taskTitle,
                focusedMinutes: current.focusedMinutes,
                expectedMinutes: current.expectedMinutes,
                lastUpdatedAt: now
            )
            FocusLiveActivityStore.saveState(updated)
            for activity in activities {
                await activity.end(ActivityContent(state: updated, staleDate: nil), dismissalPolicy: .immediate)
            }
        }
    }
}
#endif
